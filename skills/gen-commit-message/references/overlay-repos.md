# 重なった repo もコミットする

同じ作業ツリーに、別の git リポジトリが重なっていることがある。
覚書だけを別に持つレイヤー (`git mt` のような alias で操作する) や、git-dupe (`git dupe`) などで、
**その repo の変更は、元の repo の `git status` に出ない。** 見落とすと、その変更だけがコミットから漏れる。

`overlay-repos.sh` が出した行 (`<操作>\t<git dir>`) ごとに、この文書に従う。
`<操作>` は、その repo を操作するコマンドの頭 (`git mt`・`git dupe`)。

**`<操作>` が空なら、先にリポジトリの指示 (CLAUDE.md・`.claude/rules/`) にその repo の扱いが無いか見る。**
無ければ、その repo があることを利用者に伝え、コミットに含めるかと、どう操作するかを聞く。
作業ツリーの外に git dir を置く道具 (git-side・vcsh など) は `overlay-repos.sh` に出ない。
リポジトリの指示がそれを指していたら、同じように扱う。

## 状態を読む

**重なった repo の状態と差分は、その repo 自身の操作で読む。**

```bash
<操作> status -uall
<操作> diff HEAD --stat
<操作> diff HEAD
```

**`GIT_DIR` を向けた素の `git status` で読まないこと。**
git-dupe のように、`status` を自分の持ち物に絞る道具では、素の git から作業ツリーの全部のファイルが未追跡に見える。

## 束とメッセージ

- **1 つのコミットは 2 つの repo にまたがれない。** 重なった repo の変更は、その repo の束にする
- 元の repo の束と同じ主題なら、同じ主題として並べる (コードの変更と、その「なぜ」を書き足した覚書など)。
  分ける基準は元の repo と同じ
- 様式の突き合わせ (`references/commit-style.md`) は repo ごとに見る。直近のコミットは `<操作> log` で読む
- amend かどうかも repo ごとに見る。push 済みかは `<操作> branch -r --contains HEAD` で見る
- 未追跡のファイルの扱いは元の repo と同じ。含めるなら `<操作> add <パス>` で足す

## 確認

**確認は、全部の repo をまとめて 1 回にする。** repo ごとにメッセージと一覧を並べる。

重なった repo の一覧は、`read-status.sh` ではなく `<操作> status --short -uall` の出力を写し、その束に入るものを示す。
`read-status.sh` は元の repo の状態しか読まない。

重なった repo の束の指紋も、確認を出す前にその repo に向けて取り、コミットのときに `--expect` に渡す。
`D` と `W` は下の「実行」と同じ。

```bash
GIT_DIR="$D" GIT_WORK_TREE="$W" "<スキルのディレクトリ>/references/fingerprint.sh" <束のパス>
```

## 実行

元の repo の束を先にコミットし、重なった repo の束を後にする。

パスを渡すコミットは、`commit.sh` を重なった repo に向けて流す。
`GIT_DIR` と `GIT_WORK_TREE` は、その repo の操作から取る。

```bash
D=$(<操作> rev-parse --absolute-git-dir)
W=$(<操作> rev-parse --show-toplevel)
GIT_DIR="$D" GIT_WORK_TREE="$W" "<スキルのディレクトリ>/references/commit.sh" --expect <その束の指紋> -- <束のパス> <<'MSG'
（その束のタイトル）

（その束の変更詳細と特記事項）
MSG
```

- **パスを必ず渡すこと。** `-a` も `-A` も使わない。
  重なった repo の素の git からは、元の repo のファイルまで変更や未追跡に見えることがある
- 重なった repo の pre-commit フックは、そのまま走る (持ち物以外のパスを止めるフックなど)。
  止まったら元の repo のときと同じく、出力を見せてどうするか聞く
- **1 つのファイルの中で束が分かれるときは、`references/commit-amend.md` の「hunk の束」に従う。**
  `apply-hunks.sh` と `commit.sh` に同じ `GIT_DIR` と `GIT_WORK_TREE` を付けて流す。
  index を空にするのも、hunk を取り直すのも、その repo の操作で行う
  (`<操作> reset -q`・`<操作> diff HEAD -U0 -- <ファイル>`)
- 入った件数は `<操作> show --stat --oneline HEAD | tail -1` で見る

## コミットの後

- `simplify-range.sh` は元の repo でだけ流す
- push はしない。重なった repo の push も利用者がする
