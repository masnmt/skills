#!/usr/bin/env bash
# コミットに入る状態を読む。「確認」の直前と、未追跡ファイルを git add した後に呼ぶ。
#
# 使い方:
#   read-status.sh [--lang ja|en]                 # 変更を全部入れるとき (git commit -a 相当)
#   read-status.sh [--lang ja|en] <パス>...        # 束のパスを渡すとき (git commit -- <パス> 相当)
#   read-status.sh [--lang ja|en] --index         # hunk の束のとき (パスを渡さない git commit 相当)
#
# --lang は群の見出しと注記の言語 (既定は en)。会話の言語に合わせて渡す。確認にそのまま
# 書き写すので、会話が日本語なのに英語の見出しが出ないようにする。
# stdout:
#   このコミットに入る <n> 件
#     <記号> <パス>
#   （空行）
#   今回は入らない <n> 件
#     <記号> <パス>
#   （空行）
#   fingerprint: <指紋>
#   === status ===
#   <git status -uall の出力。未追跡をまとめたときは -uno>
#
# fingerprint は、このコミットに入る中身の指紋 (fingerprint.sh)。言語によらず同じ見出しで出す。確認には書き写さず、コミットのときに
# commit.sh --expect に渡す。確認の後に作業ツリーが変わっていたら、commit.sh が止める。
# パスと記号だけでは、確認の後に中身が書き換わっても同じ一覧が出て気付けない。
#
# 群の分け方は「コミットに入るか」で、git status の節 (ステージ済み/未ステージ) では
# ない。パスを渡さなければ追跡下の変更が全部入り、渡せばそのパスだけが入る。
# 未追跡ファイルはパスに含めない限り入らない。
#
# 一部だけステージしたファイルは「入る」側に注記を付ける。**どちらが入るかはモードで
# 逆になる。** 既定 (-a・パス指定) は作業ツリーの中身が全部入り、--index は index に
# 載せた分だけが入る。取り違えると、承認したものと違うものがコミットされる。
#
# --index は hunk の束専用。commit-amend.md の「hunk の束」で、束ごとに patch を
# git apply --cached してからパスを渡さずにコミットする経路でだけ使う。この経路では
# 作業ツリーに他の束の変更が残ったままなので、既定のモードでは一覧が嘘になる。
# パスは渡せない (コミット側もパスを渡さないため)。
#
# 「今回は入らない」の未追跡ファイルは、1 つのフォルダに 20 件より多くあれば、フォルダごとに
# 1 行へまとめる (見出しの件数はファイルの数のまま)。コミットしない道具のフォルダに千件単位の
# ファイルがあると、確認に写せないうえ、長すぎる出力は Claude Code がファイルへ逃がして先頭しか
# 見せないので、fingerprint の行も読めなくなる。末尾の git status も、まとめたときは未追跡を
# 出さない (同じ千件がもう一度並ぶため。未追跡は群に全部出ている)。
# 「このコミットに入る」はまとめない。利用者が承認する中身そのもののため。
#
# まとめ始める件数は git config で変えられる。0 ならまとめない。
#   git config --global gen-commit-message.foldUntracked 50   # 自分の全リポジトリ
#   git config gen-commit-message.foldUntracked 0             # このリポジトリだけ
# まとめる単位は、中身が全部未追跡ならその一番上のフォルダ (git status の既定が 1 行に
# する単位)、追跡しているファイルもあるフォルダならその直下。リポジトリの直下は ./ と出す。
#
# 先頭の行を動かさないこと。ターミナルの Claude Code はツール出力を先頭 3 行だけ
# 残して畳むので、件数を末尾に置くと展開するまで見えない。
#
# パスは -z で読むこと。porcelain の既定は空白や非 ASCII を含むパスを
# クォートして出すので、そのまま並べると実際のパスと違うものが確認に出る。
#
# 終了ステータス:
#   0         読めた (変更が無くても 0)
#   2         --index にパスを渡した・--lang の値が違う (使い方の誤り)
#   それ以外  git status の失敗 (リポジトリの外など)
set -eu

lang=en
if [[ "${1:-}" == "--lang" ]]; then
  case "${2:-}" in
    ja | en) lang=$2 ;;
    *)
      echo "read-status.sh: --lang は ja か en: ${2:-}" >&2
      exit 2
      ;;
  esac
  shift 2
fi

# 見出しと注記。確認にそのまま書き写されるので、会話の言語で出す
if [[ "$lang" == ja ]]; then
  L_IN="このコミットに入る"
  L_OUT="今回は入らない"
  L_CONFLICT="競合 (解決するまでコミットできない)"
  L_NONE="変更なし"
  L_EMPTY="このコミットに入るものがありません"
  N_UNTRACKED=" (未追跡。git add が要る)"
  N_INDEX=" (index に載せた分だけが入る。作業ツリーの残りは入らない)"
  N_PARTIAL=" (一部だけステージ済みだが、作業ツリーの全部が入る)"
  N_RENAME_HALF=" (束のパスに改名の片方しか無い。コミットには元と先の両方を渡すこと)"
  F_FOLDED=" (未追跡 %d 件をまとめた)"
else
  L_IN="Goes into this commit"
  L_OUT="Not this time"
  L_CONFLICT="Conflicts (cannot commit until resolved)"
  L_NONE="No changes"
  L_EMPTY="Nothing goes into this commit"
  N_UNTRACKED=" (untracked; needs git add)"
  N_INDEX=" (only what is in the index goes in; the rest of the working tree does not)"
  N_PARTIAL=" (partly staged, but the whole working tree version goes in)"
  N_RENAME_HALF=" (only one side of the rename is in the bundle paths; pass both to the commit)"
  F_FOLDED=" (%d untracked files, folded)"
fi

mode=worktree
if [[ "${1:-}" == "--index" ]]; then
  mode=index
  shift
  if (($# > 0)); then
    echo "read-status.sh: --index にパスは渡せない (コミット側もパスを渡さない経路のため)" >&2
    exit 2
  fi
fi

# 未追跡をまとめ始める件数。値が読めなくても止めない (表示だけの設定なので、コミットを
# 止める理由にならない)。既定で進め、最後に stderr で知らせる
FOLD_KEY=gen-commit-message.foldUntracked
fold=20
fold_warning=""
rc=0
value=$(git config --int --get "$FOLD_KEY" 2>/dev/null) || rc=$?
if ((rc == 0)) && [[ "$value" != -* ]]; then
  fold=$value
elif ((rc != 1)); then # 1 は設定が無いとき
  fold_warning="read-status.sh: git config $FOLD_KEY が 0 以上の整数でない。既定の $fold で進めた"
fi

# コミットに入るかの判定。パスを渡していなければ追跡下の変更は全部入る。
in_commit() {
  local path="$1" arg
  (($# > 1)) || return 1
  shift
  for arg in "$@"; do
    [[ "$path" == "$arg" || "$path" == "$arg"/* ]] && return 0
  done
  return 1
}

# コミット後にそのファイルがどうなるかの 1 文字。作業ツリーの側を優先する。
# 新規 (A) と改名 (R) は index にしか出ないので先に見る。
status_mark() {
  local x="$1" y="$2"
  case "$x$y" in
    *D) printf 'D' ;;
    A*) printf 'A' ;;
    R*) printf 'R' ;;
    ' '*) printf '%s' "$y" ;;
    *' ') printf '%s' "$x" ;;
    *) printf '%s' "$y" ;;
  esac
}

incoming=()
excluded=()
untracked=() # excluded のうち未追跡のもの。パスだけを持ち、まとめてから excluded に足す
unmerged=()

while IFS= read -r -d '' entry; do
  [[ -n "$entry" ]] || continue
  x=${entry:0:1}
  y=${entry:1:1}
  path=${entry:3}

  # 改名と複写は「変更後<NUL>変更前」の 2 レコードで出る。表示は「変更前 -> 変更後」に
  # まとめるが、束のパスとの照合は元と先を別々に行う (結合した文字列はどちらにも一致しない)
  src=""
  if [[ "$x" == R || "$x" == C ]]; then
    IFS= read -r -d '' src || src=""
  fi
  shown="$path"
  if [[ -n "$src" ]]; then
    shown="$src -> $path"
  fi

  if [[ "$x" == U || "$y" == U || "$x$y" == AA || "$x$y" == DD ]]; then
    unmerged+=("$x$y $shown")
    continue
  fi

  if [[ "$x" == '?' ]]; then
    if in_commit "$path" "$@"; then
      incoming+=("? $shown$N_UNTRACKED")
    else
      untracked+=("$path")
    fi
    continue
  fi

  if [[ "$mode" == index ]]; then
    # index に載っているものだけが入る。作業ツリーだけの変更は残る
    if [[ "$x" == ' ' ]]; then
      excluded+=("$y $shown")
    elif [[ "$x" != ' ' && "$y" != ' ' ]]; then
      incoming+=("$x $shown$N_INDEX")
    else
      incoming+=("$x $shown")
    fi
    continue
  fi

  mark="$(status_mark "$x" "$y")"
  note=""
  # index と作業ツリーの両方に変更があるもの。入る側だけ注記する
  if [[ "$x" != ' ' && "$y" != ' ' ]]; then
    note=$N_PARTIAL
  fi

  if (($# == 0)); then
    incoming+=("$mark $shown$note")
    continue
  fi

  if [[ -n "$src" ]]; then
    # 改名は元と先のどちらかが束のパスにあれば「入る」扱い。ただし片方だけを
    # git commit に渡すと改名の半分しか入らないので、両方渡せと添える
    hits=0
    if in_commit "$path" "$@"; then hits=$((hits + 1)); fi
    if in_commit "$src" "$@"; then hits=$((hits + 1)); fi
    if ((hits == 2)); then
      incoming+=("$mark $shown$note")
    elif ((hits == 1)); then
      incoming+=("$mark $shown$note$N_RENAME_HALF")
    else
      excluded+=("$mark $shown")
    fi
    continue
  fi

  if in_commit "$path" "$@"; then
    incoming+=("$mark $shown$note")
  else
    excluded+=("$mark $shown")
  fi
done < <(git status --porcelain=v1 -uall -z)

# untracked を excluded に足す。porcelain は未追跡を最後に出すので、並びは変わらない
excluded_count=$((${#excluded[@]} + ${#untracked[@]}))
folded=0

fold_untracked() {
  local entry p d i n top="" last=0
  local tops=() # 中身が全部未追跡のフォルダ
  local dirs=() counts=() printed=() # まとめる先のフォルダと、その件数・出したか (同じ添字)
  local owner=() # untracked と同じ添字で、dirs の添字

  while IFS= read -r -d '' entry; do
    if [[ "$entry" == '?? '*/ ]]; then tops+=("${entry:3}"); fi
  done < <(git status --porcelain=v1 -unormal -z)

  for p in "${untracked[@]}"; do
    # 同じフォルダのものは続けて出るので、直前に当たったフォルダから見る
    if [[ -z "$top" || "$p" != "$top"* ]]; then
      top=""
      for d in ${tops[@]+"${tops[@]}"}; do
        if [[ "$p" == "$d"* ]]; then
          top=$d
          break
        fi
      done
    fi
    if [[ -n "$top" ]]; then
      d=$top
    elif [[ "$p" == */* ]]; then
      d="${p%/*}/"
    else
      d="./"
    fi
    if ((${#dirs[@]} == 0)) || [[ "${dirs[$last]}" != "$d" ]]; then
      last=${#dirs[@]}
      for ((i = 0; i < ${#dirs[@]}; i++)); do
        if [[ "${dirs[$i]}" == "$d" ]]; then
          last=$i
          break
        fi
      done
      if ((last == ${#dirs[@]})); then
        dirs+=("$d")
        counts+=(0)
        printed+=(0)
      fi
    fi
    counts[last]=$((counts[last] + 1))
    owner+=("$last")
  done

  for ((n = 0; n < ${#untracked[@]}; n++)); do
    i=${owner[$n]}
    if ((counts[i] <= fold)); then
      excluded+=("? ${untracked[$n]}")
    elif ((printed[i] == 0)); then
      printed[i]=1
      folded=1
      # shellcheck disable=SC2059 # 書式は上の F_FOLDED (言語ごとの固定の文) だけ
      excluded+=("? ${dirs[$i]}$(printf "$F_FOLDED" "${counts[$i]}")")
    fi
  done
}

if ((fold > 0 && ${#untracked[@]} > fold)); then
  fold_untracked
elif ((${#untracked[@]})); then
  for p in "${untracked[@]}"; do excluded+=("? $p"); done
fi

print_group() { # $1: 見出し, $2: 件数 (まとめた行があると行数と違う), $3...: 行
  local label="$1" count="$2"
  shift 2
  if [[ "$lang" == ja ]]; then
    printf '%s %d 件\n' "$label" "$count"
  else
    printf '%s: %d\n' "$label" "$count"
  fi
  printf '  %s\n' "$@"
  printf '\n'
}

if ((${#incoming[@]} == 0 && ${#excluded[@]} == 0 && ${#unmerged[@]} == 0)); then
  printf '%s\n\n' "$L_NONE"
else
  if ((${#incoming[@]})); then
    print_group "$L_IN" "${#incoming[@]}" "${incoming[@]}"
  else
    printf '%s\n\n' "$L_EMPTY"
  fi
  if ((${#excluded[@]})); then
    print_group "$L_OUT" "$excluded_count" "${excluded[@]}"
  fi
  if ((${#unmerged[@]})); then
    print_group "$L_CONFLICT" "${#unmerged[@]}" "${unmerged[@]}"
  fi
fi

if [[ "$mode" == index ]]; then
  printf 'fingerprint: %s\n' "$("$(dirname "$0")/fingerprint.sh" --index)"
else
  printf 'fingerprint: %s\n' "$("$(dirname "$0")/fingerprint.sh" "$@")"
fi
echo "=== status ==="
if ((folded)); then
  git -c advice.statusHints=false status -uno
else
  git -c advice.statusHints=false status -uall
fi
if [[ -n "$fold_warning" ]]; then
  echo "$fold_warning" >&2
fi
