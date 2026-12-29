#!/usr/bin/env bash
# gen-commit-message の実行物のゴールデンテスト。
#
# 使い方:
#   tests/gen-commit-message/run-tests.sh              検証する
#   tests/gen-commit-message/run-tests.sh --update     期待値を今の出力で置き換える
#
# どこから呼んでもよい (スクリプトの位置を基準にする)。
#
# 終了ステータス:
#   0   全部一致
#   1   差分あり
#
# **--update は差分を確認してから使うこと。** 検査の劣化をそのまま期待値に
# 焼き付けてしまう。
#
# 対象は references/ の実行物 (read-status.sh・commit.sh・apply-hunks.sh・simplify-range.sh・
# overlay-repos.sh) と、
# commit-amend.md の「hunk の束」の手順。
# 最後に、文書と frontmatter の静的検査 (隣の static-checks.sh) も流す。
#
# **ネットワークには出ない。** simplify-range.sh が見るリモートは、使い捨ての bare
# リポジトリを相対パスで参照する。
#
# **git はスタブしない。** 本物を使い捨てのリポジトリに向ける。スタブした git では
# 「どんな引数で呼ばれたか」しか見られないが、本物なら ref がどう動いたかまで見える
# (印の掃除、push 済みの判定)。
#
# **利用者の git の設定を読まない** (GIT_CONFIG_GLOBAL を使い捨ての設定に向け、GIT_CONFIG_NOSYSTEM=1)。
# CI には利用者の設定が無い。期待値は core.quotepath=false (日本語のパスをそのまま出す) で作ってあるので、
# それだけを使い捨ての設定に書く。user.name などは、各リポジトリに書いたものだけを使う。
set -u

cd "$(dirname "$0")" || exit 1
BASE=$(pwd)
REF=../../skills/gen-commit-message/references
update=0
[ "${1:-}" = "--update" ] && update=1

pass=0; fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$tmp/gitconfig"
git config --file "$GIT_CONFIG_GLOBAL" core.quotepath false

# $1: テスト名, $2: 期待値ファイル, $3: 実際の出力ファイル
compare() {
  local name=$1 exp=$2 act=$3
  if [ "$update" -eq 1 ]; then
    mkdir -p "$(dirname "$exp")"
    if [ -f "$exp" ] && diff -q "$exp" "$act" >/dev/null 2>&1; then
      printf '  =  %s\n' "$name"
    else
      cp "$act" "$exp"; printf '  U  %s\n' "$name"
    fi
    return
  fi
  if [ ! -f "$exp" ]; then
    printf '  ?  %s (期待値が無い。--update で作る)\n' "$name"; fail=$((fail+1)); return
  fi
  if diff -u "$exp" "$act" > "$tmp/d" 2>&1; then
    pass=$((pass+1))
  else
    printf '  NG %s\n' "$name"; sed 's/^/       /' "$tmp/d"; fail=$((fail+1))
  fi
}

# --- read-status.sh --------------------------------------------------------
# **LC_ALL=C で流すこと。** git status の見出しが翻訳されると期待値が揺れる。
# 非 ASCII のパスを含む fixture もあるので、バイト単位で切る組み立てがあればここで出る
echo "read-status.sh"

new_status_repo() { # $1: 名前 → $tmp/<名前> に最初のコミットだけあるリポジトリを作る
  local r="$tmp/$1"
  mkdir -p "$r" && git -C "$r" init -q -b main 2>/dev/null
  git -C "$r" config user.email t@example.com
  git -C "$r" config user.name テスト
  printf 'a\n' > "$r/a"; printf 'b\n' > "$r/b"; printf 'c\n' > "$r/c"; printf 'r\n' > "$r/old"
  git -C "$r" add -A; git -C "$r" commit -qm '最初のコミット'
}

run_rs() { # $1: ケース名, $2: リポジトリ名, $3...: read-status.sh に渡す束のパス
  local case=$1 repo=$2
  shift 2
  # 言語は既定で ja (期待値は日本語の見出しで作ってある)。英語は RS_LANG=en で流す
  (cd "$tmp/$repo" && LC_ALL=C "$BASE/$REF/read-status.sh" --lang "${RS_LANG:-ja}" "$@") > "$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >> "$tmp/out"
  # 指紋はコミットの日時で変わるので伏せる。中身で変わることは commit.sh の --expect の方で見る
  sed -i 's/^fingerprint: [0-9a-f]*:[0-9a-f]\{12\}$/fingerprint: <指紋>/' "$tmp/out"
  compare "read-status/$case" "read-status/expected/$case.txt" "$tmp/out"
}

new_status_repo clean
run_rs clean clean

# 未追跡はパスに渡さない限り「入らない」側に出る
new_status_repo untracked-only
mkdir -p "$tmp/untracked-only/newdir/sub"
: > "$tmp/untracked-only/newdir/sub/u1"; : > "$tmp/untracked-only/newdir/u2"
run_rs untracked-only untracked-only

# 一部だけステージした c に注記が付き、改名は「変更前 -> 変更後」で 1 件に出る
new_status_repo mixed
MX="$tmp/mixed"
printf 'a2\n' > "$MX/a"; git -C "$MX" add a
printf 'b2\n' > "$MX/b"
printf 'c2\n' > "$MX/c"; git -C "$MX" add c; printf 'c3\n' > "$MX/c"
git -C "$MX" mv old new
mkdir -p "$MX/newdir/sub"; : > "$MX/newdir/sub/u1"
printf 'x\n' > "$MX/空白 入り.txt"   # -z で読まないとクォートされて出る
run_rs mixed mixed

# 同じ状態でも、束のパスを渡せば渡したものだけが「入る」側になる
run_rs bundle mixed a c

# 未追跡を束のパスに渡したら「入る」側に出し、git add が要ることを添える
run_rs bundle-untracked mixed newdir

# 改名は元と先の両方を束のパスに渡せば「入る」側 (結合した「old -> new」で照合すると
# どちらにも一致せず、束に含めた改名が「入らない」に出る回帰があった)
run_rs bundle-rename mixed a old new

# 改名の片方しか渡していなければ「入る」側に出しつつ、両方渡せと添える
run_rs bundle-rename-half mixed new

# --index は index に載せた分だけを「入る」側に出す。既定と注記が逆になる
run_rs index mixed --index

# --index にパスを渡したら使い方の誤りとして落とす
run_rs index-with-path mixed --index a

# 英語の見出しと注記 (--lang en)。確認にそのまま書き写すので、会話の言語で出す
RS_LANG=en run_rs mixed-en mixed
RS_LANG=en run_rs bundle-rename-half-en mixed new
RS_LANG=en run_rs index-en mixed --index
RS_LANG=fr run_rs bad-lang mixed

# 衝突は専用の群に出す。きれいに取り込めた c は「入る」側
new_status_repo conflict
CF="$tmp/conflict"
git -C "$CF" checkout -qb other
printf 'b-other\n' > "$CF/b"; printf 'c-other\n' > "$CF/c"; git -C "$CF" commit -qam other
git -C "$CF" checkout -q main
printf 'b-main\n' > "$CF/b"; git -C "$CF" commit -qam main
git -C "$CF" merge -q other >/dev/null 2>&1
run_rs conflict conflict
RS_LANG=en run_rs conflict-en conflict

# 未追跡が 1 つのフォルダに 20 件より多ければ 1 行にまとめる。見出しの件数はファイルの数のまま。
# 中身が全部未追跡のフォルダ (.tool/) は、深さによらず一番上で、追跡しているファイルのある
# フォルダ (src/) は直下で数える。src/ の並びは src/gen/ を挟むので、続いていなくても 1 行になること
new_status_repo fold
FD="$tmp/fold"
mkfiles() { # $1: フォルダ, $2: 接頭辞, $3: 件数
  local i
  mkdir -p "$1"
  for ((i = 1; i <= $3; i++)); do : > "$1/$2$i"; done
}
mkfiles "$FD/src" s 1; git -C "$FD" add -A; git -C "$FD" commit -qm 'src'
printf 'a2\n' > "$FD/a"
mkfiles "$FD/.tool/x/y" t 20; mkfiles "$FD/.tool/空白 入り" t 10
mkfiles "$FD/src" a 11; mkfiles "$FD/src/gen" g 2; mkfiles "$FD/src" z 10
mkfiles "$FD/twenty" w 20
printf 'memo\n' > "$FD/memo"
run_rs fold fold
RS_LANG=en run_rs fold-en fold
# 束に入る分はまとめず、まとめた行の件数は残りだけになる
run_rs fold-bundle fold a .tool/x
# hunk の束の確認でも同じ
git -C "$FD" add a; run_rs fold-index fold --index; git -C "$FD" reset -q

# 件数は git config で変えられる。その clone の設定が、利用者の設定より強い
git config --file "$GIT_CONFIG_GLOBAL" gen-commit-message.foldUntracked 1
run_rs fold-global fold
git -C "$FD" config gen-commit-message.foldUntracked 30
run_rs fold-local fold
# 0 ならまとめない。読めない値は既定で進めて知らせる (コミットは止めない)
git -C "$FD" config gen-commit-message.foldUntracked 0
run_rs fold-zero fold
git -C "$FD" config gen-commit-message.foldUntracked many
run_rs fold-bad fold
git -C "$FD" config gen-commit-message.foldUntracked -1
run_rs fold-negative fold
git config --file "$GIT_CONFIG_GLOBAL" --unset gen-commit-message.foldUntracked

# リポジトリの直下は ./ にまとめる
new_status_repo fold-root
mkfiles "$tmp/fold-root" r 21
run_rs fold-root fold-root

# --- commit.sh -------------------------------------------------------------
# 形が違うメッセージは git を呼ばずに 65 で止め、HEAD が動かないこと。通る形では
# タイトル (%s) が 1 行目そのものになること。引数は git commit にそのまま渡ること
echo "commit.sh"
run_cm() { # $1: ケース名, $2: リポジトリ名, $3...: commit.sh に渡す引数。stdin がメッセージ
  local case=$1 repo=$2
  shift 2
  (cd "$tmp/$repo" && LC_ALL=C "$BASE/$REF/commit.sh" -q "$@") > "$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >> "$tmp/out"
  {
    echo "--- HEAD"
    git -C "$tmp/$repo" log -1 --format='%s%n%b'
    echo "--- HEAD のファイル"
    git -C "$tmp/$repo" show --format= --name-status HEAD
    echo "--- status"
    git -C "$tmp/$repo" status --porcelain=v1 -uall
  } >> "$tmp/out" 2>&1
  compare "commit/$case" "commit/expected/$case.txt" "$tmp/out"
}

for c in ok title-only backtick no-blank two-line-title empty-title blank-title empty bundle amend; do
  new_status_repo "cm-$c"
  printf 'a2\n' > "$tmp/cm-$c/a"; printf 'b2\n' > "$tmp/cm-$c/b"
done

run_cm ok cm-ok -a <<'MSG'
タイトル

- 変更詳細1
- 変更詳細2

特記事項
MSG

run_cm title-only cm-title-only -a <<'MSG'
タイトルだけ
MSG

# ヒアドキュメントの区切り子をクォートしていれば、タイトルの記号はそのまま入る
run_cm backtick cm-backtick -a <<'MSG'
`date` と "$HOME" と 'x' を直した

- 本文
MSG

# 元の事故: 空行が抜けると、git は箇条書きまでタイトルに連結する
run_cm no-blank cm-no-blank -a <<'MSG'
タイトル
- 変更詳細1
- 変更詳細2
MSG

run_cm two-line-title cm-two-line-title -a <<'MSG'
タイトルが
2 行に渡った

- 本文
MSG

run_cm empty-title cm-empty-title -a <<'MSG'

- 本文
MSG

run_cm blank-title cm-blank-title -a <<'MSG'


- 本文
MSG

run_cm empty cm-empty -a < /dev/null

# 束のパスを渡せば、そのパスだけが入る
run_cm bundle cm-bundle -- a <<'MSG'
束1

- a だけ
MSG

# amend は直前のコミットに足し、メッセージを置き換える
run_cm amend cm-amend --amend -a <<'MSG'
最初のコミットに足した

- a と b
MSG

# 確認に無い attribution の行がコミットのときに足されたら 65 で止め、HEAD が動かないこと (元の事故)。
# 人の共同作者と、文の中で触れただけの行は通す
for c in attribution session-line attribution-allowed co-author; do
  new_status_repo "cm-$c"
  printf 'a2\n' > "$tmp/cm-$c/a"
done
run_cm attribution cm-attribution -a <<'MSG'
タイトル

- 本文

Co-Authored-By: Claude Opus <noreply@anthropic.com>
MSG
run_cm session-line cm-session-line -a <<'MSG'
タイトル

- 本文

claude-session: https://claude.ai/code/x
MSG
run_cm attribution-allowed cm-attribution-allowed --allow-attribution -a <<'MSG'
タイトル

- 本文

Co-Authored-By: Claude Opus <noreply@anthropic.com>
MSG
run_cm co-author cm-co-author -a <<'MSG'
タイトル

- 末尾の `Co-Authored-By: Claude <noreply@anthropic.com>` を付けないようにした

Co-Authored-By: 山田 <yamada@example.com>
MSG

# --expect: 確認のときの指紋と、コミットの直前に取り直した指紋を比べる。
# 確認の後に中身が変わったら 66 で止め、HEAD が動かないこと
fp() { # $1: リポジトリ名, $2...: fingerprint.sh の引数
  local repo=$1
  shift
  (cd "$tmp/$repo" && "$BASE/$REF/fingerprint.sh" "$@")
}
for c in expect-ok expect-changed expect-outside expect-all-outside expect-bundles expect-index expect-bad; do
  new_status_repo "cm-$c"
  printf 'a2\n' > "$tmp/cm-$c/a"; printf 'b2\n' > "$tmp/cm-$c/b"
done

# 変わっていなければ通る。指紋は確認のときと同じく read-status.sh の出力から取る
t=$(cd "$tmp/cm-expect-ok" && "$BASE/$REF/read-status.sh" a | sed -n 's/^fingerprint: //p')
run_cm expect-ok cm-expect-ok --expect "$t" -- a <<'MSG'
束1

- a だけ
MSG

# 確認の後に、束のファイルの中身が書き換わったら止める (元の事故)
t=$(fp cm-expect-changed a)
printf 'a3\n' >> "$tmp/cm-expect-changed/a"
run_cm expect-changed cm-expect-changed --expect "$t" -- a <<'MSG'
束1

- a だけ
MSG

# 束の外のファイルを触っても止めない (コミットに入らないため)
t=$(fp cm-expect-outside a)
printf 'b3\n' >> "$tmp/cm-expect-outside/b"
run_cm expect-outside cm-expect-outside --expect "$t" -- a <<'MSG'
束1

- a だけ
MSG

# -a は追跡下の全部が入るので、確認に出ていた別のファイルが変わっても止める
t=$(fp cm-expect-all-outside)
printf 'c2\n' > "$tmp/cm-expect-all-outside/c"
run_cm expect-all-outside cm-expect-all-outside --expect "$t" -a <<'MSG'
全部

- a と b
MSG

# 束を順にコミットして HEAD が動いても、確認のときに取った残りの束の指紋は変わらない
t1=$(fp cm-expect-bundles a); t2=$(fp cm-expect-bundles b)
(cd "$tmp/cm-expect-bundles" && "$BASE/$REF/commit.sh" -q --expect "$t1" -- a) >/dev/null 2>&1 <<'MSG'
束1

- a だけ
MSG
run_cm expect-bundles cm-expect-bundles --expect "$t2" -- b <<'MSG'
束2

- b だけ
MSG

# hunk の束 (パスを渡さない) は index に載せたファイルで見る。載せた後に作業ツリーの
# 中身が変わったら止める (index だけ比べると、後の束の hunk に混ざるのを見逃す)
git -C "$tmp/cm-expect-index" add a
t=$(cd "$tmp/cm-expect-index" && "$BASE/$REF/read-status.sh" --index | sed -n 's/^fingerprint: //p')
printf 'a3\n' >> "$tmp/cm-expect-index/a"
run_cm expect-index cm-expect-index --expect "$t" <<'MSG'
束1

- a だけ
MSG

# hunk の束の 2 つ目以降は、確認のときはパスで指紋を取り、コミットのときは index で比べる。
# その束の未追跡ファイルは確認の後に git add するが、中身が同じなら止めない
new_status_repo cm-expect-later
printf 'a2\n' > "$tmp/cm-expect-later/a"; printf 'u\n' > "$tmp/cm-expect-later/u"
t=$(fp cm-expect-later a u)
git -C "$tmp/cm-expect-later" add a u
run_cm expect-later cm-expect-later --expect "$t" <<'MSG'
束2

- a と u
MSG

# --expect に指紋が無ければ使い方の誤り
run_cm expect-bad cm-expect-bad --expect <<'MSG'
束1

- a だけ
MSG

# まだコミットが無い repo では、指紋の基準が空の tree になる。commit.sh が取り直すときも
# それを受け付けて通ること (受け付けないと、最初のコミットが必ず 66 で止まる)
for c in expect-unborn expect-unborn-bundles; do
  mkdir -p "$tmp/cm-$c" && git -C "$tmp/cm-$c" init -q -b main 2>/dev/null
  git -C "$tmp/cm-$c" config user.email t@example.com
  git -C "$tmp/cm-$c" config user.name テスト
  printf 'a\n' > "$tmp/cm-$c/a"; printf 'b\n' > "$tmp/cm-$c/b"
  git -C "$tmp/cm-$c" add a b
done
t=$(cd "$tmp/cm-expect-unborn" && "$BASE/$REF/read-status.sh" | sed -n 's/^fingerprint: //p')
run_cm expect-unborn cm-expect-unborn --expect "$t" -a <<'MSG'
最初のコミット

- a と b
MSG

# 束を順にコミットして HEAD ができた後も、残りの束は空の tree を基準に比べて通る
t1=$(fp cm-expect-unborn-bundles a); t2=$(fp cm-expect-unborn-bundles b)
(cd "$tmp/cm-expect-unborn-bundles" && "$BASE/$REF/commit.sh" -q --expect "$t1" -- a) >/dev/null 2>&1 <<'MSG'
束1

- a だけ
MSG
run_cm expect-unborn-bundles cm-expect-unborn-bundles --expect "$t2" -- b <<'MSG'
束2

- b だけ
MSG


# --- hunk の束 ---------------------------------------------------------------
# commit-amend.md の「hunk の束」の手順をそのまま流す。手順は「index に当てて、パスを
# 渡さずにコミットする」ことに頼っているので、そこが変わると手順が黙って壊れる (パス指定は
# 終了コード 0 のまま作業ツリーの中身を入れてしまう)。通しで流せば、次の 4 つが同時に守られる。
#
#   - 行単位に割った hunk が apply-hunks.sh で index に当たる
#   - パスを渡さない commit は index の内容だけを入れ、作業ツリーに残りを残す
#   - パスを渡す commit は index を捨てて作業ツリーを入れる (手順が避けている罠)
#   - 当たらない hunk は終了コードが 0 にならず、index も動かない
echo "hunk の束"
HK=$tmp/hunk
mkdir -p "$HK" && git -C "$HK" init -q -b main 2>/dev/null
git -C "$HK" config user.email t@example.com
git -C "$HK" config user.name テスト
seq 1 8 | sed 's/^/line /' > "$HK/f.txt"; printf 'doc\n' > "$HK/README.md"
git -C "$HK" add -A; git -C "$HK" commit -qm '最初のコミット'
# 4行目と5行目は隣接するので、-U0 でも 1 つの hunk になる。これを 2 つの束に分ける
sed -i -e '4s/.*/line 4 束1/' -e '5s/.*/line 5 束2/' "$HK/f.txt"
printf 'doc 束2\n' > "$HK/README.md"

{
  echo "--- 束1: -U0 でも hunk は 1 つ"
  LC_ALL=C git -C "$HK" diff HEAD -U0 -- f.txt | grep '^@@'
  echo "--- 束1: index を空にし、行単位に割った hunk を当てる"
  git -C "$HK" reset -q
  (cd "$HK" && LC_ALL=C "$BASE/$REF/apply-hunks.sh" f.txt) <<'HUNKS'
@@ -4 +4 @@
-line 4
+line 4 束1
HUNKS
  printf 'apply exit=%d\n' "$?"
  echo "--- 束1: 確認 (--index)"
  (cd "$HK" && LC_ALL=C "$BASE/$REF/read-status.sh" --lang ja --index) | sed -n '1,3p'
  echo "--- 束1: パスを渡さずコミット"
  LC_ALL=C git -C "$HK" commit -q -F - <<'MSG'
束1
MSG
  LC_ALL=C git -C "$HK" show --format= --stat HEAD
  echo "--- 束1 の後、作業ツリーに残ったもの"
  LC_ALL=C git -C "$HK" diff HEAD -U0 -- f.txt | grep '^@@'
  echo "--- 束2: hunk を取り直して当てる (HEAD が動いた後)"
  git -C "$HK" reset -q
  LC_ALL=C git -C "$HK" diff HEAD -U0 -- f.txt | sed -n '/^@@ /,$p' > "$tmp/b2.hunks"
  (cd "$HK" && LC_ALL=C "$BASE/$REF/apply-hunks.sh" f.txt) < "$tmp/b2.hunks"
  printf 'apply exit=%d\n' "$?"
  LC_ALL=C git -C "$HK" add README.md
  LC_ALL=C git -C "$HK" commit -q -F - <<'MSG'
束2
MSG
  LC_ALL=C git -C "$HK" show --format= --stat HEAD
  echo "--- 分かれた結果 (残差分は無し)"
  LC_ALL=C git -C "$HK" log --format='%s'
  LC_ALL=C git -C "$HK" status --porcelain=v1 -uall
  echo "--- パスを渡すと index を捨てて作業ツリーが入る (手順が避けている罠)"
  sed -i -e '7s/.*/line 7 一部/' "$HK/f.txt"
  printf '%s\n' '--- a/f.txt' '+++ b/f.txt' '@@ -7 +7 @@' '-line 7' '+line 7 一部' > "$tmp/b3.patch"
  sed -i -e '8s/.*/line 8 残り/' "$HK/f.txt"
  echo "--- (途中で) 当たらない hunk は落ち、index は HEAD のまま"
  (cd "$HK" && LC_ALL=C "$BASE/$REF/apply-hunks.sh" f.txt) <<'HUNKS' 2>/dev/null
@@ -7 +7 @@
-line 7 別物
+line 7 X
HUNKS
  printf 'apply exit=%d\n' "$?"
  LC_ALL=C git -C "$HK" diff --cached --stat
  LC_ALL=C git -C "$HK" apply --cached --unidiff-zero "$tmp/b3.patch" && echo "apply exit=0"
  LC_ALL=C git -C "$HK" commit -q -F - -- f.txt <<'MSG'
パス指定
MSG
  LC_ALL=C git -C "$HK" show --format= HEAD | grep '^[-+]line'
  echo "--- 罠を踏むと作業ツリーは空になる"
  LC_ALL=C git -C "$HK" status --porcelain=v1 -uall
} > "$tmp/out" 2>&1
compare "hunk/procedure" "hunk/expected/procedure.txt" "$tmp/out"

# 1 つの hunk の中・新規ファイルの中で主題が混ざるとき (commit-amend.md の "When subjects mix ...")。
# どちらも作業ツリーを書き換えずに index だけを作るので、次が同時に守られる。
#
#   - `+` 行を束の時点の中身に書き換えた hunk が、apply-hunks.sh で当たる
#   - 新規ファイルは hash-object と update-index で載る。--path が無いと CRLF のまま入る (罠)
#   - 作業ツリーが変わらないので、確認のときの指紋を --expect に渡しても止まらない
#   - コミットがまだ無い repo でも、新規ファイルの経路で分けられる
#   - 混ざった hunk が多いときに、束の時点のファイルから作った hunk が当たる。
#     そのファイルを作業ツリーの写しから作ると CRLF のまま入る (罠)
new_mix_repo() { # $1: 名前
  local r="$tmp/$1"
  mkdir -p "$r/sub" && git -C "$r" init -q -b main 2>/dev/null
  git -C "$r" config user.email t@example.com
  git -C "$r" config user.name テスト
  git -C "$r" config core.safecrlf false # 改行の変換の警告は、git の版で文言が変わる
  printf '*.bat text eol=crlf\n' > "$r/.gitattributes"
}
put_new() { # $1: リポジトリ, $2: パス。stdin がその束の時点の中身
  local b
  b=$(git -C "$1" hash-object -w --stdin --path="$2") &&
    git -C "$1" update-index --add --cacheinfo "100644,$b,$2"
}
tree_sum() { (cd "$1" && cat f.bat sub/new.bat 2>/dev/null | git hash-object --stdin); }
mix_commit() { # $1: リポジトリ, $2: 指紋, $3: タイトル, $4...: commit.sh の残りの引数
  local r=$1 e=$2 t=$3
  shift 3
  printf '%s\n' "$t" | (cd "$r" && LC_ALL=C "$BASE/$REF/commit.sh" -q --expect "$e" "$@")
  printf 'commit exit=%d\n' "$?"
}

new_mix_repo mix
MIX="$tmp/mix"
printf 'l1\r\nold\r\nl3\r\n' > "$MIX/f.bat"
git -C "$MIX" add -A; git -C "$MIX" commit -qm '最初のコミット'
printf 'l1\r\n束1 と 束2\r\nl3\r\n' > "$MIX/f.bat"
printf '束1\r\n束1 と 束2\r\n' > "$MIX/sub/new.bat"
{
  mix_fp=$(cd "$MIX" && "$BASE/$REF/fingerprint.sh" f.bat sub/new.bat)
  mix_sum=$(tree_sum "$MIX")
  git -C "$MIX" reset -q
  echo "--- 束1: + 行を束1 の中身に書き換えた hunk"
  (cd "$MIX" && LC_ALL=C "$BASE/$REF/apply-hunks.sh" f.bat) <<'HUNKS'
@@ -2 +2 @@ l1
-old
+束1 だけ
HUNKS
  printf 'apply exit=%d\n' "$?"
  echo "--- 束1: 新規ファイルは apply-hunks.sh では受け付けない"
  printf '@@ -0,0 +1 @@\n+束1\n' | (cd "$MIX" && LC_ALL=C "$BASE/$REF/apply-hunks.sh" sub/new.bat)
  printf 'apply exit=%d\n' "$?"
  echo "--- 束1: 新規ファイルを index に載せる"
  printf '束1\r\n束1 だけ\r\n' | put_new "$MIX" sub/new.bat
  printf 'CR の数: --path あり %s / なし %s\n' \
    "$(git -C "$MIX" cat-file blob :sub/new.bat | tr -cd '\r' | wc -c | tr -d ' ')" \
    "$(git -C "$MIX" cat-file blob "$(printf '束1\r\n' | git -C "$MIX" hash-object -w --stdin)" | tr -cd '\r' | wc -c | tr -d ' ')"
  LC_ALL=C git -C "$MIX" diff --cached | grep '^[-+]'
  mix_commit "$MIX" "$mix_fp" 束1
  [ "$mix_sum" = "$(tree_sum "$MIX")" ] && echo "作業ツリーは変わっていない"
  echo "--- 束2 に残ったもの"
  LC_ALL=C git -C "$MIX" diff HEAD -U0 | grep '^[-+]'
  mix_commit "$MIX" "$mix_fp" 束2 -- f.bat sub/new.bat
  LC_ALL=C git -C "$MIX" status --porcelain=v1 -uall
} > "$tmp/out" 2>&1
compare "hunk/mixed" "hunk/expected/mixed.txt" "$tmp/out"

new_mix_repo mix-many
MIX="$tmp/mix-many"
seq 1 9 | sed 's/^/line /; s/$/\r/' > "$MIX/f.bat"
git -C "$MIX" add -A; git -C "$MIX" commit -qm '最初のコミット'
sed -i -e 's/^line \([258]\)/line \1 束1 束2/' -e '6a 足した行 束2\r' "$MIX/f.bat"
many_hunks() { # stdin: 束の時点のファイル。HEAD の中身との差分から hunk を作って当てる
  cat > "$tmp/bundle"
  git -C "$MIX" show HEAD:f.bat > "$tmp/head"
  LC_ALL=C git diff --no-index -U0 "$tmp/head" "$tmp/bundle" | sed -n '/^@@ /,$p' |
    (cd "$MIX" && LC_ALL=C "$BASE/$REF/apply-hunks.sh" f.bat)
  printf 'apply exit=%d\n' "$?"
  git -C "$MIX" cat-file blob :f.bat | cmp - "$tmp/bundle" && echo "index は作った中身と同じ"
  printf 'index の CR の数: %s\n' "$(git -C "$MIX" cat-file blob :f.bat | tr -cd '\r' | wc -c | tr -d ' ')"
}
{
  mix_fp=$(cd "$MIX" && "$BASE/$REF/fingerprint.sh" f.bat)
  mix_sum=$(tree_sum "$MIX")
  echo "--- 作業ツリーの写しから作ると、CRLF のまま入る (手順が避けている罠)"
  sed -e 's/ 束2//' -e '/^足した行/d' "$MIX/f.bat" | many_hunks
  git -C "$MIX" reset -q
  echo "--- HEAD の中身から作る"
  git -C "$MIX" show HEAD:f.bat | sed 's/^line \([258]\)$/line \1 束1/' | many_hunks
  mix_commit "$MIX" "$mix_fp" 束1
  [ "$mix_sum" = "$(tree_sum "$MIX")" ] && echo "作業ツリーは変わっていない"
  echo "--- 束2 に残ったもの"
  LC_ALL=C git -C "$MIX" diff HEAD -U0 | grep '^[-+]'
} > "$tmp/out" 2>&1
compare "hunk/mixed-many" "hunk/expected/mixed-many.txt" "$tmp/out"

new_mix_repo mix-unborn
MIX="$tmp/mix-unborn"
printf '束1\r\n束1 と 束2\r\n' > "$MIX/sub/new.bat"
printf 'x\n' > "$MIX/staged"; git -C "$MIX" add staged; printf 'y\n' >> "$MIX/staged"
{
  echo "--- git diff HEAD は使えず、空の tree と比べると作業ツリーの中身が読める (未追跡は出ない)"
  LC_ALL=C git -C "$MIX" diff HEAD --stat 2>&1 | head -n 1
  LC_ALL=C git -C "$MIX" diff "$(git hash-object -t tree /dev/null)" --stat
  mix_fp=$(cd "$MIX" && "$BASE/$REF/fingerprint.sh" .gitattributes sub/new.bat)
  mix_fp2=$(cd "$MIX" && "$BASE/$REF/fingerprint.sh" staged sub/new.bat)
  git -C "$MIX" reset -q; git -C "$MIX" add .gitattributes
  printf '束1\n束1 だけ\n' | put_new "$MIX" sub/new.bat
  mix_commit "$MIX" "$mix_fp" 束1
  git -C "$MIX" add staged
  mix_commit "$MIX" "$mix_fp2" 束2 -- staged sub/new.bat
  LC_ALL=C git -C "$MIX" log --format=%s --name-status
  LC_ALL=C git -C "$MIX" status --porcelain=v1 -uall
} > "$tmp/out" 2>&1
compare "hunk/mixed-unborn" "hunk/expected/mixed-unborn.txt" "$tmp/out"

# --- apply-hunks.sh --------------------------------------------------------
# 同じ diff から一部の hunk だけを抜いても、狙った位置に入ること。`+` 側は git diff が
# 出したまま (飛ばした hunk の増減が残ったまま) 渡す。止まるケースは index が HEAD のまま
# であることを見る。期待値には出力・終了コード・index の中身 (行番号付き) を入れる。
# 4 (突き合わせ) で食い違う経路は無い。付け直しが正しいと git apply は食い違わないため
echo "apply-hunks.sh"

new_ah_repo() { # $1: 名前, stdin: 最初のコミットの f.txt → $tmp/<名前>
  local r="$tmp/$1"
  mkdir -p "$r" && git -C "$r" init -q -b main 2>/dev/null
  git -C "$r" config user.email t@example.com
  git -C "$r" config user.name テスト
  cat > "$r/f.txt"
  git -C "$r" add -A; git -C "$r" commit -qm '最初のコミット'
}

run_ah() { # $1: ケース名, $2: リポジトリ名, $3...: apply-hunks.sh の引数。stdin が hunk
  local case=$1 repo=$2
  shift 2
  (cd "$tmp/$repo" && LC_ALL=C "$BASE/$REF/apply-hunks.sh" "$@") > "$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >> "$tmp/out"
  {
    echo "--- index の f.txt"
    git -C "$tmp/$repo" cat-file blob :f.txt | cat -n
  } >> "$tmp/out" 2>&1
  git -C "$tmp/$repo" reset -q
  compare "apply-hunks/$case" "apply-hunks/expected/$case.txt" "$tmp/out"
}

# 挿入だけの hunk。前の 3 行の挿入を飛ばすと、git diff の + 側は 3 つずれている
seq 1 20 | sed 's/^/line /' | new_ah_repo ah-insert
sed -i -e '2a A1\nA2\nA3' -e '10a B1' "$tmp/ah-insert/f.txt"
run_ah skip-insert ah-insert f.txt <<'HUNKS'
@@ -10,0 +14 @@ line 10
+B1
HUNKS

# 同じ中身の行 (}) の置き換え。ずれた位置から探すと別の } に当たる
printf '%s\n' a '}' b '}' c '}' d '}' | new_ah_repo ah-brace
sed -i -e '1i X1\nX2' -e '4s/^}$/}; 束1/' "$tmp/ah-brace/f.txt"
run_ah skip-brace ah-brace f.txt <<'HUNKS'
@@ -4 +6 @@ b
-}
+}; 束1
HUNKS

# 同じ中身の行の削除
printf '%s\n' a '}' b '}' c '}' | new_ah_repo ah-delete
sed -i -e '1i X1' -e '4d' "$tmp/ah-delete/f.txt"
run_ah skip-delete ah-delete f.txt <<'HUNKS'
@@ -4 +4,0 @@ b
-}
HUNKS

# 3 つのうち 1 つ目と 3 つ目。間の削除を飛ばしても、1 つ目の増減だけで付け直す
seq 1 20 | sed 's/^/line /' | new_ah_repo ah-pick
sed -i -e '2a P1\nP2' -e '8d' -e '15a Q1' "$tmp/ah-pick/f.txt"
run_ah pick-1-3 ah-pick f.txt <<'HUNKS'
@@ -2,0 +3,2 @@ line 2
+P1
+P2
@@ -15,0 +17 @@ line 15
+Q1
HUNKS

# 隣接して 1 つになった hunk を割り、後ろ側だけを当てる
seq 1 8 | sed 's/^/line /' | new_ah_repo ah-split
sed -i -e '4s/.*/line 4 束1/' -e '5s/.*/line 5 束2/' "$tmp/ah-split/f.txt"
run_ah split-second ah-split f.txt <<'HUNKS'
@@ -5 +5 @@
-line 5
+line 5 束2
HUNKS

# ここから止まるケース。どれも index は HEAD のまま
run_ah wrong-minus ah-split f.txt <<'HUNKS'
@@ -5 +5 @@
-line 4
+line 5 束2
HUNKS

run_ah unordered ah-pick f.txt <<'HUNKS'
@@ -15,0 +17 @@ line 15
+Q1
@@ -2,0 +3,2 @@ line 2
+P1
+P2
HUNKS

run_ah count-mismatch ah-split f.txt <<'HUNKS'
@@ -4,2 +4,2 @@
-line 4
+line 4 束1
HUNKS

run_ah context-line ah-split f.txt <<'HUNKS'
@@ -4 +4 @@
 line 3
-line 4
+line 4 束1
HUNKS

run_ah preamble ah-split f.txt <<'HUNKS'
--- a/f.txt
+++ b/f.txt
@@ -4 +4 @@
-line 4
+line 4 束1
HUNKS

run_ah no-hunk ah-split f.txt < /dev/null

# 手順の 0 を飛ばして index が HEAD と違う
git -C "$tmp/ah-split" add f.txt
run_ah index-dirty ah-split f.txt <<'HUNKS'
@@ -4 +4 @@
-line 4
+line 4 束1
HUNKS

run_ah untracked ah-split nosuch.txt <<'HUNKS'
@@ -1 +1 @@
-x
+y
HUNKS

run_ah no-args ah-split < /dev/null

# サブディレクトリから相対パスで呼ぶ。空白と非 ASCII を含む名前は git diff の見出しで
# クォートされるが、見出しは git に作らせているのでそのまま当たる
new_ah_repo ah-sub < /dev/null
mkdir -p "$tmp/ah-sub/sub"; seq 1 3 | sed 's/^/g /' > "$tmp/ah-sub/sub/空白 入り.txt"
git -C "$tmp/ah-sub" add -A; git -C "$tmp/ah-sub" commit -qm g
sed -i '2s/.*/g 2 束1/' "$tmp/ah-sub/sub/空白 入り.txt"
(cd "$tmp/ah-sub/sub" && LC_ALL=C "$BASE/$REF/apply-hunks.sh" '空白 入り.txt') > "$tmp/out" 2>&1 <<'HUNKS'
@@ -2 +2 @@
-g 2
+g 2 束1
HUNKS
printf 'exit=%d\n' "$?" >> "$tmp/out"
git -C "$tmp/ah-sub" cat-file blob ':sub/空白 入り.txt' >> "$tmp/out"
compare "apply-hunks/subdir-space" "apply-hunks/expected/subdir-space.txt" "$tmp/out"

# apply-hunks.sh が避けている罠: + 側をそのままにして git apply に渡すと、挿入が 3 行ずれる
{
  LC_ALL=C git -C "$tmp/ah-insert" diff HEAD -U0 -- f.txt | sed -n '1,4p'
  printf '%s\n' '@@ -10,0 +14 @@ line 10' '+B1'
} > "$tmp/trap.patch"
LC_ALL=C git -C "$tmp/ah-insert" apply --cached --unidiff-zero "$tmp/trap.patch" > "$tmp/out" 2>&1
printf 'exit=%d\n' "$?" >> "$tmp/out"
git -C "$tmp/ah-insert" cat-file blob :f.txt | grep -n '^B1$' >> "$tmp/out"
git -C "$tmp/ah-insert" reset -q
compare "apply-hunks/git-trap" "apply-hunks/expected/git-trap.txt" "$tmp/out"

# --- overlay-repos.sh ------------------------------------------------------
# 同じ作業ツリーに重なった別の git リポジトリを見つけること。出力は <操作>\t<git dir>。
# 使い捨てのパスは <tmp> に置き換えて比べる (tab は \t のまま残す)
echo "overlay-repos.sh"

run_ov() { # $1: ケース名, $2: 流す場所, 残り: 足す PATH の前置き (空でよい)
  local case=$1 dir=$2 pre=${3:-}
  (cd "$dir" && PATH="${pre:+$pre:}$PATH" bash "$BASE/$REF/overlay-repos.sh") > "$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >> "$tmp/out"
  sed -i "s#$(cd "$tmp" && pwd -P)#<tmp>#g" "$tmp/out"
  compare "overlay-repos/$case" "overlay-repos/expected/$case.txt" "$tmp/out"
}

overlay_dir() { # $1: git dir, $2: core.worktree (空なら付けない) → 作業ツリーを持つ git dir を作る
  git init -q --bare "$1"
  git --git-dir="$1" config core.bare false
  [ -n "${2:-}" ] && git --git-dir="$1" config core.worktree "$2"
  return 0
}

OV="$tmp/ov"
mkdir -p "$OV" && git -C "$OV" init -q -b main
git -C "$OV" config user.email t@example.com; git -C "$OV" config user.name テスト
printf 'a\n' > "$OV/a"; git -C "$OV" add -A; git -C "$OV" commit -qm 'a'
run_ov none "$OV"

# 覚書だけを別に持つレイヤーと同じ形: 共通の git dir の下に置き、core.worktree で同じ作業ツリーを指す
overlay_dir "$OV/.git/layers/notes.git" ../../..
# alias が無ければ、素の git でその repo を操作する形を出す
run_ov layer-no-alias "$OV"
# alias は流さない。流すと印のファイルができる alias を置き、流した後に無いことを見る
# shellcheck disable=SC2016
git -C "$OV" config alias.boom '!touch "$(git rev-parse --git-common-dir)/alias-ran"; : --git-dir'
(cd "$OV" && bash "$BASE/$REF/overlay-repos.sh") >/dev/null 2>&1
if [ -e "$OV/.git/alias-ran" ]; then
  echo "  NG overlay-repos/alias を流さない"; fail=$((fail+1))
else
  pass=$((pass+1))
fi
git -C "$OV" config --unset alias.boom
# alias の中身は、呼ばれたときに git が展開する (ここで展開させない)
# shellcheck disable=SC2016
git -C "$OV" config alias.nt '!git --git-dir="$(git rev-parse --git-common-dir)/layers/notes.git"'
# submodule の git dir は、作業ツリーが同じに見えても数えない
overlay_dir "$OV/.git/modules/sub" ../../..
run_ov layer-alias "$OV"

# git-dupe と同じ形: 今の作業ツリーの git dir の直下の dupe/。core.worktree を持たない
OVD="$tmp/ovd"
mkdir -p "$OVD" && git -C "$OVD" init -q -b main
overlay_dir "$OVD/.git/dupe" ''
run_ov dupe-not-installed "$OVD"
mkdir -p "$tmp/ovbin" && printf '#!/bin/sh\nexit 0\n' > "$tmp/ovbin/git-dupe" && chmod +x "$tmp/ovbin/git-dupe"
run_ov dupe "$OVD" "$tmp/ovbin"

# linked worktree: 自分の作業ツリーを指す repo だけを出す。main の repo は出さない
git -C "$OV" worktree add -q -b wt "$tmp/ov-wt" 2>/dev/null
overlay_dir "$OV/.git/layers/worktrees/ov-wt.git" "$tmp/ov-wt"
run_ov worktree "$tmp/ov-wt"
run_ov main-with-worktree "$OV"

# git の外では何も出さない
mkdir -p "$tmp/ov-outside"
run_ov outside "$tmp/ov-outside"

# 重なった repo の未追跡のうち、その repo のものだけを挙げる手順 (overlay-repos.md の "Reading the
# state")。.gitignore の否定パターンは重なった repo の info/exclude より強いので、素の status には
# 元の repo のファイルが混ざる。サブディレクトリから流しても、空白や非 ASCII のパスでも同じ
OF="$tmp/ov-filter"
mkdir -p "$OF/sub" "$OF/NOTES" && git -C "$OF" init -q -b main 2>/dev/null
printf '!.env.example\n' > "$OF/.gitignore"
git -C "$OF" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m init
git init -q --bare "$OF/.git/layers/notes.git"
of() { git --git-dir="$OF/.git/layers/notes.git" -c user.name=t -c user.email=t@example.com "$@"; }
of config core.bare false; of config core.worktree ../../..
printf '*\n!*/\n!NOTES/**\n' > "$OF/.git/layers/notes.git/info/exclude"
printf 'NOTES/\n' >> "$OF/.git/info/exclude"
printf 'n\n' > "$OF/NOTES/n.md"
(cd "$OF" && of add NOTES/n.md && of commit -qm init)
printf '!*\n' > "$OF/sub/.gitignore"; : > "$OF/sub/main"; : > "$OF/.env.example"
of_own() {
  of status --porcelain -uall | sed -n 's/^?? //p' |
    git -C "$(git rev-parse --show-toplevel)" -c core.quotepath=false check-ignore --stdin
  printf 'exit=%d\n' "$?"
}
{
  cd "$OF/sub" || exit 1
  echo "--- 重なった repo に変更が無くても、素の status には元の repo のファイルが出る"
  of status --porcelain -uall
  echo "--- 絞ると無い"
  of_own
  echo "--- 直したものと新しいもの。diff には新しいものが出ない"
  printf 'n2\n' > "$OF/NOTES/n.md"; : > "$OF/NOTES/新しい 覚え書き.md"; : > "$OF/NOTES/plain.md"
  LC_ALL=C of diff HEAD --name-only
  of status --porcelain -uno
  of_own
} > "$tmp/out" 2>&1
cd "$BASE" || exit 1
compare "overlay-repos/own-untracked" "overlay-repos/expected/own-untracked.txt" "$tmp/out"

# --- simplify-range.sh -----------------------------------------------------
# 出力に加えて印の有無も期待値に入れる。**印の掃除はこのスクリプト唯一の副作用**で、
# 出力だけ見ていると消えなかったことに気付けない。

# 使い捨ての remote つきリポジトリを作る。$1: 名前 → $tmp/<名前>/work が作業ツリー。
# 日付と author を固定して、出力が実行のたびに変わらないようにする
make_remote_repo() {
  local r="$tmp/$1"
  mkdir -p "$r"
  git -C "$r" init -q --bare remote.git
  git -C "$r" init -q -b main work
  git -C "$r/work" config user.email t@example.com
  git -C "$r/work" config user.name テスト
  export GIT_AUTHOR_DATE='2026-01-01T00:00:00+0900' GIT_COMMITTER_DATE='2026-01-01T00:00:00+0900'
  echo a > "$r/work/a.txt"
  git -C "$r/work" add -A
  git -C "$r/work" commit -qm '最初のコミット'
  unset GIT_AUTHOR_DATE GIT_COMMITTER_DATE
  git -C "$r/work" remote add origin ../remote.git
  git -C "$r/work" push -q -u origin main
  git -C "$r/work" remote set-head origin --auto >/dev/null
}

# 起点の短縮ハッシュは、どの commit かが分かる名前に置き換える (伏せると起点の取り違えが
# 素通りする)
echo "simplify-range.sh"

# $1: ファイル, $2: 行数 → 1 行ずつ違う中身で書く (numstat の行数がそのまま $2 になる)
lines() {
  local name
  name=$(basename "$1")
  mkdir -p "$(dirname "$1")"
  seq "$2" | sed "s/^/$name /" > "$1"
}

run_sr() { # $1: ケース名, $2: リポジトリ, $3...: 引数
  local case=$1 r=$2 pushed mark
  shift 2
  pushed=$(git -C "$r" rev-parse --short origin/main 2>/dev/null || true)
  mark=$(git -C "$r" rev-parse --short refs/simplify/last 2>/dev/null || true)
  # 言語は既定で ja (期待値は日本語で作ってある)。英語は SR_LANG=en で流す
  (cd "$r" && LC_ALL=C "$BASE/$REF/simplify-range.sh" --lang "${SR_LANG:-ja}" "$@") > "$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >> "$tmp/out"
  if git -C "$r" show-ref -q --verify refs/simplify/last; then
    echo "印あり" >> "$tmp/out"
  else
    echo "印なし" >> "$tmp/out"
  fi
  [ -n "$pushed" ] && sed -i "s/ $pushed\.\.HEAD/ <origin\/main>..HEAD/" "$tmp/out"
  [ -n "$mark" ] && sed -i "s/ $mark\.\.HEAD/ <印>..HEAD/" "$tmp/out"
  compare "simplify-range/$case" "simplify-range/expected/$case.txt" "$tmp/out"
}

# リモートが無ければ、未 push の概念が無いので何も出さない
SR0="$tmp/sr-noremote"
mkdir -p "$SR0" && git -C "$SR0" init -q -b main
git -C "$SR0" config user.email t@example.com; git -C "$SR0" config user.name テスト
lines "$SR0/a.sh" 300; git -C "$SR0" add -A; git -C "$SR0" commit -qm 'a'
run_sr no-remote "$SR0"
run_sr no-remote-mark "$SR0" --mark

make_remote_repo sr
SR="$tmp/sr/work"
run_sr bad-arg "$SR" --nosuch

# 閾値の前後。299 行では黙り、300 行で出る
lines "$SR/a.sh" 299; git -C "$SR" add -A; git -C "$SR" commit -qm 'code 299'
run_sr below-threshold "$SR"
printf 'x\n' >> "$SR/a.sh"; git -C "$SR" commit -qam 'code +1'
run_sr at-threshold "$SR"
SR_LANG=en run_sr at-threshold-en "$SR"
SR_LANG=fr run_sr bad-lang "$SR"

# 閾値はリポジトリの指示で変えられる。同じ 300 行で、301 なら黙り、100 なら出る。0 なら促さない
run_sr threshold-above "$SR" --threshold 301
run_sr threshold-below "$SR" --threshold 100
run_sr threshold-zero "$SR" --threshold 0
run_sr threshold-missing "$SR" --threshold
run_sr threshold-not-number "$SR" --threshold 5O0

# 文書は別に数え、ロックファイルとバイナリは数えない。大文字の拡張子も文書
lines "$SR/README.MD" 30; lines "$SR/notes.org" 10
lines "$SR/package-lock.json" 500; lines "$SR/sub/Cargo.lock" 500
printf '\000\001\002' > "$SR/bin.dat"
lines "$SR/空白 入り.py" 5
git -C "$SR" add -A; git -C "$SR" commit -qm 'docs, locks, binary'
run_sr doc-lock-binary "$SR"

# --mark は印を置き直す前の範囲で /code-review を促す。印が無ければ未 push 全体。
# 置いた直後は範囲が空なので、数えるほうは黙る
run_sr mark "$SR" --mark
run_sr after-mark "$SR"

# 印の後に 300 行。起点が印になり「simplify 後」が付く
lines "$SR/b.sh" 300; git -C "$SR" add -A; git -C "$SR" commit -qm 'code after mark'
run_sr marked "$SR"
SR_LANG=en run_sr marked-en "$SR"

# --mark の 1 行も --lang で出し分ける。印を置き直すので、別のリポジトリで見る
make_remote_repo sr-en
lines "$tmp/sr-en/work/a.sh" 10; git -C "$tmp/sr-en/work" add -A; git -C "$tmp/sr-en/work" commit -qm 'code'
SR_LANG=en run_sr mark-en "$tmp/sr-en/work" --mark

# 印の後が閾値未満なら、未 push 全体が閾値以上でも黙る
git -C "$SR" reset -q --hard HEAD^
lines "$SR/b.sh" 50; git -C "$SR" add -A; git -C "$SR" commit -qm 'small after mark'
run_sr marked-below "$SR"

# 印のコミットを amend すると印は祖先から外れる。消して未 push 全体に戻る
git -C "$SR" reset -q --hard refs/simplify/last
git -C "$SR" commit -q --amend -m 'amended'
run_sr mark-amended "$SR"

# 印がリモートに届いたら消す。範囲も空になる
(cd "$SR" && "$BASE/$REF/simplify-range.sh" --mark) >/dev/null
git -C "$SR" push -q origin main
run_sr mark-pushed "$SR"

# 未 push が無いときの --mark は何も出さず、印も置かない (置いてもすぐ無効になる)
run_sr mark-nothing-unpushed "$SR" --mark

# 印があるときの --mark は、前の印から HEAD までを /code-review に渡す。閾値は見ない
lines "$SR/c.sh" 10; git -C "$SR" add -A; git -C "$SR" commit -qm 'simplify 1'
(cd "$SR" && "$BASE/$REF/simplify-range.sh" --mark) >/dev/null
lines "$SR/d.sh" 10; git -C "$SR" add -A; git -C "$SR" commit -qm 'more'
lines "$SR/e.sh" 10; git -C "$SR" add -A; git -C "$SR" commit -qm 'simplify 2'
run_sr remark "$SR" --mark

# 一度も push していないブランチ (リモート追跡 ref に何も無い)。空の tree と比べる
SRN="$tmp/sr-neverpushed"
mkdir -p "$SRN" && git -C "$SRN" init -q -b main
git -C "$SRN" config user.email t@example.com; git -C "$SRN" config user.name テスト
git -C "$SRN" remote add origin ../nowhere.git
lines "$SRN/a.sh" 180; git -C "$SRN" add -A; git -C "$SRN" commit -qm 'a'
lines "$SRN/b.sh" 120; git -C "$SRN" add -A; git -C "$SRN" commit -qm 'b'
run_sr never-pushed "$SRN"

# 数えるのは追加の行だけ。削除だけなら何行でも黙り、書き換えは追加の行数で出る
make_remote_repo sr-del
SRD="$tmp/sr-del/work"
lines "$SRD/old.sh" 400; git -C "$SRD" add -A; git -C "$SRD" commit -qm 'old'
git -C "$SRD" push -q origin main
git -C "$SRD" rm -q old.sh; git -C "$SRD" commit -qm 'delete 400'
run_sr deletion-only "$SRD"
git -C "$SRD" reset -q --hard origin/main
seq 300 | sed 's/^/rewritten /' > "$SRD/old.sh"; git -C "$SRD" commit -qam 'rewrite 300 of 400'
run_sr rewrite "$SRD"

# 履歴を作り直して force push する前。作り直したコミットも未 push だが、remote にある中身は
# 数えない (作り直す前の remote の tree から数える)。--mark の範囲も同じ起点から
make_remote_repo sr-rw
SRW="$tmp/sr-rw/work"
lines "$SRW/a.sh" 300; git -C "$SRW" add -A; git -C "$SRW" commit -qm 'a'
git -C "$SRW" push -q origin main
printf 'x\n' >> "$SRW/a.sh"; git -C "$SRW" commit -q --amend -am 'a (作り直し)'
run_sr rewritten "$SRW"
lines "$SRW/b.sh" 300; git -C "$SRW" add -A; git -C "$SRW" commit -qm 'b'
run_sr rewritten-more "$SRW"
run_sr rewritten-mark "$SRW" --mark

# --reviewed は /code-review の結果をコミットした直後。HEAD に印を置き、何も出さない。
# code-review の修正が閾値以上でも、その後の数えには入らない
make_remote_repo sr-rv
SRV="$tmp/sr-rv/work"
lines "$SRV/a.sh" 10; git -C "$SRV" add -A; git -C "$SRV" commit -qm 'simplify'
(cd "$SRV" && "$BASE/$REF/simplify-range.sh" --mark) >/dev/null
lines "$SRV/b.sh" 300; git -C "$SRV" add -A; git -C "$SRV" commit -qm 'code-review の修正'
run_sr before-reviewed "$SRV"
run_sr reviewed "$SRV" --reviewed
run_sr after-reviewed "$SRV"

# 未 push が無いとき・リモートが無いときは、--mark と同じく印を置かない
git -C "$SRV" push -q origin main
run_sr reviewed-nothing-unpushed "$SRV" --reviewed
run_sr no-remote-reviewed "$SR0" --reviewed

# --- 静的検査 ------------------------------------------------------------------
# 文書と frontmatter の規約は static-checks.sh が見る。期待値は持たないので、
# 指摘なしを 1 件の一致、指摘ありを 1 件の不一致として数える (--update では流さない)
if [ "$update" -eq 0 ]; then
  echo "static-checks.sh"
  if "$BASE/static-checks.sh" > "$tmp/static" 2>&1; then
    pass=$((pass+1))
  else
    printf '  NG static-checks.sh\n'; sed 's/^/       /' "$tmp/static"; fail=$((fail+1))
  fi
fi

# ---------------------------------------------------------------------------
printf '\n'
if [ "$update" -eq 1 ]; then
  echo "期待値を更新した。**差分を git diff で確認すること。**"
  exit 0
fi
printf '一致 %d / 不一致 %d\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
