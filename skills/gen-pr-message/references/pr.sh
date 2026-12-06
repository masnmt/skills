#!/usr/bin/env bash
# gen-pr-message の駆動スクリプト。決定的な手順を 2 つのサブコマンドに畳み、
# モデル側の往復を減らす (以前は base-branch.sh → pr-template.sh → read-changes.sh →
# gh / upstream の確認 → push-branch.sh → create-pr.sh を個別に呼んでいた)。
# 個々の判断は既存のスクリプトが持ち、ここは合成だけを行う。
#
# 使い方:
#   pr.sh prepare [--fetch] [--head <branch>] [<base>]
#   pr.sh create [--https|--save] < メッセージ
#
# prepare: base の決定 (+fetch)・テンプレート検出・変更の読み出し・gh の有無・
# push の要否を 1 回で出す。<base> は PR 先 (無ければ gh-merge-base か origin/HEAD)、
# --head は PR 元で、今いるブランチと違うときに渡す (ローカルのブランチだけ)。
# stdout は base-branch.sh の出力 (base= base_remote= source= confirm= ほか) に続けて:
#   branch=<PR 元のブランチ。--head が無ければ今のブランチ>
#   gh=0|1
#   push=0|1            PR 元に push が要るか (origin に無い / 一致しない)
#   template= / choice=  pr-template.sh の出力 (無ければ出ない)
#   commits= files= と === commits === / === diff ===  (read-changes.sh)
#
# prepare の終了ステータス:
#   0   そろった
#   1/2/3/4  base-branch.sh のまま (1 ブランチを聞く / 2 broken-head.md /
#            3 fetch が認証で失敗 / 4 fetch がそれ以外で失敗)
#   6   コミットが無い (PR にするものが無い)
#   64  引数の誤り、または --head のブランチがローカルに無い
#
# create: stdin の書式は create-pr.sh (= .git/PR_MESSAGE.txt) と同じ。
# 書式を検査してから、upstream が無ければ push し、PR を作成する。
# **検査が先なのは、不正な入力で push だけが起きるのを防ぐため。**
#
# create の終了ステータス:
#   0   PR を作成した (url= / url_unknown=1)
#   3   push が認証で失敗。読み替えの見込みあり (prefix= が出る) → auth-retry.md。
#       メッセージは file= に退避済み
#   4   作成しなかった (gh が無い / HTTPS へ読み替え不能 / gh の作成失敗)。
#       stderr が理由。file= に出力済み
#   5   push が認証以外で失敗。file= に出力済み
#   64  stdin の書式が不正、またはブランチがローカルにも origin にも無い。
#       PR もファイルも作らず、push もしていない
#
# --save は push も PR 作成もせず、検査して .git/PR_MESSAGE.txt に書き出すだけ
# (確認ゲートの FILE の口)。--https は利用者の承諾後だけに使う (auth-retry.md)。
set -eu

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  echo "使い方: pr.sh prepare [--fetch] [--head <branch>] [<base>] | pr.sh create [--https|--save]" >&2
}

# push が要るかを origin/<branch> の実在と一致で決める。**ローカルの upstream 設定では
# 決めないこと** — (1) head が今のブランチでない PR ではローカルに同名ブランチが無く、
# 存在しないブランチを push しようとする。(2) push 済みのブランチにその後コミットを
# 足した場合、upstream はあるが remote が古く、push しないと古い内容の PR になる。
# どちらも実地で踏んだ。
# 戻り値: 0 要る / 1 要らない (origin が最新) / 2 ローカルにも origin にも無い
needs_push() {
  local b="$1" lrev rrev
  lrev="$(git rev-parse --verify -q "refs/heads/$b")" || lrev=""
  rrev="$(git rev-parse --verify -q "refs/remotes/origin/$b")" || rrev=""
  if [ -z "$rrev" ]; then
    [ -n "$lrev" ] || return 2
    return 0
  fi
  if [ -n "$lrev" ] && [ "$lrev" != "$rrev" ]; then
    return 0
  fi
  return 1
}

cmd="${1:-}"
shift || true

case "$cmd" in
prepare)
  args=()
  head=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --fetch) args+=("$1") ;;
      --head)
        if [ $# -lt 2 ] || [ -z "$2" ]; then echo "--head にブランチ名を渡すこと" >&2; exit 64; fi
        head="${2#origin/}"; shift ;;
      -*) echo "不明な引数: $1" >&2; exit 64 ;;
      *) args+=("$1") ;;
    esac
    shift
  done

  # PR 元。今いるブランチと違う PR (別のブランチから頼まれた・重ねた PR) は --head で受ける。
  # **ローカルのブランチだけを受け付ける。** origin にだけあるブランチは fetch していない
  # 手元の origin/<branch> を読むことになり、PR に出る差分とずれても気付けない。
  # fetch より前に見るので、ここで止まればネットワークにも触れていない
  head_ref=HEAD
  if [ -n "$head" ]; then
    if ! git rev-parse --verify -q "refs/heads/$head" >/dev/null; then
      echo "ローカルにブランチが無い: $head (origin にだけあるなら、git switch $head で手元に作ってから)" >&2
      exit 64
    fi
    head_ref="refs/heads/$head"
    args+=(--head "$head")
  fi

  # base の決定と fetch。stdout はそのまま通す (終了が 0 以外でも base= は出ていて、
  # 終了 3/4 で続行するときに要る)。stderr (missing= dangling= や git の出力) は
  # 捕まえずに流す
  rc=0
  out="$("$here/base-branch.sh" ${args[@]+"${args[@]}"})" || rc=$?
  [ -z "$out" ] || printf '%s\n' "$out"
  [ "$rc" -eq 0 ] || exit "$rc"

  base_remote=""
  while IFS= read -r line; do
    case "$line" in base_remote=*) base_remote="${line#base_remote=}" ;; esac
  done <<<"$out"

  # gh は決定論的な有無だけをここで見る (認証の可否は試すまで分からないので見ない)。
  # push= は確認ゲートの「push して」の行の分岐に要る
  branch="${head:-$(git branch --show-current)}"
  echo "branch=$branch"
  if command -v gh >/dev/null 2>&1; then echo "gh=1"; else echo "gh=0"; fi
  push=1
  if [ -n "$branch" ]; then
    rc2=0
    needs_push "$branch" || rc2=$?
    [ "$rc2" -eq 1 ] && push=0
  fi
  echo "push=$push"

  # テンプレートの有無はゲートではない (無ければ何も出さずに進む)
  "$here/pr-template.sh" || true

  rc=0
  "$here/read-changes.sh" --diff --head "$head_ref" "$base_remote" || rc=$?
  case "$rc" in
    0) exit 0 ;;
    # 「コミットが無い」を base-branch.sh の 1 (ブランチを聞く) と区別する
    1) exit 6 ;;
    *) exit "$rc" ;;
  esac
  ;;
create)
  mode=push   # 既定は「origin が最新でなければ SSH で push してから作成」
  for a in "$@"; do
    case "$a" in
      --https) mode=https ;;
      --save)  mode=save ;;
      *) echo "不明な引数: $a" >&2; exit 64 ;;
    esac
  done
  msg="$(cat)"

  # 書式の検査を先に済ませる。ここで落ちれば push もファイル出力も起きていない
  printf '%s\n' "$msg" | "$here/create-pr.sh" --check

  if [ "$mode" = save ]; then
    printf '%s\n' "$msg" | "$here/create-pr.sh" --save
    exit 0
  fi

  branch="$(printf '%s\n' "$msg" | sed -n '1p')"
  branch="${branch##* <- }"

  rc2=0
  needs_push "$branch" || rc2=$?
  if [ "$rc2" -eq 2 ]; then
    echo "ブランチが見つからない: $branch (ローカルにも origin/ にも無い)" >&2
    exit 64
  fi
  if [ "$rc2" -eq 0 ]; then
    push_args=("$branch")
    [ "$mode" != https ] || push_args=(--https "$branch")
    rc=0
    "$here/push-branch.sh" "${push_args[@]}" || rc=$?
    if [ "$rc" -ne 0 ]; then
      # 承認済みのメッセージを失わない。作れなかったときと同じ場所に落とすので、
      # 承諾後は `pr.sh create --https < .git/PR_MESSAGE.txt` で流し直せる
      printf '%s\n' "$msg" | "$here/create-pr.sh" --save
      exit "$rc"
    fi
  fi

  rc=0
  printf '%s\n' "$msg" | "$here/create-pr.sh" || rc=$?
  case "$rc" in
    0) exit 0 ;;
    # gh が無い (4) と gh の作成失敗 (3) は、呼び出し側のやることが同じ
    # (「作成しなかったとき」を伝える。理由は stderr、本文は file=) なので畳む
    3|4) exit 4 ;;
    *) exit "$rc" ;;
  esac
  ;;
*)
  usage
  exit 64
  ;;
esac
