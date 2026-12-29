#!/usr/bin/env bash
#
# Overlay the notes layer (a separate git repository that holds only the notes) on the public repo's
# working tree. This builds the base of edit-maintainings' layered layout.
#
# usage:
#   attach.sh --init <root of the public repo's working tree>
#       Creates an empty notes layer if there is none (the first person; the deployment script calls
#       this for --layer). Stops without creating one if another working tree (worktree) of the repo
#       already has a notes layer (an empty one there would be separate from the team's notes)
#   attach.sh <root of the public repo's working tree>
#       Run the copy of this script inside a clone of the notes repo (team member, worktree).
#       Creates the notes layer from that clone's origin and checks it out into the working tree.
#       The clone is only the source, so it can be deleted afterwards
#   attach.sh --layer-dir <root of the public repo's working tree>
#       Only prints where this working tree's notes layer has its git dir
#   attach.sh --repo-layered <root of the public repo's working tree>
#       Only exits with 0 if any working tree of the repo has a notes layer, otherwise 1
#   (The deployment script uses these two to tell the layout. Only this script knows the location.)
#   With --init or no option, an existing notes layer is not recreated; only the working tree's
#   location, the excludes, the alias, and the hooks are set again (run it with --init after updating
#   this script or the hooks, and after git worktree move).
#
# How it is overlaid:
#   - The notes layer's git dir is <common git dir>/layers/maintainings.git (in a worktree,
#     <common git dir>/layers/worktrees/<worktree name>.git). core.worktree points to the public repo's
#     working tree. A worktree's layer is not kept under .git/worktrees/, because git worktree remove
#     deletes that (the public side sees the notes as ignored, so they would go silently, without --force)
#   - Each side's info/exclude decides who owns what. The public side excludes the notes layer's files,
#     and the notes layer excludes everything but its own (only newly written notes show as untracked)
#   - Sets alias.mt in the public side's .git/config (git mt <command> operates on the notes layer)
#   - Installs a copy of the neighboring pre-commit.sh as the public side's pre-commit hook, and a copy of
#     layer-pre-commit.sh as the notes layer's (as pre-commit-layer, to be called from the hook, if git runs another one)
#   It never writes to anything tracked on the public side.
#
# Exit status:
#   0   Overlaid / set again / printed the location / --repo-layered found a notes layer
#       (notes may still be printed)
#   1   Stopped because the public side holds or mentions the notes layer's files, etc. (a half-made notes
#       layer is deleted before exiting) / --repo-layered found no notes layer
#   64  Wrong arguments
set -eu

usage() {
  echo "usage: $0 [--init | --layer-dir | --repo-layered] <root of the public repo's working tree>" >&2
}

warn() {
  echo "Note: $*" >&2
}

mode=member
case "${1:-}" in
  --init)         mode=init; shift ;;
  --layer-dir)    mode=layer_dir; shift ;;
  --repo-layered) mode=repo_layered; shift ;;
esac
if [ $# -ne 1 ]; then
  usage
  exit 64
fi

here=$(cd "$(dirname "$0")" && pwd -P)
target=$1
if [ ! -d "$target" ]; then
  echo "Not a directory: $target" >&2
  exit 64
fi
target=$(cd "$target" && pwd -P)
# Get the root, the git dir, and the common git dir at once. In a linked worktree the git dir
# (.git/worktrees/<name>) and the common git dir (.git) differ.
# Do not use --path-format=absolute (git 2.31 or later): the deployment script calls --layer-dir in the
# standard layout too, so an old git would stop even that.
# --git-common-dir may be relative, so resolve it from the working tree to a physical path
paths=$(git -C "$target" rev-parse --show-toplevel --absolute-git-dir --git-common-dir 2>/dev/null) || paths=""
if [ -z "$paths" ]; then
  echo "Not a git working tree: $target" >&2
  exit 64
fi
toplevel=$(cd "$(printf '%s\n' "$paths" | sed -n 1p)" && pwd -P)
gitdir=$(cd "$(printf '%s\n' "$paths" | sed -n 2p)" && pwd -P)
common=$(cd "$target" && cd "$(printf '%s\n' "$paths" | sed -n 3p)" && pwd -P)
if [ "$toplevel" != "$target" ]; then
  echo "Not the root of the working tree: $target (the root is $toplevel)" >&2
  exit 64
fi

# Where the notes layer's git dir is. alias.mt finds it by the same rule (alias_val below)
main_rel=layers/maintainings.git
wt_rel=layers/worktrees
if [ "$gitdir" = "$common" ]; then
  layer="$common/$main_rel"
else
  layer="$common/$wt_rel/${gitdir##*/}.git"
fi

repo_layered() { # whether any working tree of the repo has a notes layer
  local d
  [ -d "$common/$main_rel" ] && return 0
  for d in "$common/$wt_rel"/*.git; do
    [ -d "$d" ] && return 0
  done
  return 1
}

case "$mode" in
  layer_dir)
    printf '%s\n' "$layer"
    exit 0
    ;;
  repo_layered)
    if repo_layered; then exit 0; else exit 1; fi
    ;;
esac

lgit() {
  git -C "$target" --git-dir="$layer" "$@"
}

# ---- Owned files -------------------------------------------------------------

# What the notes layer owns, in the form written to the public side's info/exclude. The notes layer's own
# exclude and the list its hook reads (info/owned) are made from this. To change what it owns, change only this.
# pre-commit.sh holds no list: every owned file has the word maintainings in its path or contents, so the
# word alone is enough (.rgignore and the design records' README.md have it in their contents). Keep it that way
owned='MAINTAININGS/
/.rgignore
/.claude/rules/maintainings.md
/.claude/skills/edit-maintainings/
/.claude/skills/MAINTAINING/edit-maintainings.md'
# The public side may have its own README for the place of design records, for its own skills.
# The notes layer owns it only if the public side does not track it (never hold the same path on both)
readme=.claude/skills/MAINTAINING/README.md
if ! git -C "$target" ls-files --error-unmatch "$readme" >/dev/null 2>&1; then
  owned="$owned
/$readme"
fi

# Stop if the public side tracks any owned file. Both sides would hold the same path, and it stays in the
# public history, so moving it would not hide it (moving from the standard layout to this one is not supported).
# One owned file does not have the word maintainings in its path (.rgignore), so besides pre-commit.sh's check
# for the word, let git match the list of owned files itself.
# Pass the patterns one by one with -x. -X <(...) does not work: git reads an exclude file by its size, so it
# treats a pipe (size 0) as empty and silently matches nothing (measured)
x_args=()
while IFS= read -r p; do
  x_args+=(-x "$p")
done <<EOF
$owned
EOF
tracked=$(git -C "$target" ls-files -c -i "${x_args[@]}")
if [ -n "$tracked" ]; then
  echo "The public repo tracks files the notes layer owns; stopping without overlaying:" >&2
  printf '%s\n' "$tracked" | head -n 20 | sed 's/^/  /' >&2
  exit 1
fi
# If tracked files on the public side mention the notes, pre-commit would stop every commit after overlaying
if ! (cd "$target" && "$here/pre-commit.sh" --worktree); then
  echo "Tracked files in the public repo hold or mention the notes layer's files; stopping without overlaying" >&2
  exit 1
fi

# ---- Create the notes layer ----------------------------------------------------

if [ -d "$layer" ]; then
  fresh=0
  echo "The notes layer already exists: $layer (only setting the working tree's location, excludes, alias, and hooks again)"
else
  fresh=1
  if [ "$mode" = init ] && repo_layered; then
    echo "Another working tree of this repo already has a notes layer. Not creating an empty one here," >&2
    echo "because it would be separate from the team's notes. To overlay the notes on this working tree," >&2
    echo "run the attach.sh inside a clone of the notes repo (without --init)" >&2
    exit 1
  fi
  if [ "$mode" = member ]; then
    src=$(git -C "$here" rev-parse --show-toplevel 2>/dev/null) || src=""
    # A clone of the notes repo tracks this script itself. If it was run from the copy in the public side's
    # working tree (which the public side does not track), there is no source, so stop
    if [ -z "$src" ] ||
       ! git -C "$src" ls-files --error-unmatch .claude/skills/edit-maintainings/layer/attach.sh >/dev/null 2>&1; then
      echo "Run the copy of this script inside a clone of the notes repo (use --init to create a new notes layer)" >&2
      exit 64
    fi
    url=$(git -C "$src" remote get-url origin 2>/dev/null) || url=""
    if [ -z "$url" ]; then
      echo "The clone of the notes repo has no origin: $src" >&2
      exit 1
    fi
    case "$url" in
      /*|*:*) ;;
      # Cloned from a local path, it can be relative to the source. Resolve it
      *) url=$(cd "$src" && cd "$url" && pwd -P) ;;
    esac
    branch=$(git -C "$src" symbolic-ref -q --short HEAD) || branch=""
    if [ -z "$branch" ]; then
      echo "The clone of the notes repo is at a detached HEAD: $src" >&2
      echo "Check out the branch to take in, then run this again" >&2
      exit 1
    fi
  fi

  mkdir -p "$(dirname "$layer")"
  # If it stops midway, delete what was half made. The trap is removed at the end.
  # If it got as far as the checkout, delete the checked-out notes too (the collision check has confirmed they
  # were not there before). Left behind, they would stop the next run with "the same paths already exist".
  # Delete layers/ too if it became empty (it does not affect --repo-layered, but it is confusing)
  rollback() {
    lgit ls-files -z 2>/dev/null | (cd "$target" && xargs -0 rm -f --) || true
    rm -rf "$layer" || true
    rmdir "$common/$wt_rel" "$common/layers" 2>/dev/null || true
    echo "Deleted the half-made notes layer: $layer" >&2
  }
  trap rollback EXIT
  git --git-dir="$layer" init -q
  lgit config core.bare false
  # Without init.defaultBranch, git names the first branch master, while a new repo on a hosting service usually has
  # main as its default. If only the other branch is pushed, a member's clone checks out nothing.
  # Do not use git init -b (git 2.28 or later)
  if [ "$mode" = init ] && ! git -C "$target" config --get init.defaultBranch >/dev/null; then
    lgit symbolic-ref HEAD refs/heads/main
  fi
fi

# Set the working tree's location every time, even for an existing notes layer (running with --init after
# git worktree move fixes it; so it does when a new worktree of the same name took over an old notes layer)
if [ "$gitdir" = "$target/.git" ]; then
  # The working tree seen from <root>/.git/layers/maintainings.git. Being relative, the whole clone can be moved
  lgit config core.worktree ../../..
else
  # When the git dir is not <root>/.git (linked worktree, submodule, --separate-git-dir), its position relative
  # to the working tree is not fixed. Git itself keeps an absolute path in that case, so do the same
  lgit config core.worktree "$target"
fi

# ---- Who owns what -------------------------------------------------------------

# Let the notes layer see only its own files. With `!*/` it still walks every directory, so a new
# MAINTAININGS/ shows as untracked at any depth.
# Negated patterns in the public side's .gitignore are stronger than this, though, so files of the public side can
# show up ("Verify" below prints a note, and the notes layer's hook stops the commit)
mkdir -p "$layer/info"
{
  echo '# Exclude everything but the notes layer files (written by attach.sh from the list of owned files)'
  echo '*'
  echo '!*/'
  printf '%s\n' "$owned" | while IFS= read -r p; do
    case "$p" in
      /*/) printf '!%s**\n' "$p" ;;    # directory from the root: everything in it
      */)  printf '!**/%s**\n' "$p" ;; # directory by name only: at any depth
      *)   printf '!%s\n' "$p" ;;
    esac
  done
} > "$layer/info/exclude"
# The list of owned files the notes layer's hook reads (same form as the public side's info/exclude)
printf '%s\n' "$owned" > "$layer/info/owned"

if [ "$fresh" = 1 ] && [ "$mode" = member ]; then
  lgit remote add origin "$url"
  lgit fetch -q origin
  if ! lgit rev-parse -q --verify "origin/$branch" >/dev/null; then
    echo "The notes repo has no branch $branch: $url" >&2
    exit 1
  fi
  # If the public side's working tree has the same paths, it cannot be decided who owns them, so stop.
  # checkout silently overwrites paths the notes layer ignores, so this is the only net.
  # Read with -z, because non-ASCII paths are otherwise printed quoted and slip through the match
  collide=$(lgit ls-tree -r -z --name-only "origin/$branch" |
    while IFS= read -r -d '' f; do
      if [ -e "$target/$f" ] || [ -L "$target/$f" ]; then
        printf '%s\n' "$f"
      fi
    done)
  if [ -n "$collide" ]; then
    echo "The same paths as in the notes layer already exist in the public side's working tree (stopping without changing anything):" >&2
    printf '%s\n' "$collide" | head -n 20 | sed 's/^/  /' >&2
    exit 1
  fi
  lgit checkout -q -b "$branch" "origin/$branch"
fi

ensure_line() { # $1: file, $2: line. Adds it if missing
  touch "$1"
  # Without a newline at the end, the added line would join the last one
  if [ -s "$1" ] && [ -n "$(tail -c 1 "$1")" ]; then
    echo >> "$1"
  fi
  grep -qxF -- "$2" "$1" || printf '%s\n' "$2" >> "$1"
}

pub_ex="$common/info/exclude"
mkdir -p "$common/info"
# Before 1.11.0 the text after the prefix was in Japanese. Look only at the prefix, so that the comment is not doubled
if ! grep -q '^# edit-maintainings: ' "$pub_ex" 2>/dev/null; then
  ensure_line "$pub_ex" '# edit-maintainings: files of the notes layer (written by attach.sh)'
fi
printf '%s\n' "$owned" | while IFS= read -r p; do
  ensure_line "$pub_ex" "$p"
done

# Notes excluded by info/exclude are not searched by rg either. Agents read the sections rg finds, so bring them
# back for rg only (.rgignore rather than .ignore, because the public side may have its own .ignore).
# The notes layer owns it, so write it only when creating a new one (members receive it from the notes layer)
if [ "$mode" = init ]; then
  ensure_line "$target/.rgignore" '!MAINTAININGS/'
  ensure_line "$target/.rgignore" '!/.claude/rules/maintainings.md'
fi

# ---- alias -------------------------------------------------------------------

# Look up the git dir at run time and find the notes layer by the same rule as `layer` above (in a worktree, that
# worktree's notes layer). A `!` alias runs at the root, so go back to the subdirectory it was called from
# (GIT_PREFIX) first; otherwise `git mt add <relative path>` would be resolved from the root.
# The alias runs in sh, so stay within POSIX
# shellcheck disable=SC2016 # $(...) and $@ must expand when the alias runs, not here
alias_val='!f() { g=$(cd "$(git rev-parse --absolute-git-dir)" && pwd -P) && c=$(cd "$(git rev-parse --git-common-dir)" && pwd -P) && if [ "$g" = "$c" ]; then d="$c/'"$main_rel"'"; else d="$c/'"$wt_rel"'/${g##*/}.git"; fi && cd "${GIT_PREFIX:-.}" && git --git-dir="$d" "$@"; }; f'
cur=$(git -C "$target" config --get alias.mt || true)
case "$cur" in
  "$alias_val") ;;
  # Empty, or something this script set before (it points to the notes layer's location): set it again
  ''|*"$main_rel"*) git -C "$target" config alias.mt "$alias_val" ;;
  *) warn "alias.mt is already set to something else, so it was left alone ($cur). Operate on the notes layer with git --git-dir=$layer" ;;
esac

# ---- Hooks ---------------------------------------------------------------------

# If git runs another pre-commit hook (one was already there, or core.hooksPath points elsewhere), leave it alone, place the
# copy next to the default one as pre-commit-layer, and print the line that calls it.
# - The name and the line do not have the word maintainings: that hook may be a file the public side tracks
# - The line passes where there is no copy (people without the notes, other repos under a global core.hooksPath)
# - In git mt, --git-common-dir is the notes layer's git dir, so a hook shared by both sides needs the line only once
# shellcheck disable=SC2016 # $(...) and $h must expand when that hook runs, not here
call_line='h=$(git rev-parse --git-common-dir)/hooks/pre-commit-layer; [ ! -x "$h" ] || "$h" || exit 1'

install_hook() { # $1: what to copy, $2: that repo's git dir, $3: marker (the second line of what is copied), $4: core.hooksPath, $5: the hook git runs
  local into="$5"
  case "$into" in /*) ;; *) into="$target/$into" ;; esac
  # Ours, or nothing there yet: place it where git runs it
  if [ -e "$into" ] || [ -n "$4" ]; then
    if ! sed -n 2p "$into" 2>/dev/null | grep -qxF "$3"; then
      if ! grep -qF pre-commit-layer "$into" 2>/dev/null; then
        warn "git runs another pre-commit hook here ($into), so it was left alone, and $(basename "$1") does not run yet."
        warn "Its copy is $2/hooks/pre-commit-layer. Add this line right after the first line of that hook:"
        printf '  %s\n' "$call_line" >&2
        [ -e "$into" ] || warn "(that file does not exist yet; create it with #!/bin/sh as the first line, and make it executable)"
      fi
      into="$2/hooks/pre-commit-layer"
    fi
  fi
  mkdir -p "$(dirname "$into")"
  cp "$1" "$into"
  chmod +x "$into"
}
install_hook "$here/pre-commit.sh" "$common" '# edit-maintainings layer pre-commit' \
  "$(git -C "$target" config --get core.hooksPath || true)" "$(git -C "$target" rev-parse --git-path hooks/pre-commit)"
install_hook "$here/layer-pre-commit.sh" "$layer" '# edit-maintainings layer owned-only' \
  "$(lgit config --get core.hooksPath || true)" "$(lgit rev-parse --git-path hooks/pre-commit)"

# ---- Verify --------------------------------------------------------------------

# The public side's .gitignore applies to the notes layer too. If it excludes owned files, git mt add silently skips them
ignored=$(lgit check-ignore --no-index MAINTAININGS/README.md .rgignore \
            .claude/rules/maintainings.md .claude/skills/edit-maintainings/SKILL.md || true)
if [ -n "$ignored" ]; then
  warn "the public side's .gitignore excludes files the notes layer owns. Adding them needs git mt add -f:"
  printf '%s\n' "$ignored" | sed 's/^/  /' >&2
fi
# Negated patterns in the public side's .gitignore make its tracked files look untracked from the notes layer
visible=$(LC_ALL=C comm -12 <(git -C "$target" ls-files -c | LC_ALL=C sort) \
                            <(lgit ls-files -o --exclude-standard | LC_ALL=C sort))
if [ -n "$visible" ]; then
  warn "negated patterns in the public side's .gitignore make its files look untracked from the notes layer"
  warn "(they show up in git mt status). Do not add in bulk with git mt add . (the notes layer's hook stops it):"
  printf '%s\n' "$visible" | head -n 20 | sed 's/^/  /' >&2
  # The notes layer's info/exclude cannot hide them (a .gitignore in the working tree is stronger).
  # Tracked files are not ignored, so they stay tracked after deleting the negated line on the public side (measured)
  warn "the notes layer cannot hide them. If the negated pattern is there only to bring back these tracked files,"
  warn "deleting that line on the public side makes them disappear (they stay tracked). It becomes a commit on the"
  warn "public side, and the documentation of an imported asset may ask for the line, so ask the user whether to delete it"
fi
# The notes layer does not read the public side's .git/config. With the author set only there, git mt commit stops
# (Author identity unknown), or silently goes in under another author from the global config.
# Only print it: whether to write the author into the notes layer's config is the user's call.
# A value set in the notes layer itself is a choice already made, so leave it alone
author_differs=0
for key in user.name user.email; do
  pub=$(git -C "$target" config --get "$key" || true)
  if [ -n "$pub" ] && ! lgit config --local --get "$key" >/dev/null &&
     [ "$pub" != "$(lgit config --get "$key" || true)" ]; then
    author_differs=1
  fi
done
if [ "$author_differs" = 1 ]; then
  warn "the author of this repo ($(git -C "$target" config --get user.name || true) <$(git -C "$target" config --get user.email || true)>) is set only on the public side, and the notes layer does not read it."
  warn "git mt commit stops, or goes in under another author. To use the same author in the notes layer:"
  # shellcheck disable=SC2016 # $(...) is for the user's shell, not to be expanded here
  printf '  %s\n' 'git mt config user.name "$(git config user.name)"' 'git mt config user.email "$(git config user.email)"' >&2
fi
# If the notes layer's files look untracked from the public side, the public side's exclude is not working
leak=$(LC_ALL=C comm -12 <(git -C "$target" ls-files -o --exclude-standard | LC_ALL=C sort) \
                         <(lgit ls-files -c -o --exclude-standard | LC_ALL=C sort))
if [ -n "$leak" ]; then
  warn "the notes layer's files show up in the public side's git status:"
  printf '%s\n' "$leak" | head -n 20 | sed 's/^/  /' >&2
fi
# In the notes layer but not in the working tree (when a new worktree of the same name took over an old notes
# layer, etc.). This script cannot tell whether they were deleted or should come back, so it only says so
if [ "$fresh" = 0 ]; then
  missing=$(lgit ls-files -d)
  if [ -n "$missing" ]; then
    warn "some files are in the notes layer but not in the working tree. To bring them back, git mt checkout -- <path>:"
    printf '%s\n' "$missing" | head -n 20 | sed 's/^/  /' >&2
  fi
fi

trap - EXIT
if [ "$fresh" = 1 ] && [ "$mode" = init ]; then
  echo "Created the notes layer: $layer"
elif [ "$fresh" = 1 ]; then
  echo "Overlaid the notes layer: $layer (origin: $url / branch: $branch)"
  echo "The clone it came from ($src) can be deleted"
fi
echo "Operate on the notes layer with git mt <command> (e.g. git mt status)"
