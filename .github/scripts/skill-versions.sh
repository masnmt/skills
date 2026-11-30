#!/usr/bin/env bash
# スキルごとの版 (skills/<名前>/SKILL.md の metadata.version) を読み、CHANGELOG.md とタグに突き合わせる。
# ci.yml と release.yml から呼ぶ。手元でも同じに流せる。方針は CONTRIBUTING.md の「版」。
#
# 使い方:
#   skill-versions.sh list           <名前>\t<版> を 1 行ずつ出す
#   skill-versions.sh check          書式・CHANGELOG の節・タグとの比べを見る。指摘があれば 1
#   skill-versions.sh pending        まだタグの無い版を <名前>\t<版>\t<タグ> で出す (release.yml 用)
#   skill-versions.sh notes <名前>   CHANGELOG.md の今の版の節の本文を出す (Release の本文)
#
# 今いる git リポジトリの直下を見る。タグを読むので、CI では履歴とタグを全部取ってから流すこと
# (actions/checkout の fetch-depth: 0)。浅い clone では、タグが無いものとして通ってしまう。
#
# 版は引用符で囲んだ X.Y.Z だけを受ける。pre-release は使わない (並べ方が sort -V と食い違うため)。
# タグは <名前>-v<版>。check が見るのは、そのスキルのタグのうち X.Y.Z の形のものだけ。
#
# 終了ステータス:
#   0   指摘なし (list・pending・notes は成功)
#   1   指摘あり (check)・節が無い (notes)
#   2   使い方の誤り・git の外
set -u

die() { printf '%s\n' "$*" >&2; exit 2; }

top=$(git rev-parse --show-toplevel 2>/dev/null) || die "git のリポジトリの中で流すこと"
cd "$top" || exit 2

semver='^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$'

# $1: SKILL.md → frontmatter の中身 (区切りの --- を除く)。閉じが無ければ何も出さない
frontmatter() {
  awk 'NR == 1 { if ($0 != "---") exit; next } /^---$/ { ok = 1; exit } { buf = buf $0 "\n" }
       END { if (ok) printf "%s", buf }' "$1"
}

# $1: frontmatter → トップレベルのキーの値 ($2) をそのまま
top_key() { printf '%s' "$1" | sed -n "s/^$2:[[:space:]]*//p" | head -1; }

# $1: frontmatter → metadata.version の値をそのまま (引用符も残す)
meta_version() {
  printf '%s' "$1" | awk '/^metadata:/ { m = 1; next } m && /^[^[:space:]#]/ { m = 0 }
    m && /^[[:space:]]+version:/ { sub(/^[[:space:]]+version:[[:space:]]*/, ""); print; exit }'
}

# $1: 名前 → そのスキルのタグの版 (X.Y.Z の形のもの) の最大。無ければ空
latest_tag_version() {
  git tag -l "$1-v*" | sed "s/^$1-v//" | grep -E "$semver" | sort -V | tail -1
}

skills=()
for f in skills/*/SKILL.md; do
  [ -f "$f" ] && skills+=("$(basename "$(dirname "$f")")")
done

# $1: 名前 → 版 (引用符を外したもの)。読めなければ空
version_of() {
  local v
  v=$(meta_version "$(frontmatter "skills/$1/SKILL.md")")
  v=${v#\"}; v=${v%\"}
  printf '%s' "$v"
}

cmd=${1:-}
case $cmd in
  list)
    for s in "${skills[@]}"; do printf '%s\t%s\n' "$s" "$(version_of "$s")"; done
    ;;

  check)
    fail=0
    bad() { printf '  ✗ %s: %s\n' "$s" "$*"; fail=1; this=1; }
    [ "${#skills[@]}" -gt 0 ] || { echo "  ✗ skills/*/SKILL.md が 1 つも無い"; exit 1; }
    for s in "${skills[@]}"; do
      this=0
      f=skills/$s/SKILL.md
      fm=$(frontmatter "$f")
      if [ -z "$fm" ]; then bad "$f の frontmatter が読めない (1 行目と閉じの ---)"; continue; fi

      # name はディレクトリ名と揃える。違うと /<name> と npx skills add の --skill がずれる
      nm=$(top_key "$fm" name)
      [ "$nm" = "$s" ] || bad "name がディレクトリ名と違う ($nm)"
      [ -n "$(top_key "$fm" description)" ] || bad "description が無い"

      raw=$(meta_version "$fm")
      v=${raw#\"}; v=${v%\"}
      if [ -z "$raw" ]; then bad "metadata.version が無い"; continue; fi
      if [ "$raw" != "\"$v\"" ] || ! [[ $v =~ $semver ]]; then
        bad "metadata.version が引用符つきの X.Y.Z でない ($raw)"; continue
      fi

      # CHANGELOG.md の最初の節が今の版であること (版を上げたら節を足す)
      cl=skills/$s/CHANGELOG.md
      if [ ! -f "$cl" ]; then
        bad "$cl が無い"
      else
        first=$(grep -m1 '^## ' "$cl")
        printf '%s\n' "$first" | grep -Eq "^## ${v//./\\.} \([0-9]{4}-[0-9]{2}-[0-9]{2}\)$" ||
          bad "$cl の最初の節が「## $v (YYYY-MM-DD)」でない (${first:-節が無い})"
      fi

      # タグとの比べ。比べる先は、そのスキルの最新のタグ (直前のコミットではない)
      tag=$s-v$v
      latest=$(latest_tag_version "$s")
      if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
        if [ "$latest" != "$v" ]; then
          bad "版 $v は最新のタグ $s-v$latest より古い"
        elif ! git diff --quiet "$tag" HEAD -- "skills/$s/"; then
          bad "skills/$s/ が $tag から変わっているのに、版が $v のまま (metadata.version を上げ、CHANGELOG.md に節を足す)"
        fi
      elif [ -n "$latest" ] && [ "$(printf '%s\n%s\n' "$latest" "$v" | sort -V | tail -1)" != "$v" ]; then
        bad "版 $v が最新のタグ $s-v$latest より新しくない"
      fi
      [ "$this" -eq 0 ] && printf '  %s %s%s\n' "$s" "$v" "$(git rev-parse -q --verify "refs/tags/$tag" >/dev/null && echo ' (タグあり)' || echo ' (未発行)')"
    done
    exit "$fail"
    ;;

  pending)
    for s in "${skills[@]}"; do
      v=$(version_of "$s")
      [[ $v =~ $semver ]] || die "skills/$s/SKILL.md の metadata.version が読めない。先に check を流すこと"
      git rev-parse -q --verify "refs/tags/$s-v$v" >/dev/null || printf '%s\t%s\t%s\n' "$s" "$v" "$s-v$v"
    done
    ;;

  notes)
    s=${2:-}
    if [ -z "$s" ] || [ ! -f "skills/$s/SKILL.md" ]; then die "使い方: skill-versions.sh notes <名前>"; fi
    v=$(version_of "$s")
    # 今の版の見出しの次の行から、次の ## の前まで。前後の空行は落とす
    out=$(awk -v h="## $v " 'index($0, h) == 1 { on = 1; next } on && /^## / { exit }
      on { line[++n] = $0; if ($0 != "") { if (!first) first = n; last = n } }
      END { for (i = first; first && i <= last; i++) print line[i] }' "skills/$s/CHANGELOG.md" 2>/dev/null)
    [ -n "$out" ] || { printf 'skills/%s/CHANGELOG.md に「## %s」の節が無いか、中身が空\n' "$s" "$v" >&2; exit 1; }
    printf '%s\n' "$out"
    ;;

  *)
    die "使い方: skill-versions.sh list | check | pending | notes <名前>"
    ;;
esac
