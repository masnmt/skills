#!/usr/bin/env bash
# ドキュメント (docs/) の日本語と英語が揃っているかを見る。
# 日本語のページは docs/<節>/<ページ>.md、英語のページは docs/en/<節>/<ページ>.md に置く
# (VitePress の locales。日本語が root、英語が /en/)。
#
# 日本語が正で、英語はそこから訳す (利用者の決定)。見るのは 2 つ。訳の中身のずれは見られないので、
# CONTRIBUTING.md の決まり (日本語を直したら同じ PR で英語も直す) で守る。
#   1. ページが 1 対 1 であること (片方にしか無いページが無い)
#   2. 日本語のページがドキュメントの外から取り込んだもの (環境変数の契約) を、英語のページが
#      今の元から訳していること
# ナビとサイドバーは config.mts の 1 つの表から両方の言語のものを作り、表とページのファイルが
# 合わなければ build が止まるので、ここでは見ない
#
# **利用者の git の設定を読まない** (GIT_CONFIG_GLOBAL=/dev/null・GIT_CONFIG_NOSYSTEM=1)。
# グローバルの gitignore や core.autocrlf で、手元と CI の結果が食い違わないようにする
set -u
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
cd "$(dirname "$0")/../.." || exit 1

pass=0; fail=0
ok() { printf '  ok %s\n' "$1"; pass=$((pass+1)); }
ng() { printf '  NG %s\n' "$1"; [ -z "${2:-}" ] || printf '%s\n' "$2" | sed 's/^/       | /'; fail=$((fail+1)); }

# 1. ページ。.gitignore に従うので node_modules や build の出力は拾わない。未追跡の新しいページは拾う。
# 衝突を解決している途中は同じパスが段ごとに出るので、sort -u でまとめる
ja=$(git -C docs ls-files -co --exclude-standard -- '*.md' ':!en/' | LC_ALL=C sort -u)
en=$(git -C docs/en ls-files -co --exclude-standard -- '*.md' 2>/dev/null | LC_ALL=C sort -u)
[ -n "$ja" ] || { echo "  NG 日本語のページが見つからない"; exit 1; }
only_ja=$(LC_ALL=C comm -23 <(printf '%s\n' "$ja") <(printf '%s\n' "$en"))
only_en=$(LC_ALL=C comm -13 <(printf '%s\n' "$ja") <(printf '%s\n' "$en"))
if [ -z "$only_ja" ]; then ok "日本語のページに英語のページがある"; else ng "英語のページが無い (docs/en/ に足す)" "$only_ja"; fi
if [ -z "$only_en" ]; then ok "英語のページに日本語のページがある"; else ng "日本語のページが無い" "$only_en"; fi

# 2. 訳した元。日本語のページがドキュメントの外のファイル (スキルの資産など) を <!--@include: …--> で取り込んでいたら、
# 英語のページはそれを訳して書き、<!-- source: <元のパス> <git hash-object> --> で元のハッシュを持たせる。
# 元が変わったら訳を直してハッシュも直す。元はスキルの PR で変わるので、ドキュメントを見ない変更でも、ここで気付ける
mark_re='<!-- source: [^ ]+ [0-9a-f]{40} -->'
# 要る印 (英語のページ 元のパス)。印の要るページは日本語の側から決めるので、印を消すと落ちる
need=$(
  while IFS= read -r page; do
    grep -oE '<!--@include: *[^ ]+ *-->' "docs/$page" | sed -E 's/^<!--@include: *//; s/ *-->$//; s/[{#].*$//' |
      while IFS= read -r inc; do
        src=$(realpath -m --relative-to=. "docs/$(dirname "$page")/$inc")
        case $src in docs/*) ;; *) printf 'en/%s %s\n' "$page" "$src" ;; esac
      done
  done <<<"$ja" | LC_ALL=C sort -u
)
marks=$(cd docs && grep -roE "$mark_re" en 2>/dev/null)
have=$(printf '%s\n' "$marks" | sed -nE 's/^([^:]+):<!-- source: ([^ ]+) [0-9a-f]{40} -->$/\1 \2/p' | LC_ALL=C sort -u)
missing=$(LC_ALL=C comm -23 <(printf '%s\n' "$need") <(printf '%s\n' "$have") | sed -E '/^$/d; s/^([^ ]+) (.*)$/docs\/\1 に \2 の印が無い/')
# 形の崩れた印 (ハッシュが短い・行を折った) は上の照合から黙って抜けるので、別に拾う
broken=$(grep -rnE '<!--[[:space:]]*source:' docs/en 2>/dev/null | grep -vE "$mark_re")
if [ -z "$missing$broken" ]; then
  ok "訳した元の印が、取り込んでいるページの英語の側にある"
else
  ng "訳した元の印が無いか、形が崩れている (<!-- source: <元のパス> <40 桁のハッシュ> --> を 1 行で書く)" "$(printf '%s\n' "$missing" "$broken" | sed '/^$/d')"
fi

stale=""
while read -r _ _ path hash _; do
  [ -n "${path:-}" ] || continue
  if [ ! -f "$path" ]; then
    stale+="$path (元が無い)"$'\n'
    continue
  fi
  now=$(git hash-object "$path")
  if [ "$now" != "$hash" ]; then
    stale+="$path (元が変わった。英語のページの訳を直し、ハッシュを $now にする)"$'\n'
  fi
done < <(printf '%s\n' "$marks" | sed 's/^[^:]*://')
if [ -z "$stale" ]; then ok "訳した元のハッシュが今の元と同じ"; else ng "訳した元が変わっている" "${stale%$'\n'}"; fi

echo
echo "通った $pass / 通らない $fail"
[ "$fail" -eq 0 ]
