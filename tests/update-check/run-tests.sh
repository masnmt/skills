#!/usr/bin/env bash
# 導入方法のページに載せる SessionStart フックの例 (docs/guide/skills-update-check.sh と英語版) のテスト。
#
# 使い方:
#   tests/update-check/run-tests.sh
#
# 終了ステータス:
#   0   全部通った
#   1   通らない項目がある
#
# npx を差し替え、skills CLI 1.9.1 が実際に出した出力 (NO_COLOR・端末でない stdout) を返させる。
# 差し替えは、呼ばれた引数と環境変数を残し、印のファイルができるまで返らない
# (フックが裏の処理を待たずに終わるかを見るため)。
# HOME と XDG_CACHE_HOME は使い捨ての場所に向け、利用者の記録には触れない。
set -u

cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../.. && pwd)

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bash_bin=$(command -v bash)

# skills CLI 1.9.1 の check -g の出力 (2026-12-03 に使い捨ての HOME で取った)。
# 更新ありの方は、名前のつなぎを見るために 2 つ目のスキルの行を足した
cat > "$tmp/outdated.txt" <<'EOF'
Checking for skill updates…

Fetching 1 source…
Checking skills from source: masnmt/skills
↑ gen-commit-message has an update
↑ setup-e2e-cli has an update

2 skill(s) can be updated; run npx skills update to install

EOF
cat > "$tmp/uptodate.txt" <<'EOF'
Checking for skill updates…

Fetching 1 source…
Checking skills from source: masnmt/skills
✓ All global skills are up to date


EOF

mkdir -p "$tmp/bin"
cat > "$tmp/bin/npx" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" > "$STUB_LOG/args"
printf 'NO_COLOR=%s DISABLE_TELEMETRY=%s\n' "${NO_COLOR-}" "${DISABLE_TELEMETRY-}" > "$STUB_LOG/env"
# 使い捨ての場所が消えたら (テストが途中で止まったら) 抜ける。待つのは最大 30 秒
i=0
while [ ! -e "$STUB_LOG/go" ] && [ -d "$STUB_LOG" ] && [ "$i" -lt 300 ]; do sleep 0.1; i=$((i+1)); done
cat "$STUB_OUT"
exit "${STUB_RC:-0}"
EOF
chmod +x "$tmp/bin/npx"

# npx の無い PATH。スクリプトと、macOS の CI の bash の差し替え (tests/macos/bash) が使うものだけを置く
mkdir -p "$tmp/nonpx"
for c in mkdir awk rm sed find touch mv tr grep paste; do
  ln -s "$(command -v "$c")" "$tmp/nonpx/$c"
done

pass=0 fail=0
ok() { printf '  ok %s\n' "$1"; pass=$((pass+1)); }
ng() { printf '  NG %s\n' "$1"; [ -z "${2:-}" ] || printf '%s\n' "$2" | sed 's/^/       | /'; fail=$((fail+1)); }
# $1: 名前, $2: 通らないときに添える出力, 残り: 判定のコマンド
expect() { local name=$1 detail=$2; shift 2; if "$@"; then ok "$name"; else ng "$name" "$detail"; fi; }

# 裏の処理が結果を置くのを待つ (最大 10 秒)
wait_result() {
  local i=0
  while [ ! -f "$cache/result" ] && [ "$i" -lt 100 ]; do sleep 0.1; i=$((i+1)); done
  [ -f "$cache/result" ]
}
mtime() { stat -c %Y "$1" 2>/dev/null || stat -f %m "$1"; }

for script in docs/guide/skills-update-check.sh docs/en/guide/skills-update-check.sh; do
  echo "== $script"
  S=$ROOT/$script
  T=$tmp/run-${script//\//-}
  mkdir -p "$T/home" "$T/log"
  export HOME=$T/home XDG_CACHE_HOME=$T/cache STUB_LOG=$T/log
  cache=$XDG_CACHE_HOME/skills-update-check
  export PATH="$tmp/bin:$PATH"

  # 1. 初回: 裏で確かめ、何も出さない。
  # Claude Code はフックの stdout と stderr が閉じるまで待つので、裏の処理がそれを握っていないかを、
  # パイプが閉じるかで見る (最大 5 秒)。握っていても、差し替えの npx を返らせてから先へ進む
  export STUB_OUT=$tmp/outdated.txt STUB_RC=1
  { "$bash_bin" "$S" 2>&1; echo $? > "$T/rc"; } | cat > "$T/out" &
  pid=$!
  i=0; while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 50 ]; do sleep 0.1; i=$((i+1)); done
  if kill -0 "$pid" 2>/dev/null; then held=1; else held=0; fi
  expect "確かめた時刻を残す" "" test -f "$cache/checked"
  touch "$STUB_LOG/go"
  wait "$pid"
  expect "フックの stdout と stderr を裏の処理が握らない" "" test "$held" = 0
  out=$(cat "$T/out"); rc=$(cat "$T/rc")
  if [ "$rc" = 0 ] && [ -z "$out" ]; then ok "初回は何も出さずに終わる"
  else ng "初回は何も出さずに終わる (exit $rc)" "$out"; fi
  if wait_result; then ok "裏で確かめた結果を置く"; else ng "裏で確かめた結果を置く"; fi
  args=$(cat "$STUB_LOG/args"); expect "npx -y skills check -g を流す" "$args" test "$args" = "-y skills check -g"
  env=$(cat "$STUB_LOG/env"); expect "色と利用状況の送信を止める" "$env" test "$env" = "NO_COLOR=1 DISABLE_TELEMETRY=1"
  left=$(cd "$cache" && for f in result.*; do [ -e "$f" ] && echo "$f"; done)
  expect "途中のファイルを残さない" "$left" test -z "$left"

  # 2. 次の起動: 更新を知らせ、7 日たっていないので確かめ直さない
  rm -f "$STUB_LOG/args"
  touch -d '3 days ago' "$cache/checked"; before=$(mtime "$cache/checked")
  out=$("$bash_bin" "$S")
  if printf '%s' "$out" | jq -e '.systemMessage | split("\n") | .[1] == "- gen-commit-message" and .[2] == "- setup-e2e-cli" and .[3] == "" and (.[4] | contains("npx skills update -g"))' >/dev/null 2>&1
  then ok "更新のあるスキルを 1 行に 1 つ並べて systemMessage で知らせる"; else ng "更新のあるスキルを 1 行に 1 つ並べて systemMessage で知らせる" "$out"; fi
  if printf '%s' "$out" | jq -e '.systemMessage | (split("\n") | length == 7 and .[5] == "" and (.[6] | contains("/setup-e2e-cli"))) and (contains("/gen-commit-message") | not)' >/dev/null 2>&1
  then ok "setup- で始まるスキルにだけ、呼び出すコマンドを空行の後に添える"; else ng "setup- で始まるスキルにだけ、呼び出すコマンドを空行の後に添える" "$out"; fi
  expect "知らせた結果を消す" "" test ! -e "$cache/result"
  if [ "$(mtime "$cache/checked")" = "$before" ] && [ ! -e "$STUB_LOG/args" ]; then ok "7 日たっていなければ確かめない"
  else ng "7 日たっていなければ確かめない"; fi

  # 3. その次の起動: 知らせるのは 1 回だけ
  out=$("$bash_bin" "$S")
  expect "2 度は知らせない" "$out" test -z "$out"

  # 4. 最新なら知らせない
  cp "$tmp/uptodate.txt" "$cache/result"
  out=$("$bash_bin" "$S")
  if [ -z "$out" ] && [ ! -e "$cache/result" ]; then ok "最新なら何も出さず、結果を消す"
  else ng "最新なら何も出さず、結果を消す" "$out"; fi

  # 5. 7 日たったら確かめ直す
  rm -f "$STUB_LOG/args"
  export STUB_OUT=$tmp/uptodate.txt STUB_RC=0
  touch -d '8 days ago' "$cache/checked"; before=$(mtime "$cache/checked")
  "$bash_bin" "$S" > "$T/out" 2>&1; out=$(cat "$T/out")
  if wait_result && [ -e "$STUB_LOG/args" ] && [ "$(mtime "$cache/checked")" != "$before" ]; then ok "7 日たったら確かめ直す"
  else ng "7 日たったら確かめ直す" "$out"; fi
  rm -f "$cache/result"

  # 6. 名前の \ と " を JSON のために逃がす
  printf '↑ a"b\\c has an update\n' > "$cache/result"
  out=$("$bash_bin" "$S")
  if printf '%s' "$out" | jq -e '.systemMessage | contains("a\"b\\c")' >/dev/null 2>&1
  then ok "名前の \\ と \" を逃がす"; else ng "名前の \\ と \" を逃がす" "$out"; fi

  # 7. setup- で始まるスキルが無ければ添えず (途中に setup- を含む名前も添えない)、複数あれば 1 行ずつ添える
  printf '↑ gen-commit-message has an update\n↑ my-setup-x has an update\n' > "$cache/result"
  out=$("$bash_bin" "$S")
  if printf '%s' "$out" | jq -e '.systemMessage | contains("my-setup-x") and (contains("/") | not) and (split("\n") | length == 5)' >/dev/null 2>&1
  then ok "setup- で始まるスキルが無ければ添えない"; else ng "setup- で始まるスキルが無ければ添えない" "$out"; fi
  printf '↑ setup-maintainings has an update\n↑ setup-e2e-cli has an update\n' > "$cache/result"
  out=$("$bash_bin" "$S")
  if printf '%s' "$out" | jq -e '.systemMessage | split("\n") | length == 8 and (.[6] | contains("/setup-maintainings")) and (.[7] | contains("/setup-e2e-cli"))' >/dev/null 2>&1
  then ok "setup- で始まるスキルが複数あれば 1 行ずつ添える"; else ng "setup- で始まるスキルが複数あれば 1 行ずつ添える" "$out"; fi

  # 8. npx が無ければ何もしない
  rm -rf "$cache"
  out=$(PATH=$tmp/nonpx "$bash_bin" "$S"); rc=$?
  if [ "$rc" -eq 0 ] && [ -z "$out" ] && [ ! -e "$cache/checked" ]; then ok "npx が無ければ何もしない"
  else ng "npx が無ければ何もしない (exit $rc)" "$out"; fi
done

echo
echo "pass=$pass fail=$fail"
[ "$fail" -eq 0 ]
