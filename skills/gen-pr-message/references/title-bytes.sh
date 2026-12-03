#!/usr/bin/env bash
# タイトルの UTF-8 バイト数を測る。gen-pr-message の Step 2 から呼ばれる。
#
# 使い方: タイトルを stdin で渡す。**引数やシェルの文字列に埋めないこと。**
#
#   "<スキルのディレクトリ>/references/title-bytes.sh" <<'EOF'
#   feat: `--base` に origin/ を含めない
#   EOF
#
# stdin にするのは、タイトルにバッククォートや ' が入るのが普通にあるため。
# シェルに埋めると (1) バッククォートがコマンド置換として実行され
# (2) 二重引用符だとバイト数が実際より小さく出る (39 バイトが 38 と出た実測)。
# 小さく出ると 72 バイト超過が検査を素通りする。
#
# stdout:
#   bytes=<n>
#
# 終了ステータス:
#   0  72 バイト以内
#   1  72 バイトを超えている → references/title-length.md
#  64  stdin が空
#
# 72 は GitHub の仕様。超えた分は本文の先頭に挿入される。create-pr.sh も同じ値を
# 持っているが、外から強制される定数なので動かない。
set -eu

readonly LIMIT=72

# 1 行目だけを見る。末尾の改行は数えない
title="$(head -n 1)"
if [ -z "$title" ]; then
  echo "stdin が空" >&2
  exit 64
fi

# BSD の wc (macOS) は数の前に空白を付ける。算術展開で数だけにする
bytes=$(( $(printf '%s' "$title" | wc -c) ))
echo "bytes=$bytes"
[ "$bytes" -le "$LIMIT" ]
