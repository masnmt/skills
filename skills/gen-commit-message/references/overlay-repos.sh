#!/usr/bin/env bash
# 同じ作業ツリーに重なっている、別の git リポジトリを探す。
# 重なった repo の変更は、元の repo の `git status` に出ない。見落とすとコミットから漏れる。
#
# 使い方:
#   overlay-repos.sh
#
# stdout (見つかった repo ごとに 1 行。無ければ何も出さない):
#   <操作>\t<git dir の絶対パス>
#   <操作> は、その repo を操作するコマンドの頭。分からなければ空。
#     git <alias>  … `--git-dir` を含む alias で、その repo を指すもの (覚書だけを別に持つレイヤーの git mt など)
#     git dupe     … git-dupe の repo (<git dir>/dupe) で、git-dupe が入っているとき
#
# 探すもの:
#   共通の git dir と今の作業ツリーの git dir の下 (4 階層まで) にある、objects/ を持つ git dir のうち、
#   作業ツリーが今の作業ツリーと同じもの (core.worktree で見る)。core.worktree を持たない repo は、
#   今の作業ツリーの git dir の直下の dupe/ (git-dupe の置き場所) だけを数える。
#   submodule の git dir (modules/ の下) は数えない。別の作業ツリーを持つため。
#   作業ツリーの外に git dir を置く道具 (git-side・vcsh など) は見つけられない。リポジトリの指示を見ること。
#
# 書き込みはしない。`--git-dir` を含む alias には `rev-parse --absolute-git-dir` を渡して流す。
#
# 終了ステータス: 0 (git の外でも 0 で、何も出さない)
set -u

top=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
top=$(cd "$top" && pwd -P)
mine=$(cd "$(git rev-parse --absolute-git-dir)" && pwd -P)
common=$(cd "$(git rev-parse --git-common-dir)" && pwd -P)

# alias は `!` でシェルを流せるので、止まったときのために 5 秒で打ち切る。
# timeout は GNU coreutils のもので macOS に無い (Homebrew の coreutils なら gtimeout)。
# どちらも無ければ打ち切らずに流す。標準入力は /dev/null なので、入力待ちでは止まらない。
# 無いまま `timeout 5 git ...` と書くと、終了 127 を下の `|| continue` が拾い、どの alias も黙って飛ばす
limit=()
if command -v timeout >/dev/null 2>&1; then
  limit=(timeout 5)
elif command -v gtimeout >/dev/null 2>&1; then
  limit=(gtimeout 5)
fi

# `--git-dir` を含む alias と、それが指す git dir (名前=パス)
aliases=()
while read -r key _; do
  name=${key#alias.}
  d=$(${limit[@]+"${limit[@]}"} git "$name" rev-parse --absolute-git-dir 2>/dev/null </dev/null) || continue
  d=$(cd "$d" 2>/dev/null && pwd -P) || continue
  aliases+=("$name=$d")
done < <(git config --get-regexp '^alias\.' 2>/dev/null | grep -e '--git-dir')

while IFS= read -r -d '' head; do
  d=$(cd "$(dirname "$head")" && pwd -P)
  [ -d "$d/objects" ] || continue
  [ "$d" = "$common" ] && continue
  case "$d/" in "$common/modules/"*) continue ;; esac
  wt=$(git --git-dir="$d" config core.worktree 2>/dev/null || true)
  if [ -n "$wt" ]; then
    case "$wt" in /*) ;; *) wt="$d/$wt" ;; esac
    wt=$(cd "$wt" 2>/dev/null && pwd -P) || continue
    [ "$wt" = "$top" ] || continue
  else
    [ "$d" = "$mine/dupe" ] || continue
  fi
  op=""
  for a in ${aliases[@]+"${aliases[@]}"}; do
    if [ "${a#*=}" = "$d" ]; then op="git ${a%%=*}"; break; fi
  done
  if [ -z "$op" ] && [ "${d##*/}" = dupe ] && command -v git-dupe >/dev/null 2>&1; then
    op="git dupe"
  fi
  printf '%s\t%s\n' "$op" "$d"
done < <(find "$common" "$mine" -maxdepth 4 -name HEAD -type f -print0 2>/dev/null | sort -zu)
exit 0
