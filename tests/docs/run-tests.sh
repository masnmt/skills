#!/usr/bin/env bash
# ドキュメント (docs/) の日本語と英語が揃っているかを見る。
# 日本語のページは docs/<節>/<ページ>.md、英語のページは docs/en/<節>/<ページ>.md に置く
# (VitePress の locales。日本語が root、英語が /en/)。
#
# 日本語が正で、英語はそこから訳す (利用者の決定)。見るのは 2 つ。訳の中身のずれは見られないので、
# CONTRIBUTING.md の決まり (日本語を直したら同じ PR で英語も直す) で守る。
#   1. ページが 1 対 1 であること (片方にしか無いページが無い)
#   2. 日本語のページの外から訳したページ (環境変数の契約) の元が、訳したときから変わっていないこと
# ナビとサイドバーは config.mts の 1 つの表から両方の言語のものを作るので、行き先はずれない
set -u
cd "$(dirname "$0")/../.." || exit 1

pass=0; fail=0
ok() { printf '  ok %s\n' "$1"; pass=$((pass+1)); }
ng() { printf '  NG %s\n' "$1"; [ -z "${2:-}" ] || printf '%s\n' "$2" | sed 's/^/       | /'; fail=$((fail+1)); }

# 1. ページ。.gitignore に従うので node_modules や build の出力は拾わない。未追跡の新しいページは拾う
ja=$(git -C docs ls-files -co --exclude-standard -- '*.md' ':!en/' | LC_ALL=C sort)
en=$(git -C docs/en ls-files -co --exclude-standard -- '*.md' 2>/dev/null | LC_ALL=C sort)
[ -n "$ja" ] || { echo "  NG 日本語のページが見つからない"; exit 1; }
only_ja=$(LC_ALL=C comm -23 <(printf '%s\n' "$ja") <(printf '%s\n' "$en"))
only_en=$(LC_ALL=C comm -13 <(printf '%s\n' "$ja") <(printf '%s\n' "$en"))
if [ -z "$only_ja" ]; then ok "日本語のページに英語のページがある"; else ng "英語のページが無い (docs/en/ に足す)" "$only_ja"; fi
if [ -z "$only_en" ]; then ok "英語のページに日本語のページがある"; else ng "日本語のページが無い" "$only_en"; fi

# 2. 訳した元のハッシュ。英語のページが日本語のページ以外 (スキルの資産など) から訳したものなら、
# <!-- source: <元のパス> <git hash-object> --> を書いておく。元が変わったら訳を直してハッシュも直す。
# 元はスキルの PR で変わるので、ドキュメントを見ない変更でも、ここで気付ける
sources=$(grep -rhoE '<!-- source: [^ ]+ [0-9a-f]{40} -->' docs/en 2>/dev/null)
if [ -z "$sources" ]; then
  ok "訳した元のハッシュ (対象なし)"
else
  stale=""
  while read -r _ _ path hash _; do
    if [ ! -f "$path" ]; then
      stale+="$path (元が無い)"$'\n'
      continue
    fi
    now=$(git hash-object "$path")
    if [ "$now" != "$hash" ]; then
      stale+="$path (元が変わった。英語のページの訳を直し、ハッシュを $now にする)"$'\n'
    fi
  done <<<"$sources"
  if [ -z "$stale" ]; then ok "訳した元のハッシュが今の元と同じ"; else ng "訳した元が変わっている" "${stale%$'\n'}"; fi
fi

echo
echo "通った $pass / 通らない $fail"
[ "$fail" -eq 0 ]
