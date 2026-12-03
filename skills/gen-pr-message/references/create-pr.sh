#!/usr/bin/env bash
# PR を作成する。作れなければ本文を .git/PR_MESSAGE.txt に落とす。
# gen-pr-message の Step 3 から呼ばれる。
#
# 使い方: メッセージを stdin で渡す。
#
#   create-pr.sh <<'EOF'
#   main <- feature/login
#
#   feat: ログイン画面を追加した
#
#   ## 概要
#   ...
#   EOF
#
#   create-pr.sh --check   検査だけ。副作用なし (0 か 64)。pr.sh が push の前に使う
#   create-pr.sh --save    検査して .git/PR_MESSAGE.txt に書き出すだけ。PR は作らない
#
# stdin の書式（PR_MESSAGE.txt と同じ）:
#   1 行目  <base> <- <branch>   base はブランチ名だけ。origin/ を付けない
#   2 行目  空行
#   3 行目  タイトル
#   4 行目  空行
#   5 行目以降  本文
#
# **タイトルと本文をシェルの引数に埋めないこと。** ここが stdin なのは、
# バッククォートや `'` が混ざってもコマンドとして解釈されないようにするため。
# gh に --title-file は無いが、argv で渡すぶんには何が入っていてもよい。
#
# stdout:
#   title_bytes=<n>       タイトルの UTF-8 バイト数。72 を超えていたら警告も出す
#   url=<PR の URL>       作成できたとき
#   url_unknown=1         作成できたが URL を読み取れなかったとき（終了は 0）
#   file=<path>           ファイルに落としたとき
#   rotated=<path>        既存を退避したとき
#
# 終了ステータス:
#   0  PR を作成した
#   3  gh は在るが作成に失敗した     → 本文はファイルに出してある
#   4  gh が無い                     → 本文はファイルに出してある
#  64  stdin の書式が不正
#
# stderr には gh の出力をそのまま出す。
set -eu

mode=create
for a in "$@"; do
  case "$a" in
    --check) mode=check ;;
    --save)  mode=save ;;
    *) echo "不明な引数: $a" >&2; exit 64 ;;
  esac
done

msg="$(cat)"

# 1 行目から向きを取る
dir_line="$(printf '%s\n' "$msg" | sed -n '1p')"
case "$dir_line" in
  *' <- '*) ;;
  *) echo "1 行目が '<base> <- <branch>' の形になっていない: $dir_line" >&2; exit 64 ;;
esac
base="${dir_line%% <- *}"
branch="${dir_line##* <- }"

case "$base" in
  origin/*) echo "base に origin/ を含めないこと: $base" >&2; exit 64 ;;
esac
if [ -z "$base" ] || [ -z "$branch" ]; then
  echo "base か branch が空: $dir_line" >&2; exit 64
fi

# 2 行目と 4 行目は空行。**この検査を外さないこと。** 空行が落ちると全体が 1 行ずれ、
# タイトルに本文の見出しが入り、本文の先頭行が消えたまま PR が作られる (実測)。
# 3 行目も 5 行目も非空なので、この検査が無いと終了 64 で捕まらない。
for n in 2 4; do
  if [ -n "$(printf '%s\n' "$msg" | sed -n "${n}p")" ]; then
    echo "$n 行目は空行にすること（書式が 1 行ずれている）" >&2; exit 64
  fi
done

title="$(printf '%s\n' "$msg" | sed -n '3p')"
if [ -z "$title" ]; then
  echo "3 行目にタイトルが無い" >&2; exit 64
fi
body="$(printf '%s\n' "$msg" | sed -n '5,$p')"
if [ -z "$body" ]; then
  echo "5 行目以降に本文が無い" >&2; exit 64
fi

# 検査だけの経路。ここまでで書式は全部見ている
if [ "$mode" = check ]; then
  exit 0
fi

# BSD の wc (macOS) は数の前に空白を付ける。算術展開で数だけにする
title_bytes=$(( $(printf '%s' "$title" | wc -c) ))
echo "title_bytes=$title_bytes"
if [ "$title_bytes" -gt 72 ]; then
  echo "警告: タイトルが 72 バイトを超えている。超えた分は本文の先頭に挿入される" >&2
fi

# 作れなかったときに stdin の内容をそのまま落とす。書式が同じなので加工しない。
write_file() {
  local f saved stamp
  f="$(git rev-parse --git-dir)/PR_MESSAGE.txt"
  if [ -e "$f" ]; then
    # 退避名は「今の時刻」ではなく元ファイルの mtime。中身がいつ作られたかを残す。
    # `date -r <ファイル>` を受けない BSD の date (-r は秒だけ) には、stat -f %m で秒を取って渡す
    stamp="$(date -r "$f" +%y%m%d-%H%M%S 2>/dev/null)" ||
      stamp="$(date -r "$(stat -f %m "$f")" +%y%m%d-%H%M%S)"
    saved="${f%.txt}.$stamp.txt"
    mv "$f" "$saved"
    echo "rotated=$saved"
  fi
  printf '%s\n' "$msg" > "$f"
  echo "file=$f"
}

# 書き出しだけの経路 (FILE の口と、pr.sh が push に失敗したときの退避)
if [ "$mode" = save ]; then
  write_file
  exit 0
fi

if ! command -v gh >/dev/null 2>&1; then
  echo "gh が見つからない" >&2
  write_file
  exit 4
fi

# --body-file を渡すと gh はリポジトリの PR テンプレートを読まない。
# テンプレートの反映は本文を作る側 (Step 2) の仕事。
# **--head を省かないこと。** 省くと「そのときチェックアウトされているブランチ」から
# PR が作られる (実測)。.git/PR_MESSAGE.txt を後から流し込む経路では、その頃には
# チェックアウトが移っている。
# 最初の https:// トークンを取り出す。**外部コマンドを使わないこと。**
# grep も head も mktemp も要らないので、それらが無い環境でも動く。
# 行全体が URL であることを要求しない（`Created ... (https://...)` の形もある）。
first_url() {
  local s="$1" rest
  case "$s" in
    *https://*) ;;
    *) return 1 ;;
  esac
  rest="${s#*https://}"
  rest="https://${rest%%[[:space:]]*}"
  # `(https://...)` のように括られている場合があるので、末尾の記号を落とす。
  # PR の URL は数字で終わるので、これらを削っても本体は削れない。
  while :; do
    case "$rest" in
      *[\)\]\>\"\',.\;]) rest="${rest%?}" ;;
      *) break ;;
    esac
  done
  printf '%s\n' "$rest"
}

# **gh の stderr を $out に混ぜないこと。** 進捗や警告が URL の取り出しに引っかかる。
# 捕まえずにそのまま流せば、利用者にも見えるうえ一時ファイルも要らない。
if out="$(printf '%s\n' "$body" | gh pr create \
            --base "$base" --head "$branch" --title "$title" --body-file -)"; then
  if url="$(first_url "$out")"; then
    echo "url=$url"
  else
    # PR は作られている。**失敗として扱わないこと。** URL だけが読めていない。
    echo "url_unknown=1"
    echo "PR は作成されたが URL を読み取れなかった。gh の出力をそのまま伝えること" >&2
    printf '%s\n' "$out" >&2
  fi
  exit 0
fi
printf '%s\n' "$out" >&2
write_file
exit 3
