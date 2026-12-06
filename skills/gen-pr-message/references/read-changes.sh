#!/usr/bin/env bash
# base から PR 元のブランチまでの変更を読む。pr.sh prepare から呼ばれる。
#
# 使い方:
#   read-changes.sh [--head <ref>] <base-remote>          コミットだけ
#   read-changes.sh --diff [--head <ref>] <base-remote>   コミットと差分
#
#   --head <ref>  PR 元 (refs/heads/<branch> など)。無ければ HEAD (今のブランチ)
#
# **`..` と `...` の使い分けをここに閉じ込めてある。**
#   git log  は二点 `..`   その範囲のコミット
#   git diff は三点 `...`  merge-base からの差分
# diff を二点にすると base 側の変更が反転して混ざり、PR には入らない変更を
# 「消した」と書くことになる (実測)。呼び出し側で組み立て直さない。
#
# stdout:
#   commits=<n>
#   files=<n>
#   === commits ===
#   <git log の出力>
#   === diff ===          --diff のとき
#   <git diff の出力>
#
# 終了ステータス:
#   0  コミットが 1 つ以上ある
#   1  コミットが無い（PR にするものが無い）
#  64  引数が不正
set -eu

want_diff=0
base_remote=""
head=HEAD
while [ $# -gt 0 ]; do
  case "$1" in
    --diff) want_diff=1 ;;
    --head)
      if [ $# -lt 2 ] || [ -z "$2" ]; then echo "--head に ref を渡すこと" >&2; exit 64; fi
      head="$2"; shift ;;
    -*) echo "不明な引数: $1" >&2; exit 64 ;;
    *) base_remote="$1" ;;
  esac
  shift
done

if [ -z "$base_remote" ]; then
  echo "<base-remote> を渡すこと（origin/main のような形）" >&2
  exit 64
fi
if ! git rev-parse --verify -q "$base_remote" >/dev/null; then
  echo "$base_remote が見つからない" >&2
  exit 64
fi
if ! git rev-parse --verify -q "$head" >/dev/null; then
  echo "$head が見つからない" >&2
  exit 64
fi

commits="$(git rev-list --no-merges --count "$base_remote..$head")"
# BSD の wc (macOS) は数の前に空白を付ける。算術展開で数だけにする
files=$(( $(git diff --name-only "$base_remote...$head" | wc -l) ))
echo "commits=$commits"
echo "files=$files"

[ "$commits" -gt 0 ] || exit 1

echo "=== commits ==="
git log --no-merges "$base_remote..$head"

[ "$want_diff" -eq 1 ] || exit 0

echo "=== diff ==="
git diff "$base_remote...$head"
