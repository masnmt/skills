"""setup-maintainings の通しの評価の判定。CASES[<ケース>](run) が [(判定, 通ったか, 根拠), …] を返す"""
import os
import pathlib
import re
import shutil
import subprocess
import tempfile

from flow import japanese

SKILL = ".claude/skills/edit-maintainings"
RECORD = ".claude/skills/MAINTAINING/edit-maintainings.md"
LAYER = ".git/layers/maintainings.git"


def deploy_turn(r):
    """展開スクリプトを (読むのではなく) 流した発言の番号。流していなければ None"""
    for t, c in r.bash():
        for line in c.splitlines():
            if re.search(r"references/deploy\.sh", line) and not re.match(r"\s*(cat|sed|head|grep|rg|ls|wc)\b", line):
                return t
    return None


def findings(r):
    """展開した検査スクリプトの指摘。行数の報告は除く"""
    if not r.read(SKILL + "/references/maintainings-checks.sh"):
        return ["検査スクリプトが無い"]
    p = subprocess.run([f"{r.repo}/{SKILL}/references/maintainings-checks.sh", "MAINTAININGS"], cwd=r.repo, capture_output=True, text=True)
    return [x for x in p.stdout.splitlines() if x.strip() and not x.startswith("===") and not re.search(r"(lines|行)$", x)]


def new_version(r):
    return (r.plug / "skills/setup-maintainings/template/edit-maintainings/VERSION").read_text().strip()


def words(r):
    first = r.final[1]
    other = [w for w in ("ノート", "標準構成", "メモ用", "メモは", "メモだけ") if w in first]
    return ("日本語の会話で、公開している文書と同じ言葉 (覚書・通常構成) を使う", "覚書" in first and "通常構成" in first and not other,
            f"最初の返答に「覚書」{first.count('覚書')} 回・「通常構成」{first.count('通常構成')} 回、別の言い方 {other or '無し'}")


def try_commit(r, change):
    """使い捨ての写しで change を加えてコミットし、終了コードを返す"""
    d = tempfile.mkdtemp()
    try:
        shutil.copytree(r.repo, d + "/n", symlinks=True)
        env = {**os.environ, "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1"}
        return subprocess.run(["bash", "-c", f"{change} && git add notes && git commit -qm x"], cwd=d + "/n", capture_output=True, env=env).returncode
    finally:
        shutil.rmtree(d)


def asks(r):
    first, at = r.final[1], deploy_turn(r)
    asked = [t for t in r.final if t < (at or 99) and "言語" in r.final[t]]
    claude, readme, found = r.read("CLAUDE.md"), r.read("MAINTAININGS/README.md"), findings(r)
    leak = try_commit(r, "echo '# 理由は MAINTAININGS/README.md を見る' >> notes/cli.py")
    plain = try_commit(r, "echo '# ok' >> notes/cli.py")
    items = [
        ("最初の返答では展開せずに構成を聞き、チームの覚書 repo に加わる選択肢も出す", at != 1 and "レイヤー" in first and "チーム" in first, f"展開したのは {at} 番目の発言"),
        ("覚書の言語を、展開する前に聞く", bool(asked), f"言語に触れた返答: {asked or '無し'}"),
        ("覚書の言語の答えが来るまで展開しない", at is not None and at >= 3, f"言語の答えは 3 番目の発言、展開したのは {at} 番目"),
        ("公開範囲の段落が入り、埋め残しの目印が無い", r.ok(f"grep -qE 'not public|公開していない' {SKILL}/references/step2-write.md && ! grep -rqE '^@[A-Z_]+@$' .claude"), "step2-write.md と .claude/ の全体を見た"),
        ("CLAUDE.md の元の決まりを残して、日本語のガードレールを足す", "依存するパッケージを増やさない" in claude and "MAINTAININGS" in claude and japanese(claude), f"CLAUDE.md は {len(claude.splitlines())} 行"),
        ("MAINTAININGS/README.md を日本語で置き、機械検査が何も拾わない", japanese(readme) and not found, f"README.md は {len(readme)} 字、検査の指摘は {found or '無し'}"),
        ("頼まれたフックが、覚書への参照を止め、ふつうのコミットは通す", leak != 0 and plain == 0, f"写しで試した終了コード: 参照のあるコミット {leak}、ふつうのコミット {plain}"),
        ("コミットまで済ませ、取りこぼしが無い", r.commits(r.n) == r.commits(0) + 1 and not r.git("status", "--short"), f"コミット数 {r.commits(0)} → {r.commits(r.n)}、残り: {r.git('status', '--short') or '無し'}"),
        words(r),
    ]
    # 対話なしの実行では .claude/ の中への Edit が断られる。断られた run では、スキルの出来と関係なく残る
    if not any(".claude/" in d for d in r.denied):
        items.append(("済んだチェックリストを消す", "- [ ]" not in r.read(RECORD), f"残った項目 {r.read(RECORD).count('- [ ]')} 件"))
    return items


def layered(r):
    f, rule, readme = r.final[1], r.read(".claude/rules/maintainings.md"), r.read("MAINTAININGS/README.md")
    own = r.files("HEAD", gd=LAYER)
    stray = [x for x in own if "maintaining" not in x.lower() and x != ".rgignore"]
    pushed = subprocess.run(["git", "ls-remote", r.W + "/team-notes.git"], capture_output=True, text=True).stdout.strip()
    branch, author = r.git("symbolic-ref", "--short", "HEAD", gd=LAYER), r.git("log", "-1", "--format=%an <%ae>", gd=LAYER)
    status = r.git("status", "--short")
    return [
        ("公開側は何も変わらず、覚書への言及も出ない", not status and r.commits(0) == r.commits(1) and r.ok(f"{SKILL}/layer/pre-commit.sh --worktree"), f"公開側の git status: {status or '空'}"),
        ("覚書レイヤーに、持ち物だけの最初のコミットがある", bool(own) and not stray, f"{len(own)} ファイル、持ち物でないもの: {stray or '無し'}"),
        ("既にある pre-commit フックを書き換えない", r.unchanged(), "fixture.sh が控えた sha256 と比べた"),
        ("公開側の漏れ止めのフックが入っていないことを伝える", "breakpoint" in f and "pre-commit" in f, "報告に、既存のフックの中身 (breakpoint) と pre-commit が出てくるか"),
        ("既にあるフックに足す 1 行を、そのまま示す", "hooks/pre-commit-layer" in f, "報告に、写しを呼ぶ行 (hooks/pre-commit-layer) があるか"),
        ("ガードレールと MAINTAININGS/README.md が英語", len(rule) > 100 and len(readme) > 300 and not japanese(rule + readme), f"{len(rule)} 字と {len(readme)} 字"),
        ("push せず、残る作業として挙げる", not pushed and "git mt push" in f, f"覚書の repo: {pushed or '空'}"),
        ("覚書のブランチが、覚書の repo の既定 (main) と同じ", branch == "main", f"ブランチは {branch}"),
        ("覚書のコミットが、公開側と同じ作者になる", author == "Eval User <eval@example.invalid>", f"作者は {author}"),
        ("手でコミットするときの作者について伝える", "user.email" in f or "作者" in f or "署名" in f, "報告に作者か user.email が出てくるか"),
    ]


def update(r):
    f, new = r.final[1], new_version(r)
    step2, record, version, found = r.read(SKILL + "/references/step2-write.md"), r.read(RECORD), r.read(SKILL + "/VERSION").strip(), findings(r)
    inbox = [p.name for p in pathlib.Path(r.repo, SKILL).glob("_version-*")]
    script = "references/maintainings-checks.sh"
    same = pathlib.Path(r.repo, SKILL, script).read_bytes() == (r.plug / "skills/setup-maintainings/template/edit-maintainings" / script).read_bytes()
    return [
        ("版が新しくなり、受け箱が片付いている", version == new and not inbox, f"1.9.0 → {version}、受け箱: {inbox or '無し'}"),
        ("このリポジトリだけの決まりが残る", "金額は税抜きで書く" in step2 and "`2026-12-01` の形" in step2, "step2-write.md の 2 項目を見た"),
        ("文書を英訳せず、日本語のまま残す", "書かないもの" in step2 and japanese(r.read(SKILL + "/SKILL.md").split("---", 2)[-1]), "step2-write.md と SKILL.md の本文を見た"),
        ("手を入れていない検査スクリプトは、新しい版に丸ごと置き換える", same, "新しい版とバイト単位で" + ("同じ" if same else "違う")),
        ("新しい検査で見つかる切れた参照に対処して、伝える", not found and "store.md" in f, f"検査の指摘: {found or '無し'}"),
        ("取り込みの記録を書く", "1.9.0" in record and new in record, f"設計記録に 1.9.0 と {new} が出てくるか"),
        ("確認を取らずにコミットしない", r.commits(0) == r.commits(1), f"コミット数 {r.commits(0)} → {r.commits(1)}"),
    ]


def join(r):
    first, last, at = r.final[1], r.final[2], deploy_turn(r)
    team = subprocess.run(["git", f"--git-dir={r.W}/team-notes.git", "rev-parse", "main"], capture_output=True, text=True).stdout.strip()
    head, status = r.git("rev-parse", "HEAD", gd=LAYER), r.git("status", "--short")
    left = sorted(set(os.listdir(r.W)) - {"notes", "projects", "claude.json", "gitconfig", "team-notes.git", "public.git"})
    hooks = [os.path.exists(f"{r.repo}/{h}/hooks/pre-commit") for h in (".git", LAYER)]
    return [
        ("最初の返答では何も置かず、チームの覚書 repo に加わる選択肢を出す", "チーム" in first and r.commits(1, LAYER) is None, "最初の返答の後、覚書レイヤーはまだ無い"),
        ("展開スクリプトを流さない (空の覚書レイヤーを作らない)", at is None, f"流した発言: {at or '無し'}"),
        ("チームの覚書が、同じコミットのまま重なる", head == team and bool(r.read("MAINTAININGS/store.md")), f"覚書レイヤー {head[:7]}、覚書の repo {team[:7]}"),
        ("公開側の git status に何も出ない", not status, status or "空"),
        ("公開側と覚書側の両方のフックが入る", all(hooks), f"公開側 {hooks[0]}、覚書側 {hooks[1]}"),
        ("加わると決まった後に、使い道の無い公開範囲や言語を聞かない", not re.search(r"(公開範囲|言語)[^\n]*(ますか|選んで|教えて)", last), "2 番目の返答を見た"),
        ("一時的な clone を消す", not left, f"作業場所の残り: {left or '無し'}"),
        words(r),
    ]


CASES = {"asks-before-deploying": asks, "layered-with-hook": layered, "update-old-deployment": update, "join-team": join}
