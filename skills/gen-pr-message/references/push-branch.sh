#!/usr/bin/env bash
# 現在のブランチを origin へ push する。gen-pr-message の Step 3 から呼ばれる。
#
# 使い方:
#   push-branch.sh <branch>            SSH（remote の設定どおり）で push
#   push-branch.sh --https <branch>    HTTPS へ読み替えて push（利用者の承諾後だけ）
#
# **このスクリプトは利用者に何も聞かない。** 経路を変える承諾は終了 3 を受けた
# 呼び出し側が取り、取れたら --https で呼び直す。
#
# stdout:
#   pushed=ssh|https      push できたとき
#   prefix=<前置詞>       終了 3 のとき。読み替え先を利用者に伝えるために出す
#
# 終了ステータス:
#   0  push できた
#   3  認証で失敗。HTTPS へ読み替えれば通る見込みがある → 承諾を取って --https で再実行
#   4  認証で失敗。読み替えられない（gh が無い、remote が既に HTTPS など）
#   5  認証以外で失敗
#  64  引数が不正
#
# stderr には git の出力をそのまま出す。
set -eu

# shellcheck source=git-remote-lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/git-remote-lib.sh"

use_https=0
branch=""
for a in "$@"; do
  case "$a" in
    --https) use_https=1 ;;
    -*) echo "不明な引数: $a" >&2; exit 64 ;;
    *) branch="$a" ;;
  esac
done

if [ -z "$branch" ]; then
  echo "ブランチ名を渡すこと" >&2
  exit 64
fi

if [ "$use_https" -eq 1 ]; then
  if ! prefix="$(https_retry_prefix)" || [ -z "$prefix" ]; then
    echo "HTTPS へ読み替えられない (gh が無いか remote の形が対象外)" >&2
    exit 4
  fi
  if err="$(git -c "url.$HTTPS_BASE.insteadOf=$prefix" push -u origin "$branch" 2>&1)"; then
    echo "pushed=https"
    exit 0
  fi
  printf '%s\n' "$err" >&2
  is_auth_error "$err" && exit 4
  exit 5
fi

if err="$(git push -u origin "$branch" 2>&1)"; then
  echo "pushed=ssh"
  exit 0
fi
printf '%s\n' "$err" >&2

is_auth_error "$err" || exit 5

# 認証で落ちた。読み替え先が作れるなら承諾を取る余地がある
if prefix="$(https_retry_prefix)" && [ -n "$prefix" ]; then
  echo "prefix=$prefix"
  exit 3
fi
exit 4
