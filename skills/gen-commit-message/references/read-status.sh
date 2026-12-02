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
#   <git status -uall の出力>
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
      excluded+=("? $shown")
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

print_group() { # $1: 見出し, $2...: 行
  local label="$1"
  shift
  if [[ "$lang" == ja ]]; then
    printf '%s %d 件\n' "$label" "$#"
  else
    printf '%s: %d\n' "$label" "$#"
  fi
  printf '  %s\n' "$@"
  printf '\n'
}

if ((${#incoming[@]} == 0 && ${#excluded[@]} == 0 && ${#unmerged[@]} == 0)); then
  printf '%s\n\n' "$L_NONE"
else
  if ((${#incoming[@]})); then
    print_group "$L_IN" "${incoming[@]}"
  else
    printf '%s\n\n' "$L_EMPTY"
  fi
  if ((${#excluded[@]})); then
    print_group "$L_OUT" "${excluded[@]}"
  fi
  if ((${#unmerged[@]})); then
    print_group "$L_CONFLICT" "${unmerged[@]}"
  fi
fi

if [[ "$mode" == index ]]; then
  printf 'fingerprint: %s\n' "$("$(dirname "$0")/fingerprint.sh" --index)"
else
  printf 'fingerprint: %s\n' "$("$(dirname "$0")/fingerprint.sh" "$@")"
fi
echo "=== status ==="
git -c advice.statusHints=false status -uall
