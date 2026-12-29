#!/usr/bin/env bash
# edit-maintainings layer pre-commit
#
# Checks that the existence of the notes layer has not leaked into files the public repo tracks.
# attach.sh places a copy of this file as the public side's .git/hooks/pre-commit, and also uses it with
# --worktree to check before overlaying.
# It is a copy so that it also works in worktrees that have no notes overlaid
# (pointing to this file in the working tree would check nothing there and let everything through).
# After changing this file, reinstall it with `attach.sh --init <root>`.
# Do not change the second line above: attach.sh uses it to tell whether a hook is its own.
#
# usage:
#   pre-commit.sh             Runs as the hook. Looks at what is being committed (the index)
#   pre-commit.sh --worktree  Checks without committing. Looks at the tracked files in the working tree
#
# It looks for the word maintainings (in any case) in the paths and contents of tracked files.
# Every file the notes layer owns has the word in its path or contents (the list of owned files in attach.sh),
# so files mixed in with git add -f are caught without holding a list. In contents, the one word covers mentions
# of MAINTAININGS/, the skill's name, and the guardrail file's name.
#
# The messages are in English and Japanese, because the person committing sees them directly.
#
# Exit status:
#   0   No leak
#   1   Leaked (prints what was found)
#   64  Wrong arguments
#
# **Do not add set -e.** grep exits with 1 when nothing matches.
set -u

say() { # $1: English, $2: Japanese
  printf '%s\n%s\n' "$1" "$2" >&2
}

case "${1:-}" in
  '')         cached=--cached ;;
  --worktree) cached= ;;
  *)
    echo "usage: $0 [--worktree]" >&2
    exit 64
    ;;
esac

top=$(git rev-parse --show-toplevel) || exit 64
cd "$top" || exit 64

# When run as the hook, say so if this copy differs from the version in the working tree (pulled from the notes
# layer). Pulling does not replace the copy. It does not stop the commit (an old copy is still a net)
src="$top/.claude/skills/edit-maintainings/layer/pre-commit.sh"
if [ -n "$cached" ] && [ -f "$src" ] && ! cmp -s "$0" "$src"; then
  say "Note: this pre-commit hook differs from the version in the working tree. Reinstall it with .claude/skills/edit-maintainings/layer/attach.sh --init ." \
      "注意: pre-commit フックの写しが作業ツリーの版と違う。.claude/skills/edit-maintainings/layer/attach.sh --init . で入れ直すこと"
fi

found=0

paths=$(git ls-files | grep -i maintainings)
if [ -n "$paths" ]; then
  say "The public side tracks files the notes layer owns (remove them with git rm --cached <path>):" \
      "覚書レイヤーの持ち物を公開側が追跡している (git rm --cached <パス> で外す):"
  printf '%s\n' "$paths" | sed 's/^/  /' >&2
  found=1
fi

hits=$(git grep ${cached:+"$cached"} -I -i -l -F maintainings)
if [ -n "$hits" ]; then
  say "Files tracked on the public side mention the notes (publishing them reveals that the notes exist):" \
      "公開側の追跡ファイルに覚書への言及がある (公開すると覚書の存在が漏れる):"
  printf '%s\n' "$hits" | sed 's/^/  /' >&2
  found=1
fi

if [ "$found" = 1 ]; then
  say "Handle the notes layer's files with git mt. Move mentions to .claude/rules/maintainings.md." \
      "覚書レイヤーの持ち物は git mt で扱う。言及は .claude/rules/maintainings.md へ移す。"
  exit 1
fi
exit 0
