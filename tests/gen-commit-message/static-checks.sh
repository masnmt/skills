#!/usr/bin/env bash
# gen-commit-message の静的検査。実行物の挙動は隣の run-tests.sh (ゴールデンテスト) が見る。
# ここで見るのは、スキルの文書と frontmatter が規約から外れていないか。
# run-tests.sh から呼ばれるので、単体で流すのは検査だけを見たいときだけ。
#
# 使い方:
#   tests/gen-commit-message/static-checks.sh
#
# どこから呼んでもよい (スクリプトの位置を基準にする)。
#
# 検査:
#   1. md-checks.sh (review-readme スキルの検査) の自己適用。実行時に読まれる md が対象
#   2. SKILL.md と references/*.md が指す references/ のファイルが実在するか
#   3. スキルの中から保守用の文書 (MAINTAINING/ など) を指していないか
#   4. `git commit -a` / `commit.sh -a` / `git add -A` が、想定の 2 ファイルの外に無いか
#   5. shellcheck (references/ の実行物と tests/gen-commit-message/ のスクリプト)
#   6. frontmatter の整合性
#   7. frontmatter の metadata.version が semver か
#   8. 地の文の強調の密度 (合否ではなく報告)
#
# 終了ステータス:
#   0   指摘なし (飛ばした検査があっても 0。飛ばしたことは出力に出す)
#   1   指摘あり
#
# **set -e を付けないこと。** grep は「一致なし」で終了 1 を返すし、各検査は
# 落ちても最後まで流したい。1 つ目の指摘で止まると、残りの検査を通したかどうかが
# 分からなくなる。
set -u

cd "$(dirname "$0")/../../skills/gen-commit-message" || exit 1
TESTS=../../tests/gen-commit-message

fail=0
note() { printf '\n=== %s ===\n' "$1"; }
bad()  { printf '  %s\n' "$1"; fail=1; }

# 実行時に読まれる md (SKILL.md と references/ の文書)
RUNTIME_MD=(SKILL.md references/*.md)

# 1. md-checks.sh の自己適用 ------------------------------------------------
# md-checks.sh は review-readme スキルの持ち物で、このリポジトリには無い。写しを持つと
# 2 か所でずれるので、入っている review-readme のものを借りる。場所は MD_CHECKS で
# 差し替えられる。見つからなければ名指しで飛ばす (合否には数えない)
note "md-checks.sh の自己適用"
md_checks=${MD_CHECKS:-$HOME/.claude/skills/review-readme/references/md-checks.sh}
if [ -x "$md_checks" ]; then
  log=$(mktemp)
  "$md_checks" "${RUNTIME_MD[@]}" > "$log" 2>&1
  # `=== <path> ===` の下に何か出ていれば指摘。ヘッダだけの行は読み飛ばす
  if awk '/^=== /{h=$0; next} NF{if (h!="") {print h; h=""} print "  "$0}' "$log" | grep -q .; then
    awk '/^=== /{h=$0; next} NF{if (h!="") {print "  "h; h=""} print "    "$0}' "$log"
    fail=1
  else
    echo "  指摘なし (${#RUNTIME_MD[@]} ファイル)"
  fi
  rm -f "$log"
else
  echo "  飛ばした: md-checks.sh が無い ($md_checks)。review-readme スキルを入れるか MD_CHECKS で場所を渡す"
fi

# 2. 参照ポインタの実在 -------------------------------------------------------
note "参照ポインタ (references/ の実在)"
refs=$(for f in "${RUNTIME_MD[@]}"; do
         grep -o 'references/[a-zA-Z0-9._-]\+' "$f" | sort -u | while read -r r; do
           [ -e "$r" ] || printf '参照先が無い: %s -> %s\n' "$f" "$r"
         done
       done)
if [ -n "$refs" ]; then
  printf '  %s\n' "$refs"
  fail=1
else
  echo "  すべて実在"
fi

# 3. 保守用の文書を指していないか -------------------------------------------
# スキルのディレクトリは npx skills add で丸ごと利用者の環境へ入るので、指した先は
# 利用者の手元に無い。実行中のモデルが辿れば、届かない参照で手が止まる。
# **MAINTAINING を前方一致で見ないこと。** 利用者のリポジトリにある似た名前の
# ディレクトリを例に挙げただけで当たる。指しているかを見たいので、パスか
# ファイル名として現れた形だけを拾う
note "guard grep (スキルの中から保守用の文書を指していないこと)"
if grep -rnE 'MAINTAINING(/|\.md)|EMACS_CONFIG_GUIDE|SKILLS_EVALUATION' . ; then
  bad "↑ スキルの中から保守用の文書を指している"
else
  echo "  ヒットなし"
fi

# 4. `-a` / `-A` が増えていないか --------------------------------------------
# `git commit -a` / `git add -A` が現れる実行時 md は SKILL.md と references/commit-amend.md
# だけ。`commit.sh -a` も同じ (引数を git commit にそのまま渡す)。どれも束の外の変更まで
# 拾うので、他の場所にテンプレートとして増えると、束を分ける経路が黙って壊れる
# (束1 のメッセージで全部入る。終了コード 0)
note "guard grep (git commit -a / commit.sh -a / git add -A が想定の 2 ファイルの外に無いこと)"
# commit.sh はテンプレートで `"…/commit.sh" --expect <指紋> -a` と書くので、閉じ引用符と --expect を挟んでも拾う
ga_hits=$(grep -lE '(git commit|commit\.sh"?)( --expect [^ ]+)?( --amend)? -a|git add -A' "${RUNTIME_MD[@]}" |
  grep -vxF -e SKILL.md -e references/commit-amend.md)
if [ -n "$ga_hits" ]; then
  printf '  %s\n' "$ga_hits"
  bad "↑ -a / -A は束の外の変更まで拾う。テンプレートを増やさず束のパス指定にすること"
else
  echo "  ヒットなし (SKILL.md と references/commit-amend.md の外)"
fi

# 5. shellcheck --------------------------------------------------------------
note "shellcheck"
if command -v shellcheck >/dev/null 2>&1; then
  # SC1091 は除く。source 先が実行時にしか決まらない (BASH_SOURCE 相対) ので、
  # 静的には追えないのが正常
  sc_out=$(shellcheck -e SC1091 references/*.sh "$TESTS"/*.sh 2>&1)
  if [ -n "$sc_out" ]; then
    printf '%s\n' "$sc_out"
    fail=1
  else
    echo "  指摘なし"
  fi
else
  echo "  飛ばした: shellcheck が無い"
fi

# 6. frontmatter の整合性 ----------------------------------------------------
note "frontmatter"
fm_fail=$fail
f=SKILL.md
# `---` は 1 行目と閉じの 2 本だけ。コメントに 3 つ続けて書くとそこで
# frontmatter が終わり、コメントが指示部にこぼれる
d=$(grep -c '^---$' "$f")
[ "$d" -eq 2 ] || bad "--- が $d 本 (2 本であること)"
head -1 "$f" | grep -q '^---$' || bad "1 行目が --- でない"

fm=$(awk 'NR==1&&/^---$/{next} /^---$/{exit} {print}' "$f")

# name はディレクトリ名と揃える。違うと /<name> と npx skills add の --skill がずれる
nm=$(printf '%s\n' "$fm" | sed -n 's/^name: *//p')
[ "$nm" = gen-commit-message ] || bad "name が gen-commit-message でない ($nm)"

# allowed-tools は明示する。無いと呼び出し元セッションの許可設定次第になる
printf '%s\n' "$fm" | grep -q '^allowed-tools:' || bad "allowed-tools が無い"

# effort は列挙から選ぶ。無効な値は警告なく捨てられ、セッションの effort が使われる
e=$(printf '%s\n' "$fm" | sed -n 's/^effort: *//p')
case "$e" in
  low|medium|high|xhigh|max|[0-9]*|'') : ;;
  *) bad "effort が無効な値 '$e' (low/medium/high/xhigh/max か整数)" ;;
esac

# model: inherit にしない。呼び出し方次第で高いモデルを消費する
printf '%s\n' "$fm" | grep -q '^model: *inherit' && bad "model: inherit になっている"

[ "$fail" -eq "$fm_fail" ] && echo "  整合"

# 7. metadata.version -------------------------------------------------------
# 版の正本は frontmatter の metadata.version (CONTRIBUTING.md の「版」)。リポジトリ全体の
# 形と CHANGELOG.md・タグとの突き合わせは .github/scripts/skill-versions.sh が見る
note "metadata.version"
ver=$(printf '%s\n' "$fm" | awk '/^metadata:/{m=1; next} m && /^[^[:space:]#]/{m=0} m && /^[[:space:]]+version:/{sub(/^[[:space:]]+version:[[:space:]]*/, ""); print; exit}')
if [ -z "$ver" ]; then
  bad "frontmatter に metadata.version が無い"
elif ! printf '%s\n' "$ver" | grep -Eq '^"(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)"$'; then
  bad "metadata.version が引用符つきの X.Y.Z でない ($ver)"
else
  echo "  $ver"
fi

# 8. 強調密度 ----------------------------------------------------------------
# **これは合否ではなく数値の報告。** 箇条書きの先頭ラベルは構造なので密度に
# 関係なく残す規約で、ラベルが主体の節は率が上がって当然。地の文だけを見ること
note "強調密度 (地の文。ラベルは構造なので除く)"
for f in "${RUNTIME_MD[@]}"; do
  ne=$(grep -c '[^[:space:]]' "$f")
  [ "$ne" -gt 0 ] || continue
  em=$(grep -o '\*\*[^*]\+\*\*' "$f" | wc -l)
  lbl=$(grep -o '^[[:space:]]*[-|] \*\*[^*]\+\*\*' "$f" | wc -l)
  body=$((em - lbl))
  pct=$((body * 100 / ne))
  [ "$pct" -ge 15 ] && printf '  %-34s 地の文 %2d / 非空 %3d = %2d%%\n' "$f" "$body" "$ne" "$pct"
done
echo "  (15% 以上のものだけ挙げた。地の文の強調は破ると黙って壊れるものだけ残す)"

# ---------------------------------------------------------------------------
printf '\n'
if [ "$fail" -eq 0 ]; then
  echo "指摘なし"
else
  echo "指摘あり (上を見ること)"
fi
exit "$fail"
