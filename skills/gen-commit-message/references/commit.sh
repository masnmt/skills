#!/usr/bin/env bash
# メッセージの形を確かめてから git commit に渡す。「コミットの実行」から呼ばれる。
#
# 使い方:
#   commit.sh [--expect <指紋>] [--allow-attribution] [git commit の引数...] <<'MSG'
#   （タイトル）
#
#   （変更詳細と特記事項）
#   MSG
#
# 引数はそのまま `git commit -F -` の後ろに付ける (-a, --amend, -- <パス> など)。
# --expect とその値、--allow-attribution だけは取り除き、git には渡さない (`--` より前ならどこに置いてもよい)。
#
# --expect <指紋>: 確認のときに read-status.sh (か fingerprint.sh) が出した指紋。git を呼ぶ
# 直前に、同じ範囲で取り直して比べ、違えば何もコミットせずに止める (終了 66)。
# 範囲は git commit の引数から決める: `--` の後ろのパス、無ければ -a (--all) で追跡下の全部、
# どちらも無ければ index に載っているファイル (hunk の束)。確認を出してから OK が入るまでに
# 利用者がファイルを編集すると、確認に出したものと違う中身がコミットされていた。
#
# 確かめること (どれかに当たれば git を呼ばず、何もコミットしない):
#   - 1 行目 (タイトル) に空白以外の文字がある
#   - 2 行目が空行である
#   - harness が付けるよう指示してくる attribution の行 (Co-Authored-By: …@anthropic.com・Claude-Session:) が無い。
#     確認では付けていなかった行が、コミットのコマンドを書くときに足されることがあった。
#     利用者やリポジトリの決まりで付けると確認したメッセージなら、--allow-attribution で通す
# 2 行目が空行でないのは、タイトルが 2 行に渡ったか、タイトルの次の空行が抜けたとき。
# どちらも git は黙って受け付け、最初の段落を丸ごとタイトルにする (終了コード 0)。
#
# 終了ステータス:
#   64   stdin が端末 (ヒアドキュメントを渡し忘れた)・--expect に指紋が無い
#   65   メッセージの形が違う・attribution の行がある (上記)
#   66   確認の後に中身が変わった (--expect)
#   他   git commit の終了ステータス
set -u

expect=""
allow_attribution=0
args=()
while [ $# -gt 0 ]; do
  case "$1" in
    --expect)
      if [ $# -lt 2 ] || [ -z "$2" ] || [ "$2" = -- ]; then
        echo "commit.sh: --expect に指紋を渡すこと" >&2
        exit 64
      fi
      expect=$2
      shift 2
      ;;
    --allow-attribution)
      allow_attribution=1
      shift
      ;;
    --)
      args+=("$@")
      break
      ;;
    *)
      args+=("$1")
      shift
      ;;
  esac
done
set -- ${args[@]+"${args[@]}"}

if [ -t 0 ]; then
  echo "commit.sh: メッセージを stdin に渡すこと (ヒアドキュメント)" >&2
  exit 64
fi

if ! IFS= read -r title; then
  echo "commit.sh: メッセージが空" >&2
  exit 65
fi
if [[ $title != *[![:space:]]* ]]; then
  echo "commit.sh: 1 行目 (タイトル) が空" >&2
  exit 65
fi

# 1 行目だけで終わるメッセージは読めずに終わるが、sep は空のままなので通る
IFS= read -r sep
if [ -n "$sep" ]; then
  echo "commit.sh: 2 行目が空行でない (タイトルが 2 行か、タイトルの次の空行の抜け)" >&2
  printf '  1 行目: %s\n  2 行目: %s\n' "$title" "$sep" >&2
  exit 65
fi

# 末尾の改行まで元のまま渡すために、x を足してから外す ($(...) は末尾の改行を落とす)
body=$(cat; printf x)
body=${body%x}
if [ "$allow_attribution" = 0 ]; then
  found=$(printf '%s' "$body" | grep -iE '^[[:space:]]*(Co-Authored-By:.*@anthropic\.com|Claude-Session:)')
  if [ -n "$found" ]; then
    echo "commit.sh: 確認に無い attribution の行がある。何もコミットしていない" >&2
    printf '%s\n' "$found" | sed 's/^/  /' >&2
    echo "  外して流し直すこと。確認したメッセージにもともとある行なら --allow-attribution を付ける" >&2
    exit 65
  fi
fi

if [ -n "$expect" ]; then
  # git commit の引数から、コミットに入る範囲を fingerprint.sh の引数に直す
  scope=(--index)
  seen_sep=0
  paths=()
  for arg in "$@"; do
    if ((seen_sep)); then
      paths+=("$arg")
    elif [ "$arg" = -- ]; then
      seen_sep=1
    elif [ "$arg" = -a ] || [ "$arg" = --all ]; then
      scope=()
    fi
  done
  if ((seen_sep)); then
    scope=(${paths[@]+"${paths[@]}"})
  fi
  if ! actual=$("$(dirname "$0")/fingerprint.sh" --base "${expect%%:*}" ${scope[@]+"${scope[@]}"}); then
    echo "commit.sh: 指紋を取り直せなかった (何もコミットしていない)" >&2
    exit 66
  fi
  if [ "$actual" != "$expect" ]; then
    echo "commit.sh: 確認の後に、コミットに入る中身が変わった。何もコミットしていない" >&2
    echo "  状態を読み直し、メッセージを見直して、確認を出し直すこと" >&2
    exit 66
  fi
fi

printf '%s\n\n%s' "$title" "$body" | git commit -F - "$@"
