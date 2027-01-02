#!/usr/bin/env bash
#
# 11 役の定義・全体図 (workflow-map)・run-agent-graph を、対象リポジトリの .claude/ に展開・更新する。
# setup-agent-graph スキルの SKILL.md から呼ぶ。
#
# usage: deploy.sh <リポジトリのルート>
#
# 出力は英語。読むのは Claude で、利用者には会話の言語で伝える (SKILL.md)。
#
# 初回は置く。同じ名前のものが 1 つでもあれば、何も置かずに止める。
# 途中で止まったときは、もう一度流せば続きから置ける (雛形と同じ中身のものは、自分が置いたものとして扱う)。
# 展開済みなら上書きせず、新しい雛形を run-agent-graph/_version-<版>/ に置く
# (展開先はリポジトリごとに直されている。取り込みは UPDATE.md に従って Claude が行う)。
# 雛形を変えたら template/CHANGELOG.md の決まりで版を上げること。
#
# 雛形の SKILL.md は SKILL.md.template の名前で持つ。SKILL.md のままだと、skills CLI が配布元のリポジトリから
# 単独のスキルとして見つけ、`npx skills add … --skill run-agent-graph` で雛形のまま利用者のホームに入る。
# _version-<版>/ の中でも .template のままにする (展開先の agent に、新旧 2 つの SKILL.md を見せないため)。
#
# 終了ステータス:
#   0   展開した / 新しい版を置いた / 同じ版で何もしなかった
#   1   雛形の欠落・名前の衝突・版の矛盾で中止した
#   64  引数の誤り
#
# macOS 標準の bash 3.2 と BSD のコマンドで動くように書く。
set -eu

if [ $# -ne 1 ]; then
  echo "usage: $0 <repository root>" >&2
  exit 64
fi
if [ ! -d "$1" ]; then
  echo "Not a directory: $1" >&2
  exit 64
fi
# .claude/ はリポジトリのルートに置く。サブディレクトリでは、ルートで起動したときに読まれない
top=$(git -C "$1" rev-parse --show-toplevel 2>/dev/null) || {
  echo "Not a git repository: $1" >&2
  exit 64
}
target=$(cd "$1" && pwd -P)
if [ "$target" != "$(cd "$top" && pwd -P)" ]; then
  echo "Not the repository's root: $1 (the root is $top)" >&2
  exit 64
fi

template="$(cd "$(dirname "$0")/.." && pwd)/template"
roles="spec-researcher impact-researcher designer spec-security implementer verifier
system-security integrator data-manager system-connector ui-checker"
# 展開先に置くファイル (雛形の中のパス)
placed="$(for r in $roles; do echo "agents/$r.md"; done)
workflow-map/SKILL.md.template
run-agent-graph/SKILL.md.template
run-agent-graph/VERSION
run-agent-graph/ADAPTATIONS.md
run-agent-graph/references/orchestrator.md
run-agent-graph/references/snapshot.sh
run-agent-graph/references/self-feedback.md
run-agent-graph/references/feedback-check.sh
run-agent-graph/references/notes-template/ja.md
run-agent-graph/references/notes-template/en.md"
for f in $placed CHANGELOG.md UPDATE.md; do
  if [ ! -f "$template/$f" ]; then
    echo "The template lacks a file: $template/$f" >&2
    exit 1
  fi
done

agents="$target/.claude/agents"
skills="$target/.claude/skills"
run="$skills/run-agent-graph"
# 改行や空白を除いて読む。core.autocrlf の clone では VERSION の末尾に CR が付き、同じ版が違って見える
read_ver() { tr -d '[:space:]' < "$1"; }
new_ver=$(read_ver "$template/run-agent-graph/VERSION")

# ---- 展開済み → 更新の判定 -------------------------------------------------

if [ -e "$run" ]; then
  if [ ! -f "$run/VERSION" ]; then
    echo "$run exists but has no VERSION. Check whether this skill deployed it; nothing was placed" >&2
    exit 1
  fi
  cur_ver=$(read_ver "$run/VERSION")

  if [ "$cur_ver" = "$new_ver" ]; then
    echo "Same version ($cur_ver); nothing to do"
    for d in "$run"/_version-*/; do
      [ -d "$d" ] || continue
      echo "But an update is still waiting: $d"
    done
    for f in $placed; do
      case "$f" in
        agents/*) p=".claude/$f" ;;
        *) p=".claude/skills/${f%.template}" ;;
      esac
      [ -f "$target/$p" ] || echo "Missing: $p"
    done
    exit 0
  fi

  newest=$(printf '%s\n%s\n' "$cur_ver" "$new_ver" | sort -t. -k1,1n -k2,2n -k3,3n | tail -n 1)
  if [ "$newest" = "$cur_ver" ]; then
    echo "The deployed version ($cur_ver) is newer than the template ($new_ver). setup-agent-graph is out of date; update it with npx skills update setup-agent-graph -g, then run this again" >&2
    exit 1
  fi

  # 前回の置き残しは積み上げず差し替える (取り込みの根拠は CHANGELOG に全部ある)
  inbox="$run/_version-$new_ver"
  rm -rf "$run"/_version-*
  mkdir "$inbox"
  cp -R "$template/." "$inbox/"
  echo "Placed the new version ($cur_ver -> $new_ver): $inbox"
  echo "The deployed files were not overwritten (to keep the repository's own changes)."
  echo "Next: take it in by following .claude/skills/run-agent-graph/_version-$new_ver/UPDATE.md."
  exit 0
fi

# ---- 初回の展開 -------------------------------------------------------------

found=""
add_found() { found="$found
  $1"; }

# 中身のあるフォルダが既にあり、雛形と同じものでなければ衝突
map="$skills/workflow-map"
if [ -n "$(ls -A "$map" 2>/dev/null)" ] && ! cmp -s "$template/workflow-map/SKILL.md.template" "$map/SKILL.md"; then
  add_found ".claude/skills/workflow-map"
fi

# agent の frontmatter の name を出す。本文の「name:」は見ない。引用符・末尾のコメント・CR は除く
agent_name() {
  awk '{ sub(/\r$/, "") }
    NR == 1 { if ($0 != "---") exit; next }
    $0 == "---" { exit }
    /^name:[ \t]/ {
      sub(/^name:[ \t]+/, ""); sub(/[ \t]+#.*$/, ""); sub(/[ \t]+$/, "")
      gsub(/^["\047]|["\047]$/, ""); print; exit
    }' "$1"
}
for r in $roles; do
  f="$agents/$r.md"
  if [ -e "$f" ] && ! cmp -s "$template/agents/$r.md" "$f"; then add_found ".claude/agents/$r.md"; fi
done
# agent はファイル名ではなく name で見分けられる。別の名前のファイル・下のフォルダ・symlink の先も見る
if [ -d "$agents" ]; then
  while IFS= read -r f; do
    if [ -z "$f" ]; then continue; fi
    name=$(agent_name "$f")
    for r in $roles; do
      if [ "$name" = "$r" ] && [ "$f" != "$agents/$r.md" ]; then add_found "${f#"$target"/} (name: $r)"; fi
    done
  done <<FILES
$(find -L "$agents" -type f -name '*.md' 2>/dev/null || true)
FILES
fi
if [ -n "$found" ]; then
  echo "Something with the same name already exists, so nothing was placed:$found" >&2
  exit 1
fi

# 全部を別の場所に揃えてから、1 つずつ移す。写す途中で止まっても、書きかけのファイルが展開先に残らない。
# run-agent-graph を最後に移す。その有無で展開済みかを見るので、先に置くと、途中で止まったものが展開済みに見える。
# 揃える場所は .claude/ の直下。.claude/skills/ の下だと、止まったときにスキルとして読まれる
stage="$target/.claude/.run-agent-graph.tmp"
rm -rf "$stage"
mkdir -p "$stage" "$agents" "$map"
trap 'rm -rf "$stage"' EXIT
cp -R "$template/agents" "$template/workflow-map" "$template/run-agent-graph" "$stage/"
mv "$stage/run-agent-graph/SKILL.md.template" "$stage/run-agent-graph/SKILL.md"
sed -e "s/@GENERATED_DATE@/$(date +%Y-%m-%d)/" -e "s/@GENERATED_VERSION@/$new_ver/" \
  "$template/run-agent-graph/ADAPTATIONS.md" > "$stage/run-agent-graph/ADAPTATIONS.md"
for r in $roles; do mv "$stage/agents/$r.md" "$agents/$r.md"; done
mv "$stage/workflow-map/SKILL.md.template" "$map/SKILL.md"
mv "$stage/run-agent-graph" "$run"

echo "Deployed (version $new_ver): $target/.claude/"
# どちらか 1 つでも無視されていれば 0 (-q は、パスが 1 つのときしか使えない)
if git -C "$target" check-ignore .claude/agents/verifier.md .claude/skills/run-agent-graph/SKILL.md >/dev/null; then
  echo "Note: .claude/ is ignored by git here (.gitignore or similar), so the placed files will not be shared with the team"
fi
echo "Next: check the placed files against CLAUDE.md and the existing .claude/, as the skill's \"Adapt\" section says."
