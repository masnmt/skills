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
# 対象は references/ の実行物 3 本 (read-status.sh・commit.sh・simplify-range.sh) と、
# commit-amend.md の「hunk の束」の手順。
#
# **ネットワークには出ない。** simplify-range.sh が見るリモートは、使い捨ての bare
# リポジトリを相対パスで参照する。
#
# **git はスタブしない。** 本物を使い捨てのリポジトリに向ける。スタブした git では
# 「どんな引数で呼ばれたか」しか見られないが、本物なら ref がどう動いたかまで見える
# (印の掃除、push 済みの判定)。
set -u

cd "$(dirname "$0")" || exit 1
BASE=$(pwd)
REF=../../skills/gen-commit-message/references
update=0
[ "${1:-}" = "--update" ] && update=1

pass=0; fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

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
  (cd "$tmp/$repo" && LC_ALL=C "$BASE/$REF/read-status.sh" "$@") > "$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >> "$tmp/out"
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

# 衝突は専用の群に出す。きれいに取り込めた c は「入る」側
new_status_repo conflict
CF="$tmp/conflict"
git -C "$CF" checkout -qb other
printf 'b-other\n' > "$CF/b"; printf 'c-other\n' > "$CF/c"; git -C "$CF" commit -qam other
git -C "$CF" checkout -q main
printf 'b-main\n' > "$CF/b"; git -C "$CF" commit -qam main
git -C "$CF" merge -q other >/dev/null 2>&1
run_rs conflict conflict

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


# --- hunk の束 ---------------------------------------------------------------
# commit-amend.md の「hunk の束」の手順をそのまま流す。**検査の対象は git の挙動**で、
# references/ のスクリプトではない。手順は「index に当てて、パスを渡さずにコミットする」
# ことだけに頼っているので、そこが変わると手順が黙って壊れる (パス指定は終了コード 0 の
# まま作業ツリーの中身を入れてしまう)。通しで流せば、次の 4 つが同時に守られる。
#
#   - 行単位に割った patch が --unidiff-zero で index に当たる
#   - パスを渡さない commit は index の内容だけを入れ、作業ツリーに残りを残す
#   - パスを渡す commit は index を捨てて作業ツリーを入れる (手順が避けている罠)
#   - 当たらない patch は終了コードが 0 にならない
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
  echo "--- 束1: 行単位に割った patch を index に当てる"
  printf '%s\n' '--- a/f.txt' '+++ b/f.txt' '@@ -4 +4 @@' '-line 4' '+line 4 束1' > "$tmp/b1.patch"
  LC_ALL=C git -C "$HK" apply --cached --unidiff-zero "$tmp/b1.patch" && echo "apply exit=0"
  echo "--- 束1: 確認 (--index)"
  (cd "$HK" && LC_ALL=C "$BASE/$REF/read-status.sh" --index) | sed -n '1,3p'
  echo "--- 束1: パスを渡さずコミット"
  LC_ALL=C git -C "$HK" commit -q -F - <<'MSG'
束1
MSG
  LC_ALL=C git -C "$HK" show --format= --stat HEAD
  echo "--- 束1 の後、作業ツリーに残ったもの"
  LC_ALL=C git -C "$HK" diff HEAD -U0 -- f.txt | grep '^@@'
  echo "--- 束2: patch を取り直して当てる (HEAD が動いた後)"
  LC_ALL=C git -C "$HK" diff HEAD -U0 -- f.txt > "$tmp/b2.patch"
  LC_ALL=C git -C "$HK" apply --cached --unidiff-zero "$tmp/b2.patch" && echo "apply exit=0"
  LC_ALL=C git -C "$HK" add README.md
  LC_ALL=C git -C "$HK" commit -q -F - <<'MSG'
束2
MSG
  LC_ALL=C git -C "$HK" show --format= --stat HEAD
  echo "--- 分かれた結果 (残差分は無し)"
  LC_ALL=C git -C "$HK" log --format='%s'
  LC_ALL=C git -C "$HK" status --porcelain=v1 -uall
  echo "--- 当たらない patch は落ちる"
  printf '%s\n' '--- a/f.txt' '+++ b/f.txt' '@@ -4 +4 @@' '-line 4 別物' '+line 4 X' > "$tmp/bad.patch"
  LC_ALL=C git -C "$HK" apply --cached --unidiff-zero "$tmp/bad.patch" 2>/dev/null
  printf 'apply exit=%d\n' "$?"
  echo "--- パスを渡すと index を捨てて作業ツリーが入る (手順が避けている罠)"
  sed -i -e '7s/.*/line 7 一部/' "$HK/f.txt"
  printf '%s\n' '--- a/f.txt' '+++ b/f.txt' '@@ -7 +7 @@' '-line 7' '+line 7 一部' > "$tmp/b3.patch"
  sed -i -e '8s/.*/line 8 残り/' "$HK/f.txt"
  LC_ALL=C git -C "$HK" apply --cached --unidiff-zero "$tmp/b3.patch" && echo "apply exit=0"
  LC_ALL=C git -C "$HK" commit -q -F - -- f.txt <<'MSG'
パス指定
MSG
  LC_ALL=C git -C "$HK" show --format= HEAD | grep '^[-+]line'
  echo "--- 罠を踏むと作業ツリーは空になる"
  LC_ALL=C git -C "$HK" status --porcelain=v1 -uall
} > "$tmp/out" 2>&1
compare "hunk/procedure" "hunk/expected/procedure.txt" "$tmp/out"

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

# --- simplify-range.sh -----------------------------------------------------
# 出力に加えて印の有無も期待値に入れる。**印の掃除はこのスクリプト唯一の副作用**で、
# 出力だけ見ていると消えなかったことに気付けない。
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
  (cd "$r" && LC_ALL=C "$BASE/$REF/simplify-range.sh" "$@") > "$tmp/out" 2>&1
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

# 閾値の前後。199 行では黙り、200 行で出る
lines "$SR/a.sh" 199; git -C "$SR" add -A; git -C "$SR" commit -qm 'code 199'
run_sr below-threshold "$SR"
printf 'x\n' >> "$SR/a.sh"; git -C "$SR" commit -qam 'code +1'
run_sr at-threshold "$SR"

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

# 印の後に 200 行。起点が印になり「simplify 後」が付く
lines "$SR/b.sh" 200; git -C "$SR" add -A; git -C "$SR" commit -qm 'code after mark'
run_sr marked "$SR"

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
lines "$SRN/a.sh" 120; git -C "$SRN" add -A; git -C "$SRN" commit -qm 'a'
lines "$SRN/b.sh" 80; git -C "$SRN" add -A; git -C "$SRN" commit -qm 'b'
run_sr never-pushed "$SRN"

# ---------------------------------------------------------------------------
printf '\n'
if [ "$update" -eq 1 ]; then
  echo "期待値を更新した。**差分を git diff で確認すること。**"
  exit 0
fi
printf '一致 %d / 不一致 %d\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
