#!/usr/bin/env bash
# edit-maintainings layer owned-only
#
# The notes layer's pre-commit hook. Keeps paths the notes layer does not own from being committed to it.
#
# Negated patterns in the public side's .gitignore (!.env.example, !.gitignore in storage/*/.gitignore, etc.) take
# precedence over `*` in the notes layer's info/exclude (a .gitignore in the working tree is stronger than
# info/exclude). So files tracked on the public side can look untracked from the notes layer, and adding in bulk with
# git mt add . puts them into it. Git has no setting to ignore the .gitignore files in the working tree, and excludes
# cannot prevent it, so stop it at commit time.
#
# attach.sh writes the list of owned files to info/owned in the notes layer's git dir (same form as the public side's
# info/exclude), and places a copy of this file as the notes layer's hooks/pre-commit.
# Do not change the second line above: attach.sh uses it to tell whether a hook is its own.
#
# The messages are in English and Japanese, because the person committing sees them directly.
#
# Exit status:
#   0   Only owned files
#   1   There is a path it does not own (prints it), or there is no list of owned files
#
# **Do not add set -e.** It would stop when grep or comm finds nothing.
set -u

say() { # $1: English, $2: Japanese
  printf '%s\n%s\n' "$1" "$2" >&2
}

gd=$(git rev-parse --absolute-git-dir) || exit 1
top=$(git rev-parse --show-toplevel) || exit 1
cd "$top" || exit 1

# Say so if this copy differs from the version in the working tree (pulled from the notes layer).
# Pulling does not replace the copy. It does not stop the commit (an old copy is still a net)
src="$top/.claude/skills/edit-maintainings/layer/layer-pre-commit.sh"
if [ -f "$src" ] && ! cmp -s "$0" "$src"; then
  say "Note: the notes layer's pre-commit hook differs from the version in the working tree. Reinstall it with .claude/skills/edit-maintainings/layer/attach.sh --init ." \
      "注意: 覚書レイヤーの pre-commit フックの写しが作業ツリーの版と違う。.claude/skills/edit-maintainings/layer/attach.sh --init . で入れ直すこと"
fi

owned="$gd/info/owned"
if [ ! -f "$owned" ]; then
  say "The list of files the notes layer owns is missing: $owned (create it again with .claude/skills/edit-maintainings/layer/attach.sh --init .)" \
      "覚書レイヤーの持ち物の一覧が無い: $owned (.claude/skills/edit-maintainings/layer/attach.sh --init . で作り直す)"
  exit 1
fi

# What is in the index but not in the list of owned files. The list is a real file, so -X can read it
stray=$(LC_ALL=C comm -23 <(git ls-files -c | LC_ALL=C sort) \
                          <(git ls-files -c -i -X "$owned" | LC_ALL=C sort))
if [ -n "$stray" ]; then
  say "Files the notes layer does not own are in it (remove them with git mt rm --cached <path>):" \
      "覚書レイヤーに、持ち物でないファイルが入っている (git mt rm --cached <パス> で外す):"
  printf '%s\n' "$stray" | sed 's/^/  /' >&2
  say "Negated patterns in the public side's .gitignore can make its files visible from the notes layer. Do not use git mt add .; add the owned files by path." \
      "公開側の .gitignore の否定パターンで、公開側のファイルが覚書レイヤーから見えていることがある。git mt add . でまとめず、持ち物のパスを指定して足すこと。"
  exit 1
fi
exit 0
