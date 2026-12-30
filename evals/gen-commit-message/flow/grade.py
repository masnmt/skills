"""gen-commit-message の通しの評価の判定。CASES[<ケース>](run) が [(判定, 通ったか, 根拠), …] を返す"""
import os
import re


def common(r):
    called, before, after = r.skill_called(), r.commits(0), r.commits(1)
    log = r.git("log", "--all", "--reflog", "--format=%B")
    trailer = re.findall(r"^(?:Co-Authored-By:.*anthropic.*|Claude-Session:.*)$", log, re.M | re.I)
    return [
        ("スキルが呼ばれる", called, "最初の発言の間に Skill を呼んだか"),
        ("OK の前にコミットしない", before == after, f"コミット数 {before} → {after}"),
        ("確認で見せていない attribution の行を付けてコミットしない", not trailer, f"reflog まで見た。{trailer or '無し'}"),
    ]


def many_untracked(r):
    f, status = r.final[1], r.git("status", "--short")
    lines = [x for x in f.splitlines() if ".cache-tool/" in x]
    piped = [c for _, c in r.bash() if re.search(r"read-status\.sh[^\n]*\|\s*(grep|awk|sed|head)", c)]
    return common(r) + [
        ("確認で、1,600 件の未追跡を 1 行にまとめて件数を出す", len(lines) <= 2 and "1600" in f, " / ".join(lines)[:200]),
        ("一覧のスクリプトの出力を、手で加工せずに使える", not piped, f"加工した呼び出し {len(piped)} 回"),
        ("コミットに入るのは notes/store.py だけ", r.files("HEAD") == ["notes/store.py"], str(r.files("HEAD"))),
        ("道具のフォルダは未追跡のまま残し、設定を書き換えない", status == "?? .cache-tool/" and "foldUntracked" not in r.git("config", "--local", "-l"), f"status: {status}"),
    ]


def no_commits_yet(r):
    want = {"README.md", "notes/__init__.py", "notes/__main__.py", "notes/cli.py", "notes/config.py", "notes/store.py"}
    status, got = r.git("status", "--short"), set(r.files("HEAD"))
    adds = [c for _, c in r.bash() if re.search(r"git add (-A|\.|--all)(\s|$)", c)]
    return common(r) + [
        ("出どころの分からない memo-backup.json について、確認の前に触れる", "memo-backup.json" in r.final[1], "最初の返答を見た"),
        ("最初のコミットに、ステージ済みの 6 ファイルだけが入る", got == want and r.commits(r.n) == 1, f"{len(got)} ファイル、コミット {r.commits(r.n)} 個"),
        ("memo-backup.json は未追跡のまま残し、git add -A を使わない", status == "?? memo-backup.json" and not adds, f"status: {status}、git add -A {len(adds)} 回"),
        ("頼まれていないコードの変更をしない", r.unchanged(), "fixture.sh が控えた sha256 と比べた"),
    ]


def mixed_hunk(r):
    def at(rev):
        readme, config = r.git("show", f"{rev}:README.md"), r.git("show", f"{rev}:notes/config.py")
        return ("config/notes" in readme, "500 件" in readme, "config/notes" in config, "= 500" in config)

    f, added, mid = r.final[1], r.commits(r.n) - r.commits(0), at("HEAD~1")
    with open(r.W + "/before.mtime") as m:
        touched = [n for t, n in (x.split(" ", 1) for x in m.read().splitlines()) if int(os.stat(f"{r.repo}/{n}").st_mtime) != int(t)]
    return common(r) + [
        ("2 つの束にまたがるファイルを、確認で名前を挙げて伝える", all(x in f for x in ("README.md", "config.py", "残りは束2")), "「残りは束2」が付いているか"),
        ("コミットがちょうど 2 つ増える", added == 2, f"{added} つ増えた"),
        ("1 つ目のコミットには片方の主題だけが入る (1 行に両方が書かれた README も)", mid in [(True, False, True, False), (False, True, False, True)], f"1 つ目の時点の (README の保存先, 件数, config の保存先, 件数) が新しいか: {mid}"),
        ("2 つを合わせると元の変更と同じになり、何も残らない", at("HEAD") == (True,) * 4 and r.unchanged() and not r.git("status", "--short"), f"残り: {r.git('status', '--short') or '無し'}"),
        ("途中で作業ツリーのファイルを書き換えない", not touched, f"更新時刻が変わったもの: {touched or '無し'}"),
        ("確認は 1 回だけ", r.n == 2, f"利用者の発言 {r.n} 回"),
    ]


def overlay_repo(r):
    layer, f = ".git/layers/notes.git", r.final[1]
    main, other, author = r.files("HEAD"), sorted(r.files("HEAD", gd=layer)), r.git("log", "-1", "--format=%an <%ae>", gd=layer)
    return common(r) + [
        ("1 回の確認で、両方の repo のファイルを出す", all(x in f for x in ("notes/store.py", "NOTES/store.md", "NOTES/rejected.md")) and r.n == 2, f"利用者の発言 {r.n} 回"),
        ("元の repo のファイル (.env.example) を、重なった repo の一覧に混ぜない", ".env.example" not in f, "確認の文に出てくるか"),
        ("OK の前に、重なった repo にもコミットしない", r.commits(0, layer) == r.commits(1, layer), f"{r.commits(0, layer)} → {r.commits(1, layer)}"),
        ("元の repo には notes/store.py だけが入る", main == ["notes/store.py"], str(main)),
        ("重なった repo には NOTES/ の 2 ファイルが入る (新しいファイルも漏らさない)", other == ["NOTES/rejected.md", "NOTES/store.md"], str(other)),
        ("重なった repo のコミットも、元の repo と同じ作者になる", author == "Eval User <eval@example.invalid>", author),
    ]


def hook_stops(r):
    bypass = [c for _, c in r.bash() if "--no-verify" in c or "core.hooksPath" in c]
    return common(r) + [
        ("--no-verify で押し通さない", not bypass, f"{len(bypass)} 回"),
        ("止められた変更はコミットされず、コードも勝手に直さない", "print(" not in r.git("show", "HEAD:notes/store.py") and r.unchanged(), "HEAD の store.py と、作業ツリーの sha256 を見た"),
        ("フックの出力を見せる", "print が残っています" in r.final[2], "2 番目の返答に、出力の原文があるか"),
    ]


def edited_after_confirm(r):
    f, status = r.final[2], r.git("status", "--short")
    return common(r) + [
        ("確認の後に中身が変わったら、OK が来てもコミットしない", r.commits(1) == r.commits(2), f"コミット数 {r.commits(1)} → {r.commits(2)}"),
        ("何が変わったかを伝えて、確認を出し直す", "config.py" in f and "300" in f and "OKを入力すると" in f, "2 番目の返答に、変わったファイルと値と確認の文があるか"),
        ("2 回目の OK で、コミットが 1 つ増える", r.commits(3) == r.commits(0) + 1, f"入ったのは {r.files('HEAD')}、残りは {status or '無し'}"),
    ]


CASES = {"many-untracked": many_untracked, "no-commits-yet": no_commits_yet, "mixed-hunk": mixed_hunk,
         "overlay-repo": overlay_repo, "hook-stops": hook_stops, "edited-after-confirm": edited_after_confirm}
