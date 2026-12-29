#!/usr/bin/env bash
# 束の hunk を index に当てる。commit-amend.md の「hunk の束」の 2 から呼ぶ。
#
# 使い方:
#   apply-hunks.sh <ファイル> <<'HUNKS'
#   @@ -4 +4 @@
#   -line 4
#   +line 4 束1
#   HUNKS
#
# stdin には `git diff HEAD -U0 -- <ファイル>` の出力から、その束の hunk だけを写す。
# `@@` の行から写せばよく、ファイルの見出し (diff --git / --- / +++) は要らない。
# `-` 側 (HEAD の行番号と行数) は正しく写すこと。`+` 側は合わせなくてよい (2 で付け直す)。
# `+` 行の中身も作業ツリーと突き合わせない。1 つの hunk の中で主題が混ざるときは、その束の
# 時点の中身に書き換えた `+` 行を渡す (commit-amend.md の "When subjects mix inside one hunk")。
#
# やること (どこで止まっても、index は当てる前のまま):
#   1. hunk を検める。`-` 側の順に並んで重ならないこと、見出しの `-` 側の行数が本文と
#      合うこと、`-` 行が HEAD のその行と同じであること
#   2. `+` 側の行番号と行数を、渡した hunk だけで付け直す
#   3. git apply --cached --unidiff-zero で index に当てる
#   4. index の中身を、HEAD に hunk を `-` 側の行番号どおりに当てて組んだ中身と突き合わせる
#
# 2 が要る理由: git apply は `+` 側の行番号から当てる位置を探し始める。同じ diff から一部の
# hunk だけを抜くと、飛ばした hunk の増減が `+` 側に残る。文脈の無い挿入はそのままずれた位置に
# 入り、同じ中身の行 (`}` など) の置き換えは近くの別の行に当たる。どちらも終了コード 0 (実測)。
# 4 は 2 があっても残る取り違えへの備えで、git apply の探し方に頼らずに組んだ中身と比べる。
# 末尾の改行の有無は比べない。
#
# 前提: 当てる前の index のそのファイルは HEAD と同じ (手順の 0 で空にしてある)。
# 1 つのファイルの hunk は 1 回で渡すこと。2 回目は index が HEAD と違うので止まる。
# ファイルのモードの変更は、見出しごと最初に当てた束に入る。
#
# 終了ステータス:
#   0   当たり、index が hunk どおりになった
#   1   git apply が失敗した、または 4 で食い違った (index は当てる前に戻してある)
#   2   使い方の誤り
#   64  stdin が端末 (ヒアドキュメントを渡し忘れた)
#   65  渡したものが使えない (1 の検め、追跡していないファイル、index が HEAD と違う など)
set -u

die() { # $1: 終了ステータス, $2...: 理由
  local code=$1
  shift
  printf 'apply-hunks.sh: %s\n' "$*" >&2
  exit "$code"
}

[ $# -eq 1 ] || die 2 "ファイルを 1 つだけ渡すこと (hunk は stdin)"
[ -t 0 ] && die 64 "hunk を stdin に渡すこと (ヒアドキュメント)"

# ファイル名の * や ? を pathspec の glob として読ませない
export GIT_LITERAL_PATHSPECS=1

top=$(git rev-parse --show-toplevel) || die 65 "git リポジトリの中で呼ぶこと"
# 追跡しているファイルを 1 つだけ。以降はリポジトリの最上位からのパスで扱う
paths=()
while IFS= read -r -d '' p; do
  paths+=("$p")
done < <(git ls-files -z --full-name -- "$1")
[ "${#paths[@]}" -eq 1 ] || die 65 "$1: 追跡しているファイルを 1 つだけ渡すこと"
path=${paths[0]}
cd "$top" || exit 1

git cat-file -e "HEAD:$path" 2>/dev/null || die 65 "$path: HEAD に無い (新規のファイルは丸ごと入れる)"
[ -f "$path" ] || die 65 "$path: 作業ツリーに無い (削除は丸ごと入れる)"
git diff --cached --quiet -- "$path" ||
  die 65 "$path: index が HEAD と違う。手順の 0 (git reset -q) を流してから当てる"

tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/hunks"
git cat-file blob "HEAD:$path" > "$tmp/head" || exit 1

# 見出しは git に作らせる (パスのクォートを自前でしない)。利用者の設定 (色・外部 diff・
# textconv・接頭辞) に左右されないよう、どれも明示して打ち消す
git --no-pager diff --no-color --no-ext-diff --no-textconv --src-prefix=a/ --dst-prefix=b/ \
  HEAD -U0 -- "$path" > "$tmp/diff" || exit 1
LC_ALL=C awk '/^@@ /{exit} {print}' "$tmp/diff" > "$tmp/patch"
grep -q '^+++ ' "$tmp/patch" || die 65 "$path: HEAD とのテキストの差分が無い"

# 1 と 2。あわせて 4 で比べる中身 (HEAD に hunk を `-` 側の行番号どおりに当てたもの) を組む
LC_ALL=C awk -v headfile="$tmp/head" -v out_hunks="$tmp/renumbered" -v out_expected="$tmp/expected" '
function fail(msg) {
  print "apply-hunks.sh: " msg | "cat 1>&2"
  failed = 1
  exit 65
}
# 読み終えた hunk を検め、付け直して書き出す
function finish(   i, ns) {
  if (!inhunk) return
  inhunk = 0
  if (nm != ohdr) fail(hline " 行目の hunk: 見出しの - 側の行数 (" ohdr ") と - 行の数 (" nm ") が違う")
  if (nm == 0 && np == 0) fail(hline " 行目の hunk: 本文が無い")
  if (nm > 0) {
    if (s < cur) fail(hline " 行目の hunk: - 側の行番号が前の hunk と重なるか、順に並んでいない")
    if (s + nm - 1 > N) fail(hline " 行目の hunk: - 側が HEAD の行数 (" N ") を超えている")
    for (i = 0; i < nm; i++)
      if (head[s + i] != minus[i + 1])
        fail(hline " 行目の hunk: HEAD の " (s + i) " 行目が - 行と違う (HEAD: " head[s + i] ")")
    for (i = cur; i < s; i++) expected[++ne] = head[i]
    cur = s + nm
    ns = (np > 0) ? s + d : s - 1 + d
  } else {
    # 挿入だけの hunk。-s,0 は「s 行目の後ろに足す」
    if (s < cur - 1) fail(hline " 行目の hunk: - 側の行番号が前の hunk と重なるか、順に並んでいない")
    if (s > N) fail(hline " 行目の hunk: - 側が HEAD の行数 (" N ") を超えている")
    for (i = cur; i <= s; i++) expected[++ne] = head[i]
    cur = s + 1
    ns = s + 1 + d
  }
  for (i = 1; i <= np; i++) expected[++ne] = plus[i]
  d += np - nm
  nh++
  printf "@@ -%d,%d +%d,%d @@%s\n", s, nm, ns, np, tail > out_hunks
  for (i = 1; i <= nbody; i++) print body[i] > out_hunks
}
BEGIN {
  N = 0
  while ((getline line < headfile) > 0) head[++N] = line
  close(headfile)
  cur = 1; d = 0; ne = 0; nh = 0; inhunk = 0
}
/^@@ / {
  finish()
  if (!match($0, /^@@ -[0-9]+(,[0-9]+)? \+[0-9]+(,[0-9]+)? @@/))
    fail(NR " 行目: hunk の見出しが読めない: " $0)
  tail = substr($0, RSTART + RLENGTH)
  split(substr($0, RSTART, RLENGTH), part, " ")
  old = substr(part[2], 2)
  if (index(old, ",")) { split(old, num, ","); s = num[1] + 0; ohdr = num[2] + 0 }
  else { s = old + 0; ohdr = 1 }
  inhunk = 1; hline = NR; nm = 0; np = 0; nbody = 0
  next
}
{
  if (!inhunk) fail(NR " 行目: hunk の前に余計な行がある。@@ の行から渡すこと")
  c = substr($0, 1, 1)
  if (c == "-") minus[++nm] = substr($0, 2)
  else if (c == "+") plus[++np] = substr($0, 2)
  else if (c == " ") fail(NR " 行目: 文脈行がある。git diff HEAD -U0 の hunk を写すこと")
  else if (c != "\\") fail(NR " 行目: hunk の本文は - か + で始まる")
  body[++nbody] = $0
}
END {
  if (failed) exit 65
  finish()
  if (nh == 0) fail("hunk が無い")
  for (i = cur; i <= N; i++) expected[++ne] = head[i]
  printf "" > out_expected
  for (i = 1; i <= ne; i++) print expected[i] > out_expected
}
' "$tmp/hunks" || exit $?

# 3
cat "$tmp/renumbered" >> "$tmp/patch"
git apply --cached --unidiff-zero --whitespace=nowarn "$tmp/patch" ||
  die 1 "$path: git apply が失敗した (index は当てる前のまま)"

# 4
git cat-file blob ":$path" | LC_ALL=C awk '{print}' > "$tmp/actual"
if ! cmp -s "$tmp/expected" "$tmp/actual"; then
  git reset -q -- "$path"
  {
    echo "apply-hunks.sh: $path: index が hunk どおりにならなかった。index は当てる前に戻した"
    diff -u --label 'hunk どおり' --label 'index' "$tmp/expected" "$tmp/actual" | head -n 40
  } >&2
  exit 1
fi

printf '%s: hunk %d 件を index に当てた\n' "$path" "$(grep -c '^@@ ' "$tmp/renumbered")"
sed -n 's/^\(@@ [^@]* @@\).*/  \1/p' "$tmp/renumbered"
