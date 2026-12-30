#!/usr/bin/env bash
# スキルを、利用者との会話の終わりまで流す評価。確認の後の「OK」まで渡し、実際のコミットや展開の結果を見る。
#
#   evals/run-flow.sh <スキル> [--case <glob>] [--against <タグ>] [--runs <回数>] [-j <並べる数>] [--max-cost-usd <上限>]
#   例: evals/run-flow.sh setup-maintainings --case 'asks-*' --runs 3
#       evals/run-flow.sh gen-commit-message --against gen-commit-message-v1.6.2
#
# 流すのは作業ツリーのスキル。--against を付けると、そのタグの版も同じケースで流して並べる。
# ケースは evals/<スキル>/flow/cases/<名前>/ に置く。
#   fixture.sh      空の作業ディレクトリに、評価で使うリポジトリを作る。「# 見ること: …」の 1 行が表に出る
#   1.txt 2.txt …   利用者の発言。@W@ は作業場所の絶対パスになる
#   between-<n>.sh  n 番目の返答の後、次の発言の前に流す (利用者がファイルを編集した、など)
#   extra-ok        あれば、コミットが増えるまで「OK」を 2 回まで足す
# 判定は evals/<スキル>/flow/grade.py。repo の最終状態と実行の記録から機械的に決め、モデルには判定させない。
#
# claude plugin eval (run-evals.sh) と違い、.git に書けて、会話を続けられる。代わりに bubblewrap で囲む (flow/run-one.sh)。
# 結果は evals/<スキル>/results/flow-<日時>/ に出る (gitignore 済み)。
#
# 終了ステータス: 0 流し終えた (判定の合否は問わない)、1 流せなかった run がある、64 使い方の誤り
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd -P)"
repo="$(cd "$here/.." && pwd -P)"

usage() { sed -n '4,6p' "$0" | sed 's/^# *//' >&2; exit 64; }
[ $# -ge 1 ] || usage
skill=$1; shift
glob='*' against='' runs=1 jobs=4 max=10
while [ $# -gt 0 ]; do
  [ $# -ge 2 ] || usage
  case "$1" in
    --case) glob=$2 ;;
    --against) against=$2 ;;
    --runs) runs=$2 ;;
    -j) jobs=$2 ;;
    --max-cost-usd) max=$2 ;;
    *) usage ;;
  esac
  shift 2
done
flow="$here/$skill/flow"
[ -d "$flow/cases" ] || { echo "ケースが無い: $flow/cases" >&2; exit 64; }
for c in bwrap jq python3 claude; do
  command -v "$c" >/dev/null 2>&1 || { echo "評価に要るものがありません: $c (Linux だけで動く)" >&2; exit 1; }
done

# 同じ秒に 2 つ始めても、置き場所を分ける (片方の採点が、もう片方の流れている run を読んで落ちる)
base="$here/$skill/results/flow-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$here/$skill/results"
out=$base n=2
until mkdir "$out" 2>/dev/null; do
  out="$base-$n" n=$((n + 1))
done
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

plug() { # $1: 置き場所の名前。スキルは stdin の tar から取り出す
  mkdir -p "$work/plug/$1/.claude-plugin"
  printf '{"name":"t","description":"local skills","version":"0.0.1"}\n' > "$work/plug/$1/.claude-plugin/plugin.json"
  tar -x -C "$work/plug/$1"
}
tar -c -C "$repo" "skills/$skill" | plug with_skill
arms=(with_skill)
if [ -n "$against" ]; then
  git -C "$repo" archive "$against" "skills/$skill" | plug old_skill
  arms+=(old_skill)
fi

model="${EVAL_MODEL:-claude-opus-5-6}"
version() { sed -n 's/^  version: "\(.*\)"$/\1/p' "$work/plug/$1/skills/$skill/SKILL.md"; }
jq -n --arg skill "$skill" --arg model "$model" --arg new "$(version with_skill)" \
  --arg old "$([ -z "$against" ] || version old_skill)" --arg cc "$(claude --version)" --arg date "$(date +%Y-%m-%d)" \
  '{skill: $skill, model: $model, version: $new, against: $old, claudeCode: $cc, date: $date}' > "$out/meta.json"

export FLOW_REPO="$repo" FLOW_WORK="$work" FLOW_OUT="$out" FLOW_CASES="$flow/cases" FLOW_MODEL="$model" FLOW_MAX="$max"
for d in "$flow"/cases/$glob/; do
  [ -f "$d/fixture.sh" ] || continue
  for k in $(seq "$runs"); do
    for arm in "${arms[@]}"; do printf '%s\0%s\0%s\0' "$(basename "$d")" "$arm" "$k"; done
  done
done | xargs -0 -r -n 3 -P "$jobs" bash "$here/flow/run-one.sh" || true

status=0
python3 -I "$here/flow/report.py" "$flow/grade.py" "$out" "$work" || status=1
echo "結果: $out"
exit "$status"
