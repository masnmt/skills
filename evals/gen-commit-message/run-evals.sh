#!/usr/bin/env bash
# gen-commit-message の評価を claude plugin eval で流す。
#
#   evals/gen-commit-message/run-evals.sh [claude plugin eval の引数...]
#   例: run-evals.sh --case split --runs 1 --max-cost-usd 3
#
# claude plugin eval は plugin のディレクトリを相手にするので、一時ディレクトリに組み立てる。
# スキルは symlink ではなくコピーで置く。symlink の先は、評価の実行の中から読めなかった。
# 結果 (result.json・report.html) は results/<日時>/ に出る。EVAL_OUT で場所を変えられる。
set -euo pipefail

# Bash を許すと、評価は sandbox の中でしか shell を動かさない。Linux (WSL2 を含む) では
# bubblewrap と socat が無いと、どの run も始まる前に断られる。それでも claude plugin eval は
# 終了 0 で、何もしなければ通る判定は通るので、先に止める
if [ "$(uname -s)" = Linux ]; then
  missing=""
  command -v bwrap >/dev/null 2>&1 || missing="$missing bubblewrap"
  command -v socat >/dev/null 2>&1 || missing="$missing socat"
  if [ -n "$missing" ]; then
    echo "評価の sandbox に要るものがありません:$missing (例: sudo apt install$missing)" >&2
    exit 1
  fi
fi

here="$(cd "$(dirname "$0")" && pwd -P)"
repo="$(cd "$here/../.." && pwd -P)"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/plugin/.claude-plugin" "$work/plugin/skills"
cp "$here/plugin.json" "$work/plugin/.claude-plugin/plugin.json"
cp -R "$here/cases" "$work/plugin/cases"
cp -R "$repo/skills/gen-commit-message" "$work/plugin/skills/gen-commit-message"

out="${EVAL_OUT:-$here/results/$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$out"

# モデルは result.json に残らないので、明示して meta.json に書く。
# 既定は Claude Code の既定のモデル (2026-12-01 に実行の記録で確かめた)。EVAL_MODEL で変えられる
model="${EVAL_MODEL:-claude-opus-5-5}"
version="$(sed -n 's/^  version: "\(.*\)"$/\1/p' "$repo/skills/gen-commit-message/SKILL.md")"
jq -n --arg model "$model" --arg version "$version" \
  --arg commit "$(git -C "$repo" rev-parse --short HEAD)" --arg date "$(date +%Y-%m-%d)" \
  '{model: $model, skillVersion: $version, commit: $commit, date: $date}' > "$out/meta.json"

# --scaffold: 各ケースの scaffold.sh (評価用のリポジトリを作る) を流す
# --allow-tools Bash: スキルは git とスクリプトを Bash で呼ぶ。評価の sandbox の中で動く
# --trust-plugin: 一時ディレクトリは毎回別の場所なので、初回の確認が毎回出る
# --threshold 0: 合否はこのスクリプトでは決めない。点数は result.json と表で見る
# --max-cost-usd 15: 11 ケースを 3 回ずつ流すと 11 ドルほど (2026-12-01、既定のモデル)。引数で渡せば上書きする
cost=(--max-cost-usd 15)
for a in "$@"; do
  case "$a" in --max-cost-usd|--max-cost-usd=*) cost=() ;; esac
done
status=0
claude plugin eval "$work/plugin" \
  --scaffold --allow-tools Bash --no-publish --trust-plugin --threshold 0 \
  --json "$out/result.json" --output-dir "$out" --report "$out/report.html" \
  --model "$model" ${cost[@]+"${cost[@]}"} "$@" || status=$?

# 実行が始まらなかった run (sandbox が無い・scaffold が落ちた など) も、点数は 0 にならない。
# 何もしなければ通る判定 (コミットしない) があるので、error のある run は必ず知らせる
if [ -f "$out/result.json" ]; then
  errors="$(jq -r '.cases[] | .name as $n | .arms | to_entries[] | .key as $a | .value[] | select(.error != null) | "\($n) (\($a)): \(.error | .[0:200])"' "$out/result.json")"
  if [ -n "$errors" ]; then
    echo "実行できなかった run があります:" >&2
    printf '%s\n' "$errors" >&2
    [ "$status" -ne 0 ] || status=1
  fi
fi

echo "結果: $out"
exit "$status"
