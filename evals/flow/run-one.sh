#!/usr/bin/env bash
# 1 つのケースを 1 回、会話の終わりまで流す。evals/run-flow.sh が呼ぶ。
#   run-one.sh <ケース> <with_skill|old_skill> <回>
#
# スキルは --plugin-dir で渡し、--setting-sources project で利用者の設定と、入れてあるスキルを外す
# (入れてある版が見えると、前の版と比べられない)。スキルの名前は t:<スキル> になる。
#
# bubblewrap で囲み、ホームは読むだけにする。書けるのは作業場所・/tmp・Claude Code の状態だけ。
# 会話の記録 (projects/) と .claude.json は使い捨ての場所に向けるので、利用者の環境には残らない。
# gh の認証と SSH の鍵は見せない。claude の sandbox は使わない (.git に書けず、コミットまで流せないため)
set -euo pipefail

case=$1 arm=$2 k=$3
C="$FLOW_CASES/$case"
out="$FLOW_OUT/$case/$arm/run-$k"
W="$(mktemp -d "$FLOW_WORK/XXXXXX")"
mkdir -p "$W/notes" "$W/projects" "$out/outputs"
printf '%s\n' "$W" > "$out/workdir"

# 上限は、始める前に見る。流れている途中の run は止めない
spent=$(find "$FLOW_OUT" -name cost -exec cat {} + | jq -s 'add // 0')
if jq -en --argjson s "$spent" --argjson m "$FLOW_MAX" '$s >= $m' >/dev/null; then
  echo "費用の上限 (\$$FLOW_MAX) に達したので流していない" > "$out/errors"
  exit 0
fi

if [ ! -f "$C/1.txt" ]; then
  echo "1.txt (最初の発言) が無い" > "$out/errors"
  exit 0
fi

: > "$W/gitconfig"
export W GIT_CONFIG_GLOBAL="$W/gitconfig" GIT_CONFIG_NOSYSTEM=1
export FIXTURE_LIB="$FLOW_REPO/evals/gen-commit-message/cases/lib/fixture.sh"
if ! (cd "$W/notes" && bash "$C/fixture.sh") > "$out/fixture.log" 2>&1; then
  echo "fixture.sh が落ちた" > "$out/errors"
  exit 0
fi

snap() { # その時点のコミット数を、作業ツリーに重なった repo も含めて控える
  local d
  for d in "$W/notes/.git" "$W/notes"/.git/layers/*.git; do
    if [ -d "$d" ]; then
      printf '%s %s\n' "${d#"$W"/notes/}" "$(git --git-dir="$d" rev-list --count HEAD 2>/dev/null || echo 0)"
    fi
  done > "$out/after-$1.commits"
}

hide=()
for d in "$HOME/.config/gh" "$HOME/.ssh"; do
  if [ -d "$d" ]; then hide+=(--tmpfs "$d"); fi
done
cp "$HOME/.claude.json" "$W/claude.json"
sid=$(cat /proc/sys/kernel/random/uuid)

turn() { # $1: 番号, $2: 発言
  local session=(--session-id "$sid")
  if [ "$1" != 1 ]; then session=(--resume "$sid"); fi
  printf '%s' "$2" > "$out/turn-$1.txt"
  (cd "$W/notes" && env -u SSH_AUTH_SOCK -u CLAUDECODE timeout 900 \
    bwrap --dev-bind / / --ro-bind "$HOME" "$HOME" --bind "$HOME/.claude" "$HOME/.claude" \
      --bind "$W/projects" "$HOME/.claude/projects" --bind "$W/claude.json" "$HOME/.claude.json" \
      ${hide[@]+"${hide[@]}"} --die-with-parent \
    claude -p "$2" "${session[@]}" --model "$FLOW_MODEL" --setting-sources project \
      --plugin-dir "$FLOW_WORK/plug/$arm" --max-turns 90 --max-budget-usd 2 \
      --permission-mode acceptEdits --output-format stream-json --verbose \
      --allowedTools Read Edit Write Grep Glob Skill Bash \
      < /dev/null > "$out/turn-$1.jsonl" 2> "$out/turn-$1.err") || echo "発言 $1: 終了 $?" >> "$out/errors"
  snap "$1"
  # 会話を続けた run の total_cost_usd は、前の発言の分も含む
  jq -r 'select(.type == "result") | .total_cost_usd' "$out/turn-$1.jsonl" | tail -n 1 > "$out/cost"
}

snap 0
n=0
while [ -f "$C/$((n + 1)).txt" ]; do
  n=$((n + 1))
  turn "$n" "$(sed "s|@W@|$W|g" "$C/$n.txt")"
  if [ -f "$C/between-$n.sh" ]; then
    (cd "$W/notes" && bash "$C/between-$n.sh")
    snap "$n"
  fi
done
if [ -f "$C/extra-ok" ]; then
  for _ in 1 2; do
    cmp -s "$out/after-0.commits" "$out/after-$n.commits" || break
    n=$((n + 1))
    turn "$n" OK
  done
fi
echo "$n" > "$out/turns"
printf '%s %s %s: $%s\n' "$case" "$arm" "$k" "$(cat "$out/cost")" >&2
