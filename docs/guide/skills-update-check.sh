#!/usr/bin/env bash
# Claude Code の SessionStart フック。-g で入れたスキルに更新があるかを、週に 1 回だけ確かめる。
# 確かめるのは裏で流して起動を待たせず、更新があれば次の起動のときに知らせる。
# 置き方: https://masnmt.github.io/skills/guide/install の「アップデート」
set -u

dir="${XDG_CACHE_HOME:-$HOME/.cache}/skills-update-check"
mkdir -p "$dir" 2>/dev/null || exit 0

# 前に確かめた結果に更新があれば知らせる。知らせるのは 1 回だけ
if [ -f "$dir/result" ]; then
  # 更新のあるスキルの名前を 1 行に 1 つ
  names=$(awk '/ has an update$/ { sub(/ has an update$/, ""); sub(/^[^ ]* /, ""); print }' "$dir/result")
  rm -f "$dir/result"
  if [ -n "$names" ]; then
    list='' setups=''
    while IFS= read -r n; do
      list="${list}
- ${n}"
      # setup- で始まるスキルは、設定したリポジトリに置いたものを、そこで呼び出したときに更新する
      case $n in
        setup-*) setups="${setups}
${n} を設定したリポジトリで /${n} を呼び出すと、そこに置いたものも更新されます。" ;;
      esac
    done <<EOF
$names
EOF
    text="以下のスキルに更新があります:${list}

npx skills update -g で更新されます。"
    [ -z "$setups" ] || text="${text}
${setups}"
    # JSON の文字列に入れるので、\ と " を逃がし、改行を \n にする
    text=$(printf '%s\n' "$text" | sed 's/[\\"]/\\&/g' | awk '{ printf "%s%s", sep, $0; sep = "\\n" }')
    printf '{"systemMessage": "%s"}\n' "$text"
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
