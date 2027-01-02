#!/usr/bin/env bash
# Prints the id of a git tree that holds the working tree as it is now, new files included.
# Comparing two of them shows what changed in between: git diff --name-status <before> <after>
#
# usage: snapshot.sh   (anywhere in the repository)
#
# `git diff` leaves out new files, and it cannot tell the user's own uncommitted changes from those of a role.
# Files git ignores are not in the tree. The index, the working tree, and the branches are not touched: a copy of
# the index is used. The tree is an object no branch points to, so git removes it some weeks later.
#
# Exit status: 0 printed the id / anything else: git's own error
# Written for the bash 3.2 and BSD commands of macOS.
set -eu

cd "$(git rev-parse --show-toplevel)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
index=$(git rev-parse --git-path index)
# With the copy, git does not have to read unchanged files again. A new repository has no index yet
if [ -f "$index" ]; then cp "$index" "$tmp/index"; fi
export GIT_INDEX_FILE="$tmp/index"
git -c advice.addEmbeddedRepo=false add -A
git write-tree
