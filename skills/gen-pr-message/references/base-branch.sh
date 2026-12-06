#!/usr/bin/env bash
# PR の base branch を決める。gen-pr-message の Step 1 から呼ばれる。
#
# 使い方:
#   base-branch.sh [--head <branch>] [<base>]           決定だけ（読み取りのみ。ネットワークに触らない）
#   base-branch.sh --fetch [--head <branch>] [<base>]   決定してから git fetch origin <base> まで行う
#
#   <base>           利用者が指定した base。無ければ gh-merge-base か origin/HEAD から決める
#   --head <branch>  PR 元のブランチ。gh-merge-base はこのブランチの設定を読む。
#                    無ければ今のブランチ
#
# stdout (1 行 1 つ。決まれば終了ステータスに関わらず先に出す):
#   base=main
#   base_remote=origin/main
#   source=gh-merge-base|origin/HEAD|argument
#   confirm=0|1           1 なら一意に決まっていない。呼び出し側で確認を取る
#   upstream_differs=<ref>  ローカルの <base> が origin 以外を追跡しているとき
#   retry=https           SSH が認証で落ちて HTTPS で通したとき
#
# 終了ステータス:
#   0  決まった（--fetch なら fetch も成功）
#   1  base branch が決まらない              → 利用者にブランチ名を聞く
#      候補が無かった場合と、候補の ref が origin に無い場合の両方。後者は
#      stderr に missing=<ref> と from=<source> が出る。そのブランチがローカルには
#      あるなら local=<base> も出る (origin に push してもらう)
#   2  origin/HEAD が実在しないブランチを指す → references/broken-head.md
#      **source=origin/HEAD のときだけ。** 他の由来で 2 を返すと、
#      broken-head.md が無関係な修復を案内することになる
#   3  fetch が認証で落ちた（HTTPS 再試行も駄目 か gh 無し）→ 手で通すか聞く
#   4  fetch がそれ以外で落ちた              → 続行するかを聞く
#
# fetch は読み取りなので、認証で落ちたら HTTPS へ読み替えて自動で再試行する。
# 確認は要らない（リモートを書き換えないため）。push はこの限りではないので
# push-branch.sh に分けてある。
#
# stderr には人が読む詳細を出す。2 なら dangling=<ref>、3/4 なら git の出力。
set -eu

# shellcheck source=git-remote-lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/git-remote-lib.sh"

do_fetch=0
want=""
head=""
while [ $# -gt 0 ]; do
  case "$1" in
    --fetch) do_fetch=1 ;;
    --head)
      if [ $# -lt 2 ] || [ -z "$2" ]; then echo "--head にブランチ名を渡すこと" >&2; exit 64; fi
      head="$2"; shift ;;
    -*) echo "不明な引数: $1" >&2; exit 64 ;;
    *) want="$1" ;;
  esac
  shift
done

if [ -n "$want" ]; then
  # 利用者が指定したブランチ名。origin/ が付いていても落とす
  base="${want#origin/}"
  source="argument"
else
  # gh-merge-base は PR 元のブランチの設定。今いるブランチと違う PR では --head で渡される
  cur="${head:-$(git branch --show-current)}"
  # `git config --get` はキーが無くても空文字列を返すことがあるので、
  # 終了ステータスではなく値の空判定で分岐する
  base="$(git config --get "branch.$cur.gh-merge-base" 2>/dev/null || true)"
  if [ -n "$base" ]; then
    source="gh-merge-base"
  else
    ref="$(git symbolic-ref -q refs/remotes/origin/HEAD 2>/dev/null || true)"
    base="${ref#refs/remotes/origin/}"
    # 前置詞が落ちなかった場合は想定外の形なので採用しない
    [ "$base" != "$ref" ] || base=""
    source="origin/HEAD"
  fi
fi

[ -n "$base" ] || exit 1

# 値が空でないことと、そのブランチが在ることは別。
#
# **終了 2 を出すのは source=origin/HEAD のときだけ。** あれは「既定ブランチが改名されて
# ローカルの参照が取り残された」という診断で、broken-head.md は
# `git remote set-head origin --auto` を案内する。引数で渡された名前や古くなった
# gh-merge-base が原因のときにこれを出すと、**無関係な修復を勧めることになる**。
if ! git rev-parse --verify -q "refs/remotes/origin/$base" >/dev/null; then
  echo "missing=origin/$base" >&2
  echo "from=$source" >&2
  if [ "$source" = "origin/HEAD" ]; then
    echo "dangling=origin/$base" >&2
    exit 2
  fi
  # ローカルにだけある (重ねた PR の下のブランチをまだ push していないなど)。
  # **ローカルの <base> と比べて進めないこと。** GitHub は remote に無いブランチを base に
  # できないので PR を作る時点で落ち、base の push は確認の承認にも入っていない。
  # 呼び出し側が、先に push してもらうよう利用者に伝える
  if git rev-parse --verify -q "refs/heads/$base" >/dev/null; then
    echo "local=$base" >&2
  fi
  exit 1
fi

# 比較の基点は **fetch するリモートと揃える**。下で origin から fetch するので
# origin/<base>。ローカルの <base> の upstream を採ると、fork 構成 (ローカル main が
# upstream/main を追跡し origin/main も在る) で fetch する ref と比較する ref が
# ずれる。差分と PR の内容が食い違い、しかも気付けない (実測)。
base_remote="origin/$base"

# ずれる構成では黙って進めない。confirm=1 を立てて呼び出し側に確認させる。
confirm=0
if git rev-parse --verify -q "refs/heads/$base" >/dev/null; then
  up="$(git rev-parse --abbrev-ref "$base@{upstream}" 2>/dev/null || true)"
  if [ -n "$up" ] && [ "$up" != "$base_remote" ]; then
    echo "upstream_differs=$up"
    confirm=1
  fi
fi

printf 'base=%s\nbase_remote=%s\nsource=%s\nconfirm=%s\n' \
  "$base" "$base_remote" "$source" "$confirm"

[ "$do_fetch" -eq 1 ] || exit 0

# リモート追跡 ref を更新するだけ。ローカルの <base> は触らない
if err="$(git fetch origin "$base" 2>&1)"; then
  exit 0
fi

if ! is_auth_error "$err"; then
  printf '%s\n' "$err" >&2
  exit 4
fi

# 認証で落ちた。fetch は読み取りなので確認なしで HTTPS へ読み替えて再試行する
if prefix="$(https_retry_prefix)" && [ -n "$prefix" ]; then
  if err2="$(git -c "url.$HTTPS_BASE.insteadOf=$prefix" fetch origin "$base" 2>&1)"; then
    echo "retry=https"
    exit 0
  fi
  printf '%s\n' "$err2" >&2
fi
printf '%s\n' "$err" >&2
exit 3
