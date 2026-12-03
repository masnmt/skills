#!/usr/bin/env bash
# Claude Code の SessionStart フック。-g で入れたスキルに更新があるかを、週に 1 回だけ確かめる。
# 確かめるのは裏で流して起動を待たせず、更新があれば次の起動のときに知らせる。
# 置き方: https://masnmt.github.io/skills/guide/install の「アップデート」
set -u

dir="${XDG_CACHE_HOME:-$HOME/.cache}/skills-update-check"
mkdir -p "$dir" 2>/dev/null || exit 0

# 前に確かめた結果に更新があれば知らせる。知らせるのは 1 回だけ
if [ -f "$dir/result" ]; then
  names=$(awk '/ has an update$/ { sub(/ has an update$/, ""); sub(/^[^ ]* /, ""); printf "%s%s", sep, $0; sep = ", " }' "$dir/result")
  rm -f "$dir/result"
  if [ -n "$names" ]; then
    # JSON の文字列に入れるので、\ と " を逃がす
    names=$(printf '%s' "$names" | sed 's/[\\"]/\\&/g')
    printf '{"systemMessage": "スキルに更新があります: %s (npx skills update -g で上げます)"}\n' "$names"
  fi
fi

# 前に確かめてから 7 日たっていなければ、ここで終わる
[ -n "$(find "$dir/checked" -mtime -7 2>/dev/null)" ] && exit 0
command -v npx >/dev/null 2>&1 || exit 0
touch "$dir/checked"

# 出力を全部ファイルへ向ける。向けないと、Claude Code がこの裏の処理の終わりを待つ
(
  NO_COLOR=1 DISABLE_TELEMETRY=1 npx -y skills check -g >"$dir/result.$$" 2>&1
  mv "$dir/result.$$" "$dir/result"
) </dev/null >/dev/null 2>&1 &
