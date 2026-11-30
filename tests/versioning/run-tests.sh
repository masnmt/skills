#!/usr/bin/env bash
# 版の突き合わせ (.github/scripts/skill-versions.sh) のテスト。
#
# 使い方:
#   tests/versioning/run-tests.sh
#
# どこから呼んでもよい (スクリプトの位置を基準にする)。
#
# 終了ステータス:
#   0   全部通った
#   1   通らない項目がある
#
# 使い捨てのリポジトリにスキルを 2 つ置き、タグを打ったり中身を変えたりして、
# 終了ステータスと出力の要所を見る。期待値ファイルは持たない。
#
# **利用者の git の設定を読まない** (GIT_CONFIG_GLOBAL=/dev/null・GIT_CONFIG_NOSYSTEM=1)。
set -u

cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../.. && pwd)
SV=$ROOT/.github/scripts/skill-versions.sh

export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

pass=0 fail=0
# $1: 名前, $2: 期待する終了ステータス, $3: 出力に含まれるべき文字列 (空なら見ない), 残り: 流すコマンド
check() {
  local name=$1 want=$2 grep_for=$3; shift 3
  "$@" > "$tmp/out" 2>&1
  local got=$?
  if [ "$got" -ne "$want" ]; then
    printf '  NG %s (exit %d, 期待 %d)\n' "$name" "$got" "$want"; sed 's/^/       /' "$tmp/out"; fail=$((fail+1)); return
  fi
  if [ -n "$grep_for" ] && ! grep -qF -- "$grep_for" "$tmp/out"; then
    printf '  NG %s (「%s」が出ない)\n' "$name" "$grep_for"; sed 's/^/       /' "$tmp/out"; fail=$((fail+1)); return
  fi
  printf '  ok %s\n' "$name"; pass=$((pass+1))
}

# $1: 名前, $2: 版 (書いたまま。引用符も含める), $3: CHANGELOG の最初の節の見出し (空なら CHANGELOG を作らない)
skill() {
  mkdir -p "skills/$1"
  printf -- '---\nname: %s\ndescription: テスト用\n# 版のコメント\nmetadata:\n  version: %s\n---\n\n# %s\n' \
    "$1" "$2" "$1" > "skills/$1/SKILL.md"
  if [ -n "$3" ]; then
    printf '# 変更記録\n\n%s\n\n本文 %s\n\n- 項目\n\n## 0.9.0 (2026-01-01)\n\n古い版\n' "$3" "$1" > "skills/$1/CHANGELOG.md"
  fi
}

R=$tmp/repo
mkdir -p "$R" && cd "$R" || exit 1
git init -q -b main
git config user.email t@example.com; git config user.name テスト
skill alpha '"1.0.0"' '## 1.0.0 (2026-11-30)'
skill beta '"2.1.0"' '## 2.1.0 (2026-11-30)'
mkdir -p tests && echo t > tests/t.sh
git add -A && git commit -qm 'はじめ'

echo "skill-versions.sh"
check "list は名前と版"                 0 "beta	2.1.0"                  "$SV" list
check "タグが無ければ通り、未発行と出す" 0 "alpha 1.0.0 (未発行)"        "$SV" check
check "pending はタグの無い版を全部出す" 0 "beta	2.1.0	beta-v2.1.0"      "$SV" pending
check "notes は今の版の節の本文だけ"     0 "本文 alpha"                   "$SV" notes alpha
"$SV" notes alpha > "$tmp/notes"
if grep -q '古い版' "$tmp/notes" || [ -z "$(head -1 "$tmp/notes")" ] || [ -z "$(tail -1 "$tmp/notes")" ]; then
  printf '  NG notes が次の節まで読むか、前後の空行が残る\n'; sed 's/^/       /' "$tmp/notes"; fail=$((fail+1))
else
  printf '  ok notes は次の節の前で止まり、前後の空行を落とす\n'; pass=$((pass+1))
fi

git tag alpha-v1.0.0 && git tag beta-v2.1.0
check "タグを打てば pending は空"        0 ""                             "$SV" pending
[ -s "$tmp/out" ] && { printf '  NG pending が空でない\n'; fail=$((fail+1)); }
check "変えていなければタグありで通る"   0 "alpha 1.0.0 (タグあり)"       "$SV" check

echo more >> tests/t.sh && git commit -qam 'スキルの外を変えた'
check "スキルの外の変更では版は要らない" 0 ""                             "$SV" check

echo '追記' >> skills/alpha/SKILL.md && git commit -qam 'alpha を変えた'
check "変えたのに版が同じなら落ちる"     1 "skills/alpha/ が alpha-v1.0.0 から変わっているのに" "$SV" check
check "落ちるのは変えたスキルだけ"       1 "beta 2.1.0 (タグあり)"        "$SV" check

sed -i 's/version: "1.0.0"/version: "1.1.0"/' skills/alpha/SKILL.md
check "版を上げても CHANGELOG が古ければ落ちる" 1 "最初の節が「## 1.1.0 (YYYY-MM-DD)」でない" "$SV" check

sed -i 's/^## 1.0.0 (2026-11-30)$/## 1.1.0 (2026-12-01)/' skills/alpha/CHANGELOG.md
check "版と CHANGELOG を上げれば通る"    0 "alpha 1.1.0 (未発行)"         "$SV" check
check "上げた版だけが pending に出る"    0 "alpha	1.1.0	alpha-v1.1.0"    "$SV" pending
grep -q beta "$tmp/out" && { printf '  NG pending に beta が出る\n'; fail=$((fail+1)); }

sed -i 's/version: "1.1.0"/version: "0.9.9"/' skills/alpha/SKILL.md
sed -i 's/^## 1.1.0 (2026-12-01)$/## 0.9.9 (2026-12-01)/' skills/alpha/CHANGELOG.md
check "最新のタグより古い版は落ちる"     1 "版 0.9.9 が最新のタグ alpha-v1.0.0 より新しくない" "$SV" check
git checkout -q -- skills/alpha

sed -i 's/version: "2.1.0"/version: 2.1.0/' skills/beta/SKILL.md
check "引用符の無い版は落ちる"           1 "引用符つきの X.Y.Z でない (2.1.0)" "$SV" check
sed -i 's/version: 2.1.0/version: "2.1"/' skills/beta/SKILL.md
check "X.Y.Z でない版は落ちる"           1 "引用符つきの X.Y.Z でない (\"2.1\")" "$SV" check
sed -i 's/version: "2.1"/version: "2.1.0"/; s/^name: beta$/name: gamma/' skills/beta/SKILL.md
check "name がディレクトリ名と違えば落ちる" 1 "name がディレクトリ名と違う (gamma)" "$SV" check
git checkout -q -- skills/beta
sed -i '/^metadata:/,/version:/d' skills/beta/SKILL.md
check "metadata.version が無ければ落ちる"  1 "metadata.version が無い"     "$SV" check
check "pending は読めない版で止まる"     2 "先に check を流すこと"        "$SV" pending
git checkout -q -- skills/beta
rm skills/beta/CHANGELOG.md
check "CHANGELOG.md が無ければ落ちる"    1 "skills/beta/CHANGELOG.md が無い" "$SV" check
git checkout -q -- skills/beta

check "notes は名前が無ければ使い方"     2 "使い方"                       "$SV" notes
check "知らないサブコマンドは使い方"     2 "使い方"                       "$SV" bogus
check "git の外では止まる"               2 "git のリポジトリの中で"       env -C "$tmp" "$SV" list

if command -v shellcheck >/dev/null; then
  check "shellcheck" 0 "" shellcheck "$SV" "$ROOT/tests/versioning/run-tests.sh"
else
  echo "  -- shellcheck が無いので飛ばした"
fi

printf '\n通った %d / 通らない %d\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
