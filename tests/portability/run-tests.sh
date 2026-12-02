#!/usr/bin/env bash
# 配るスクリプト (skills/ の下) が、macOS 標準の bash 3.2 と BSD のコマンドで動く書き方かを字面で見る。
# 決まりは CONTRIBUTING.md の「配るスクリプトは macOS で動くように書く」。
#
# 動かして確かめるのは CI の tests-macos で、そちらはテストが通る経路しか見ない。
# ここは全部の行を見る。とくに「$変数 の直後に日本語」は Linux の bash 3.2 では再現せず
# macOS でしか落ちないので、Linux の CI ではここだけが網になる。
#
# コメントの行 (先頭が #) は見ない。決まりの説明に語が出てくるため。
set -u
cd "$(dirname "$0")/../.." || exit 1

files=()
while IFS= read -r f; do files+=("$f"); done < <(
  { find skills -name '*.sh' -type f; echo skills/setup-e2e-cli/assets/e2e-cli.sh.template; } | sort)
# 見る相手が無いと、どの項目も「当たらない」で通ってしまう
for f in ${files[@]+"${files[@]}"}; do
  [ -f "$f" ] || { echo "  NG 見るファイルが無い: $f"; exit 1; }
done
[ "${#files[@]}" -gt 1 ] || { echo "  NG 見るファイルが見つからない"; exit 1; }

pass=0; fail=0
# $1: 項目名, $2: grep -E のパターン。バイトで見たいので LC_ALL=C で引く
forbid() {
  local hits rc
  hits=$(LC_ALL=C grep -nE -- "$2" "${files[@]}")
  rc=$?
  if [ "$rc" -gt 1 ]; then
    printf '  NG %s (grep が終了 %d。パターンかファイルの誤り)\n' "$1" "$rc"
    fail=$((fail+1))
    return
  fi
  hits=$(printf '%s\n' "$hits" | LC_ALL=C grep -vE '^[^:]+:[0-9]+:[[:space:]]*#')
  if [ -z "$hits" ]; then
    printf '  ok %s\n' "$1"
    pass=$((pass+1))
  else
    printf '  NG %s\n' "$1"
    printf '%s\n' "$hits" | sed 's/^/       | /'
    fail=$((fail+1))
  fi
}

echo '配るスクリプトの書き方'
# macOS の bash 3.2 は、変数名の直後の日本語の 1 バイト目を変数名に含めることがあり、
# `$new_ver・` が `new_ver<バイト>: unbound variable` で止まった (macOS の CI で実測)
# shellcheck disable=SC2016
forbid '$変数 の直後に ASCII でない文字を置かない (${変数} と書く)' \
  '(^|[^\\])\$[A-Za-z_][A-Za-z0-9_]*[^ -~[:space:]]'
forbid 'mapfile と readarray を使わない (bash 4 から)' \
  '(^|[;&|[:space:]])(mapfile|readarray)[[:space:]]'
forbid '連想配列を使わない (bash 4 から)' \
  '(declare|local|typeset)[[:space:]]+-[a-zA-Z]*A'
# shellcheck disable=SC2016
forbid '${var,,} と ${var^^} を使わない (bash 4 から)' \
  '\$\{[A-Za-z_][A-Za-z0-9_]*(,,?|\^\^?)\}'
forbid 'sed -i を使わない (BSD の sed は書き方が違う)' \
  '(^|[^a-z_-])sed[[:space:]]+(-[a-zA-Z]+[[:space:]]+)*-i'
forbid 'xargs -r を使わない (GNU のもの)' \
  'xargs[[:space:]]+(-[a-zA-Z]+[[:space:]]+)*-[a-zA-Z]*r'
forbid 'readlink -f と realpath を使わない (macOS に無いか、古い版に無い)' \
  'readlink[[:space:]]+-f|(^|[^a-z_-])realpath[[:space:]]'
forbid 'find -printf を使わない (GNU のもの)' \
  '(^|[^a-z_-])find[[:space:]].*-printf'

printf '\n通った %d / 通らない %d\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
