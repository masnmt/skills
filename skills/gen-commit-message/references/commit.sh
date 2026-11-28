#!/usr/bin/env bash
# メッセージの形を確かめてから git commit に渡す。「コミットの実行」から呼ばれる。
#
# 使い方:
#   commit.sh [git commit の引数...] <<'MSG'
#   （タイトル）
#
#   （変更詳細と特記事項）
#   MSG
#
# 引数はそのまま `git commit -F -` の後ろに付ける (-a, --amend, -- <パス> など)。
#
# 確かめること (どれかに当たれば git を呼ばず、何もコミットしない):
#   - 1 行目 (タイトル) に空白以外の文字がある
#   - 2 行目が空行である
# 2 行目が空行でないのは、タイトルが 2 行に渡ったか、タイトルの次の空行が抜けたとき。
# どちらも git は黙って受け付け、最初の段落を丸ごとタイトルにする (終了コード 0)。
#
# 終了ステータス:
#   64   stdin が端末 (ヒアドキュメントを渡し忘れた)
#   65   メッセージの形が違う (上記)
#   他   git commit の終了ステータス
set -u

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

{ printf '%s\n\n' "$title"; cat; } | git commit -F - "$@"
