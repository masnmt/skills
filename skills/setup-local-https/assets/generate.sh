#!/usr/bin/env bash
# setup-local-https の Step 3: 資産を環境のフォルダに写し、プレースホルダを埋める。
#
# 使い方: generate.sh <backend> <環境のフォルダ> KEY=VALUE...
#   backend は assets/backends/ の下のフォルダの名前（static・proxy・php-caddy・php-nginx・php-apache）。
#   KEY=VALUE は、テンプレートの __KEY__ を VALUE に置き換える（例: PROJECT=myapp-dev 'HOSTS=myapp.localhost, localhost'）。
#   README の書き起こしの分（__TITLE__・__PURPOSE__・__BUILD_COMMANDS__・__SERVE_NOTES__）は渡さなくてよい。埋めずに残し、最後に一覧を出す。
#
# 環境のフォルダが既にあれば、何もせずに止まる（上書きしない）。
# 終了コード: 0 は済み（README の書き起こしだけが残る）、1 は使い方の誤り・既にある、3 は README の外に埋め残しがある。
# macOS 標準の bash 3.2 と BSD のコマンドでも動くように書く（sed -i を使わず、写すときに置き換える）。
set -euo pipefail

assets="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# README で書き起こすプレースホルダ（リポジトリの事情なので、このスクリプトでは埋めない）
readme_only='TITLE|PURPOSE|BUILD_COMMANDS|SERVE_NOTES'

usage() {
  # 先頭のコメントのまとまり（2 行目から、# で始まらない行の手前まで）
  awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "${BASH_SOURCE[0]}"
  printf '\nbackend: %s\n' "$(cd "$assets/backends" && echo *)"
}

if [ "${1:-}" = -h ] || [ "${1:-}" = --help ]; then usage; exit 0; fi
if [ $# -lt 2 ]; then usage >&2; exit 1; fi
backend=$1 env=$2
shift 2
b="$assets/backends/$backend"
if [ ! -d "$b" ]; then echo "backend がありません: ${backend}（$(cd "$assets/backends" && echo *)）" >&2; exit 1; fi
if [ -e "$env" ]; then echo "既にあります: ${env}（上書きしません）" >&2; exit 1; fi
# php/local.ini の送れる大きさのコメントは、そろえる先が構成で違う (nginx・Caddy・どこにも無い) ので、構成ごとに持つ
note="$assets/php/body-limit/$backend.ini"
case "$backend" in
  php-*) if [ ! -f "$note" ]; then echo "送れる大きさのコメントがありません: $note" >&2; exit 1; fi ;;
esac

# 置き換えの式を KEY=VALUE から組み立てる。値の中の sed の置き換えの文字 \ & | は逃がす
# （bash の ${v//…/…} では逃がさない。置き換えの文字列の & の扱いが bash 5.2 の patsub_replacement から変わった）。
# 何も渡されなくても sed に式が要るので、何もしない式を 1 つ置く
exprs=(-e 's/^//')
for kv in "$@"; do
  if ! [[ $kv =~ ^[A-Z_]+= ]]; then echo "KEY=VALUE の形ではありません: $kv" >&2; exit 1; fi
  k=${kv%%=*}
  v=$(printf '%s\n' "${kv#*=}" | sed 's/[\\&|]/\\&/g')
  exprs+=(-e "s|__${k}__|${v}|g")
done

# 写しながら埋める
render() {
  mkdir -p "$(dirname "$2")"
  sed "${exprs[@]}" "$1" > "$2"
}

mkdir -p "$env/certs"
render "$assets/front/issue-certs.sh" "$env/issue-certs.sh"
cp "$assets/front/certs.gitignore" "$env/certs/.gitignore"
# Caddy の設定は、backend が持っていればそれを、無ければ前段の共通のもの（後ろへ渡すだけ）を使う
if [ ! -f "$b/caddy/Caddyfile.template" ]; then
  render "$assets/front/Caddyfile.template" "$env/caddy/Caddyfile"
fi
case "$backend" in
  php-*)
    render "$assets/php/Dockerfile.template" "$env/php/Dockerfile"
    render "$assets/php/local.ini.template" "$env/php/local.ini"
    ;;
esac
# backend の中身は一覧で拾わず全部写す（.template を外す）
(cd "$b" && find . -type f -print0) | while IFS= read -r -d '' f; do
  out="$env/${f#./}"
  render "$b/$f" "${out%.template}"
done

# ファイル $1 の行 $2 を、ファイル $3 の中身で置き換える
splice() {
  awk -v line="$2" -v src="$3" '$0 == line { while ((getline l < src) > 0) print l; close(src); next } { print }' \
    "$1" > "$1.tmp"
  mv "$1.tmp" "$1"
}
# README に、証明書の節と（PHP の構成なら）PHP の節を差し込む
splice "$env/README.md" __CERTS_SECTION__ "$assets/front/certs-section.md"
splice "$env/README.md" __PHP_SECTION__ "$assets/php/README-section.md"
case "$backend" in
  php-*) splice "$env/php/local.ini" __BODY_LIMIT_NOTE__ "$note" ;;
esac

echo "生成しました: ${env}（backend: ${backend}）"
left="$(grep -rnE '__[A-Z_]+__' "$env" | grep -vE "README\.md:[0-9]+:.*__(${readme_only})__" || true)"
todo="$(grep -noE "__(${readme_only})__" "$env/README.md" || true)"
if [ -n "$todo" ]; then
  echo "README で書き起こすもの:"
  printf '%s\n' "$todo" | sed 's/^/  /'
fi
if [ -n "$left" ]; then
  echo "埋め残しがあります（KEY=VALUE で渡す）:" >&2
  printf '%s\n' "$left" | sed 's/^/  /' >&2
  exit 3
fi
