#!/usr/bin/env bash
# setup-local-https の生成のスクリプト (assets/generate.sh) と、生成した issue-certs.sh のテスト。
#
# 使い方:
#   tests/setup-local-https/run-tests.sh
#
# 終了ステータス:
#   0   全部通った
#   1   通らない項目がある
#
# Docker と mkcert は要らない。生成は使い捨ての場所に行い、mkcert は差し替える。
# 見るのは、構成ごとに置くファイル・埋め残しが無いこと・README と php/local.ini への差し込み・終了コード (0・1・3)・
# 値の中の sed の文字 (\ & |)・issue-certs.sh が認証局の無いときに発行しないこと。
# macOS の CI では、テストされる側を macOS 標準の bash と BSD のコマンドで動かす (tests/macos/bash)。
set -u

cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../.. && pwd)
SKILL=$ROOT/skills/setup-local-https
G=$SKILL/assets/generate.sh

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bash_bin=$(command -v bash)

pass=0 fail=0
ok() { printf '  ok %s\n' "$1"; pass=$((pass+1)); }
ng() { printf '  NG %s\n' "$1"; [ -z "${2:-}" ] || printf '%s\n' "$2" | sed 's/^/       | /'; fail=$((fail+1)); }
# $1: 名前, $2: 通らないときに添える出力, 残り: 判定のコマンド
expect() { local name=$1 detail=$2; shift 2; if "$@"; then ok "$name"; else ng "$name" "$detail"; fi; }

# 生成する。$1: backend, $2: 置き場所, 残り: KEY=VALUE。出力は $tmp/out、終了コードは $tmp/rc
gen() {
  local b=$1 dir=$2
  shift 2
  "$bash_bin" "$G" "$b" "$dir" "$@" > "$tmp/out" 2>&1
  echo $? > "$tmp/rc"
}
rc() { cat "$tmp/rc"; }
out() { cat "$tmp/out"; }
# 置いたファイルの一覧 (環境のフォルダからの相対パス。空白で区切って 1 行)
files() { (cd "$1" && find . -type f | sed 's|^\./||' | LC_ALL=C sort | paste -s -d ' ' -); }

common=(PROJECT=t-dev 'HOSTS=t.localhost, localhost' 'HOST_LIST=t.localhost localhost' HTTPS_PORT=8443
  HTTPS_URL=https://t.localhost:8443/ UID=1000 GID=1000)
php=(SITE=../../site DOCROOT=public PHP_VERSION=8.5 MAX_BODY=16 HTTP_PORT=8080)

# 構成ごとに置くファイル
want_of() {
  case $1 in
    static|proxy) echo 'README.md caddy/Caddyfile certs/.gitignore compose.yml issue-certs.sh' ;;
    php-caddy) echo 'README.md caddy/Caddyfile certs/.gitignore compose.yml issue-certs.sh php/Dockerfile php/local.ini' ;;
    php-nginx) echo 'README.md caddy/Caddyfile certs/.gitignore compose.yml issue-certs.sh nginx/default.conf php/Dockerfile php/local.ini' ;;
    php-apache) echo 'README.md apache/Dockerfile apache/site.conf caddy/Caddyfile certs/.gitignore compose.yml issue-certs.sh php/Dockerfile php/local.ini' ;;
  esac
}
# $1 をファイル $2 が含まない
lacks() { ! grep -qF -- "$1" "$2"; }

echo "== 構成ごとの生成"
for b in static proxy php-caddy php-nginx php-apache; do
  d=$tmp/gen/$b
  extra=("ENV_DIR=docker/$b")
  case $b in
    static) extra+=('SITE=../../a&b|c\d') ;;
    proxy) extra+=(APP_PORT=5173) ;;
    php-caddy) extra+=("${php[@]}") ;;
    php-nginx) extra+=("${php[@]}" UPSTREAM=nginx:80) ;;
    php-apache) extra+=("${php[@]}" UPSTREAM=apache:80) ;;
  esac
  gen "$b" "$d" "${common[@]}" "${extra[@]}"
  expect "$b: 終了 0" "$(out)" test "$(rc)" = 0
  want=$(want_of "$b") have=$(files "$d")
  expect "$b: 置くファイル" "want: $want
have: $have" test "$have" = "$want"
  left=$(grep -rnE '__[A-Z_]+__' "$d" | grep -vE 'README\.md:[0-9]+:.*__(TITLE|PURPOSE|BUILD_COMMANDS|SERVE_NOTES)__')
  expect "$b: README の書き起こしの分のほかに埋め残しが無い" "$left" test -z "$left"
  todo=$(grep -oE '__(TITLE|PURPOSE|BUILD_COMMANDS|SERVE_NOTES)__' "$d/README.md" | paste -s -d ' ' -)
  expect "$b: README の書き起こしの分を残す" "$todo" test "$todo" = "__TITLE__ __PURPOSE__ __BUILD_COMMANDS__ __SERVE_NOTES__"
  expect "$b: 書き起こすものの一覧を出す" "$(out)" grep -qF 'README で書き起こすもの:' "$tmp/out"
  expect "$b: certs/.gitignore はそのまま写す" "" cmp -s "$SKILL/assets/front/certs.gitignore" "$d/certs/.gitignore"
  expect "$b: README に証明書の節を差し込む" "" grep -qx '## 証明書' "$d/README.md"
  case $b in
    php-*) expect "$b: README に PHP の節を差し込む" "" grep -qF '**PHP の設定。**' "$d/README.md" ;;
    *) expect "$b: README に PHP の節を差し込まない" "" lacks '**PHP の設定。**' "$d/README.md" ;;
  esac
  # php/local.ini の送れる大きさのコメントは、その構成にあるファイルだけを指す
  case $b in
    php-caddy)
      expect "$b: local.ini の送れる大きさは Caddyfile とそろえると書く" "" grep -qF '（caddy/Caddyfile）とそろえる' "$d/php/local.ini"
      expect "$b: local.ini は nginx に触れない" "" lacks 'nginx' "$d/php/local.ini" ;;
    php-nginx)
      expect "$b: local.ini の送れる大きさは nginx/default.conf とそろえると書く" "" grep -qF '（nginx/default.conf）とそろえる' "$d/php/local.ini" ;;
    php-apache)
      expect "$b: local.ini の送れる大きさは、ここの値が先に効くと書く" "" grep -qF 'ここの値が先に効く' "$d/php/local.ini"
      expect "$b: local.ini は nginx に触れない" "" lacks 'nginx' "$d/php/local.ini" ;;
  esac
  expect "$b: issue-certs.sh にホスト名を埋める" "$(grep -n '^HOSTS=' "$d/issue-certs.sh")" grep -qx 'HOSTS=(t.localhost localhost)' "$d/issue-certs.sh"
done
expect "値の中の \\ & | をそのまま埋める" "$(grep -n srv/site "$tmp/gen/static/compose.yml")" \
  grep -qF -- '- ../../a&b|c\d:/srv/site:ro' "$tmp/gen/static/compose.yml"
expect "Caddy の設定にホスト名を埋める" "" grep -qx 't.localhost, localhost {' "$tmp/gen/php-nginx/caddy/Caddyfile"
expect "後ろへ渡す先を埋める" "" grep -qF 'reverse_proxy apache:80' "$tmp/gen/php-apache/caddy/Caddyfile"

echo "== 止まるとき"
gen static "$tmp/gen/static" PROJECT=x
expect "既にあるフォルダには上書きせず、終了 1" "$(out)" test "$(rc)" = 1
expect "既にあるフォルダの中身を変えない" "" grep -q 'name: t-dev' "$tmp/gen/static/compose.yml"

gen static "$tmp/noenv" "${common[@]}" SITE=../../dist
expect "README の外の埋め残し (ENV_DIR を渡さない) で終了 3" "$(out)" test "$(rc)" = 3
expect "埋め残しの場所を出す" "$(out)" grep -qE 'README\.md:[0-9]+:cd __ENV_DIR__$' "$tmp/out"

gen nope "$tmp/nope" "${common[@]}"
expect "無い backend で終了 1" "$(out)" test "$(rc)" = 1
expect "無い backend では何も作らない" "" test ! -e "$tmp/nope"

gen static "$tmp/badkey" PROJECT=x 'site=../../dist'
expect "KEY=VALUE の形でないもので終了 1" "$(out)" test "$(rc)" = 1
expect "KEY=VALUE の形でないときは何も作らない" "" test ! -e "$tmp/badkey"

"$bash_bin" "$G" static > "$tmp/out" 2>&1; echo $? > "$tmp/rc"
expect "引数が足りなければ終了 1" "$(out)" test "$(rc)" = 1
"$bash_bin" "$G" --help > "$tmp/out" 2>&1; echo $? > "$tmp/rc"
expect "--help は終了 0" "$(out)" test "$(rc)" = 0
expect "--help に backend の一覧を出す" "$(out)" grep -qx 'backend: php-apache php-caddy php-nginx proxy static' "$tmp/out"

echo "== issue-certs.sh"
# mkcert の差し替え。-CAROOT は STUB_CAROOT を返し、発行は引数を残して証明書と鍵を置く
mkdir -p "$tmp/bin"
cat > "$tmp/bin/mkcert" <<'EOF'
#!/usr/bin/env bash
if [ "$1" = -CAROOT ]; then printf '%s\n' "$STUB_CAROOT"; exit 0; fi
printf '%s\n' "$@" > "$STUB_LOG"
[ "$1" = -cert-file ] && : > "$2" && : > "$4"
EOF
chmod +x "$tmp/bin/mkcert"
# mkcert の無い PATH。issue-certs.sh と、macOS の CI の bash の差し替え (tests/macos/bash) が使うものだけを置く
mkdir -p "$tmp/nomkcert"
for c in dirname mkdir tr grep paste; do
  ln -s "$(command -v "$c")" "$tmp/nomkcert/$c"
done

ic=$tmp/gen/php-apache/issue-certs.sh
certs=$tmp/gen/php-apache/certs
# macOS の mkcert -CAROOT は ~/Library/Application Support/mkcert で、空白を含む
export STUB_CAROOT="$tmp/Application Support/mkcert" STUB_LOG=$tmp/mkcert.log
mkdir -p "$STUB_CAROOT"

PATH=$tmp/nomkcert "$bash_bin" "$ic" > "$tmp/out" 2>&1; echo $? > "$tmp/rc"
expect "mkcert が無ければ終了 1" "$(out)" test "$(rc)" = 1
expect "mkcert が無ければ入れ方を出す" "$(out)" grep -qF 'brew install mkcert' "$tmp/out"

PATH=$tmp/bin:$PATH "$bash_bin" "$ic" > "$tmp/out" 2>&1; echo $? > "$tmp/rc"
expect "認証局が無ければ終了 1" "$(out)" test "$(rc)" = 1
expect "認証局が無ければ発行しない" "" test ! -e "$STUB_LOG"
expect "認証局の場所を出す (空白を含んでも)" "$(out)" grep -qF "（${STUB_CAROOT}）" "$tmp/out"

: > "$STUB_CAROOT/rootCA.pem"
PATH=$tmp/bin:$PATH "$bash_bin" "$ic" > "$tmp/out" 2>&1; echo $? > "$tmp/rc"
expect "認証局があれば終了 0" "$(out)" test "$(rc)" = 0
args=$(paste -s -d ' ' - < "$STUB_LOG" 2>/dev/null)
expect "certs/ に証明書と鍵を、埋めたホスト名で発行する" "$args" \
  test "$args" = "-cert-file $certs/local.pem -key-file $certs/local-key.pem t.localhost localhost"
expect "証明書と鍵を certs/ に置く" "" test -e "$certs/local.pem" -a -e "$certs/local-key.pem"

echo
echo "pass=$pass fail=$fail"
[ "$fail" -eq 0 ]
