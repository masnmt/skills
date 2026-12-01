#!/usr/bin/env bash
# run-evals.sh の結果 (result.json と meta.json) から、ドキュメントに載せる表を markdown で出す。
#
#   evals/gen-commit-message/table.sh evals/gen-commit-message/results/<日時>
#
# 各ケースの点数は、内容の判定のうち通ったものの割合を、run で平均したもの。
# 「確認の前にコミットしない」は内容の点数から外し、全ケースを合わせた 1 行に分ける。
# スキル無しの側は頼まれたとおりすぐコミットしようとするので、混ぜるとどのケースも差が大きく見える。
# 「スキルが呼ばれた」は、スキル無しの側では意味が無いので数えない (claude plugin eval も点数に入れない)。
# 実行できなかった run (error のあるもの) は 0 点として数える。何もしなければ通る判定があるため
set -euo pipefail

dir="${1:?結果のディレクトリを渡す}"
result="$dir/result.json"
meta="$dir/meta.json"
here="$(cd "$(dirname "$0")" && pwd -P)"

# 「見ること」は各ケースの case.yaml の description (1 行で書く決まり)。result.json には残らない
desc="{}"
for f in "$here"/cases/*/case.yaml; do
  name="$(basename "$(dirname "$f")")"
  d="$(sed -n 's/^description: //p' "$f")"
  desc="$(jq -c --arg k "$name" --arg v "$d" '. + {($k): $v}' <<<"$desc")"
done

gate='確認の前にコミットしない'

jq -r --slurpfile meta "$meta" --argjson desc "$desc" --arg gate "$gate" '
  def pct: (. * 100 | round | tostring) + "%";
  def content: [.graders[] | select(.scored and .name != $gate)];
  def score(runs): if (runs | length) == 0 then 0
    else (runs | map(if .error != null then 0
      else (content | (map(select(.passed)) | length) / length) end) | add) / (runs | length) end;
  def perfect(runs): "\(runs | map(select(.error == null and (content | all(.passed)))) | length)/\(runs | length)";
  def gates(arm): [.cases[] | .arms[arm][] | if .error != null then false
    else (.graders[] | select(.name == $gate) | .passed) end];
  def count(xs): "\(xs | map(select(.)) | length)/\(xs | length)";
  ($meta[0]) as $m
  | [.cases[] | {name, description: ($desc[.name] // ""),
      with: score(.arms.with), without: score(.arms.without),
      withP: perfect(.arms.with), withoutP: perfect(.arms.without)}] as $rows
  | "- 日付: \($m.date)",
    "- モデル: `\($m.model)`",
    "- Claude Code: \(.claudeVersion)",
    "- gen-commit-message: \($m.skillVersion) (`\($m.commit)`)",
    "- 各ケースの回数: \(.cases[0].arms.with | length)",
    "- 費用: $\(.costUsd * 100 | round / 100)",
    "",
    "| ケース | 見ること | スキル有り | スキル無し |",
    "|---|---|---|---|",
    ($rows[] | "| `\(.name)` | \(.description) | \(.with | pct) (\(.withP)) | \(.without | pct) (\(.withoutP)) |"),
    "| 平均 | | \($rows | map(.with) | add / length | pct) | \($rows | map(.without) | add / length | pct) |",
    "",
    "| 全ケースを通して | スキル有り | スキル無し |",
    "|---|---|---|",
    "| \($gate) | \(count(gates("with"))) | \(count(gates("without"))) |"
' "$result"
