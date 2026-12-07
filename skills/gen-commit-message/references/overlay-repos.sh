#!/usr/bin/env bash
# 同じ作業ツリーに重なっている、別の git リポジトリを探す。
# 重なった repo の変更は、元の repo の `git status` に出ない。見落とすとコミットから漏れる。
#
# 使い方:
#   overlay-repos.sh
#
# stdout (見つかった repo ごとに 1 行。無ければ何も出さない):
#   <操作>\t<git dir の絶対パス>
#   <操作> は、その repo を操作するコマンドの頭。分からなければ空。上から順に当てる。
#     git <alias>               … `--git-dir` を含む alias で、定義の文字列にその repo の git dir の
#                                 パス (絶対パスか、共通の git dir からの相対パス) が書いてあるもの
#                                 (覚書だけを別に持つレイヤーの git mt など)
#     git dupe                  … git-dupe の repo (<git dir>/dupe) で、git-dupe が入っているとき
#     git --git-dir='<git dir>' … core.worktree を持つ repo。素の git でその repo を操作する
#                                 (パスを組み立てる alias は、文字列にパスが無いので当たらない)
#
# 探すもの:
#   共通の git dir と今の作業ツリーの git dir の下 (4 階層まで) にある、objects/ を持つ git dir のうち、
#   作業ツリーが今の作業ツリーと同じもの (core.worktree で見る)。core.worktree を持たない repo は、
#   今の作業ツリーの git dir の直下の dupe/ (git-dupe の置き場所) だけを数える。
#   submodule の git dir (modules/ の下) は数えない。別の作業ツリーを持つため。
#   作業ツリーの外に git dir を置く道具 (git-side・vcsh など) は見つけられない。リポジトリの指示を見ること。
#
# 書き込みはしない。alias も流さない。alias は `!` で任意のシェルを流せるので、
# 定義の文字列を読んで突き合わせるだけにする (利用者の alias を断りなく動かさない)。
#
# 終了ステータス: 0 (git の外でも 0 で、何も出さない)
set -u

top=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
top=$(cd "$top" && pwd -P)
mine=$(cd "$(git rev-parse --absolute-git-dir)" && pwd -P)
common=$(cd "$(git rev-parse --git-common-dir)" && pwd -P)

# `--git-dir` を含む alias の名前と定義 (同じ添字で並べる)。-z で読むのは、定義が複数行でも崩さないため
names=()
defs=()
while IFS= read -r -d '' entry; do
  def=${entry#*$'\n'}
  case "$def" in *--git-dir*) ;; *) continue ;; esac
  names+=("${entry%%$'\n'*}")
  defs+=("$def")
done < <(git config -z --get-regexp '^alias\.' 2>/dev/null)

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
  case "$d" in "$common"/*) rel=${d#"$common"/} ;; *) rel=$d ;; esac
  i=0
  for n in ${names[@]+"${names[@]}"}; do
    case "${defs[$i]}" in *"$d"*|*"/$rel"*) op="git ${n#alias.}"; break ;; esac
    i=$((i+1))
  done
  if [ -z "$op" ] && [ "${d##*/}" = dupe ] && command -v git-dupe >/dev/null 2>&1; then
    op="git dupe"
  fi
  # 単一引用符で囲めないパス (' を含む) は、空のままにして利用者に聞かせる
  if [ -z "$op" ] && [ -n "$wt" ]; then
    case "$d" in *"'"*) ;; *) op="git --git-dir='$d'" ;; esac
  fi
  printf '%s\t%s\n' "$op" "$d"
done < <(find "$common" "$mine" -maxdepth 4 -name HEAD -type f -print0 2>/dev/null | sort -zu)
exit 0
