#!/usr/bin/env bash
# base から現在のブランチまでの変更を読む。Step 1 と Step 2 の両方から呼ばれる。
#
# 使い方:
#   read-changes.sh <base-remote>          コミットだけ（Step 1）
#   read-changes.sh --diff <base-remote>   コミットと差分（Step 2）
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
for a in "$@"; do
  case "$a" in
    --diff) want_diff=1 ;;
    -*) echo "不明な引数: $a" >&2; exit 64 ;;
    *) base_remote="$a" ;;
  esac
done

if [ -z "$base_remote" ]; then
  echo "<base-remote> を渡すこと（origin/main のような形）" >&2
  exit 64
fi
if ! git rev-parse --verify -q "$base_remote" >/dev/null; then
  echo "$base_remote が見つからない" >&2
  exit 64
fi

commits="$(git rev-list --no-merges --count "$base_remote..HEAD")"
# BSD の wc (macOS) は数の前に空白を付ける。算術展開で数だけにする
files=$(( $(git diff --name-only "$base_remote...HEAD" | wc -l) ))
echo "commits=$commits"
echo "files=$files"

[ "$commits" -gt 0 ] || exit 1

echo "=== commits ==="
git log --no-merges "$base_remote..HEAD"

[ "$want_diff" -eq 1 ] || exit 0

echo "=== diff ==="
git diff "$base_remote...HEAD"
