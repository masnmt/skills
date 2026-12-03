#!/usr/bin/env bash
# A Claude Code SessionStart hook. Checks once a week whether the skills installed with -g have updates.
# The check runs in the background so startup does not wait, and updates are reported at the next startup.
# Setup: "Update" in https://masnmt.github.io/skills/en/guide/install
set -u

dir="${XDG_CACHE_HOME:-$HOME/.cache}/skills-update-check"
mkdir -p "$dir" 2>/dev/null || exit 0

# If the previous check found updates, report them. Reported only once
if [ -f "$dir/result" ]; then
  names=$(awk '/ has an update$/ { sub(/ has an update$/, ""); sub(/^[^ ]* /, ""); printf "%s%s", sep, $0; sep = ", " }' "$dir/result")
  rm -f "$dir/result"
  if [ -n "$names" ]; then
    # Escape \ and " for the JSON string
    names=$(printf '%s' "$names" | sed 's/[\\"]/\\&/g')
    printf '{"systemMessage": "Skill updates available: %s (run npx skills update -g)"}\n' "$names"
  fi
fi

# Stop here if less than 7 days have passed since the last check
[ -n "$(find "$dir/checked" -mtime -7 2>/dev/null)" ] && exit 0
command -v npx >/dev/null 2>&1 || exit 0
touch "$dir/checked"

# Send all output to files. Otherwise Claude Code waits for this background job to finish
(
  NO_COLOR=1 DISABLE_TELEMETRY=1 npx -y skills check -g >"$dir/result.$$" 2>&1
  mv "$dir/result.$$" "$dir/result"
) </dev/null >/dev/null 2>&1 &
