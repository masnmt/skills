#!/usr/bin/env bash
# setup-agent-graph の展開スクリプト (references/deploy.sh) と、展開する雛形 (template/) のテスト。
#
# 使い方:
#   tests/setup-agent-graph/run-tests.sh
#
# どこから呼んでもよい (スクリプトの位置を基準にする)。
#
# 終了ステータス:
#   0   全部通った
#   1   通らない項目がある
#
# 見るのは 3 つ。
#   - 雛形の中の食い違い。役の一覧は deploy.sh・agents/・全体図・呼び出し元の決まりの 4 か所にあり、
#     1 か所だけ直すと、役が足りないまま展開されるか、起動されない役ができる (ここでは agents/ のファイルを元に比べる)。
#     frontmatter (役に全体図が読み込まれる条件など)・確認項目の数・指示が英語のままかも見る
#   - 使い捨てのリポジトリで流したときの、置かれたもの・終了ステータス・出力の要所。
#     初回・同じ版・更新・版の矛盾・名前の衝突・途中で止まった後のやり直し・引数の誤り
#   - 展開した snapshot.sh。役がいつ何を変えたかは、これで取った 2 つを比べて見る
# 見ないもの: 11 役と呼び出し元の振る舞い (Claude が動くところ)。
#
# **利用者の git の設定を読まない** (GIT_CONFIG_GLOBAL=/dev/null・GIT_CONFIG_NOSYSTEM=1)。
# グローバルの gitignore に .claude/ があると、無視されているという注意が出て結果が変わる。
set -u

cd "$(dirname "$0")" || exit 1
SKILL=$(cd ../../skills/setup-agent-graph && pwd)
DEPLOY=$SKILL/references/deploy.sh
T=$SKILL/template
VER=$(cat "$T/run-agent-graph/VERSION")
M=$T/workflow-map/SKILL.md.template
R=$T/run-agent-graph/SKILL.md.template
ROLES=()
for f in "$T"/agents/*.md; do ROLES+=("$(basename "$f" .md)"); done

export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

pass=0; fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp" || exit 1

# $1: 項目名, 残り: 通れば 0 を返すコマンド。通らなければ、直前の出力 (out) も 1 回だけ見せる
shown=''
check() {
  local name=$1
  shift
  if "$@" >/dev/null 2>&1; then
    pass=$((pass+1))
  else
    printf '  NG %s\n' "$name"
    fail=$((fail+1))
    if [ -f out ] && [ "$(cksum < out)" != "$shown" ]; then
      shown=$(cksum < out)
      sed 's/^/       | /' out | head -n 20
    fi
  fi
}
not() { ! "$@"; }
deploy() { "$DEPLOY" "$@" > out 2>&1; rc=$?; }
out_has() { grep -qF -- "$1" out; }
# ファイルの frontmatter だけを出す。コメントの行 (#) は除く
fm() { awk 'NR==1 { next } /^---$/ { exit } !/^#/' "$1"; }
fm_has() { fm "$1" | grep -qxF -- "$2"; }
# frontmatter にキーがあるか
fm_key() { fm "$1" | grep -qE "^$2:"; }
# 日本語 (かな・漢字) を含まないか。UTF-8 の 1 バイト目 (e3〜e9) で見る。… や → (e2) は英語の文でも使う。
# grep -P は macOS の grep に無く、エラーが「含まない」に化ける
no_japanese() { [ -s "$1" ] && ! LC_ALL=C grep -q $'[\xe3-\xe9]' "$1"; }
newrepo() { git init -q "$1" && git -C "$1" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m init; }

echo "雛形"
# SKILL.md の名前だと、skills CLI に単独のスキルとして見つかる (deploy.sh の冒頭)
check "雛形に SKILL.md が無い" test -z "$(find "$T" -name SKILL.md)"
# 全体図の役割の表は「| `名前` | 工程 | …」。日本語の言葉の表の行は「 / 」で並ぶので当たらない
# shellcheck disable=SC2016
check "全体図の役割の表と agents/ の役が同じ" test \
  "$(sed -nE 's/^\| `([a-z-]+)` \|.*/\1/p' "$M" | LC_ALL=C sort)" = "$(printf '%s\n' "${ROLES[@]}" | LC_ALL=C sort)"
for r in "${ROLES[@]}"; do
  a=$T/agents/$r.md
  check "$r: name がファイル名と同じ" fm_has "$a" "name: $r"
  check "$r: description がある" fm_key "$a" description
  check "$r: 起動時に全体図を読み込む" fm_has "$a" "  - workflow-map"
  check "$r: model と effort を書いていない" not fm_key "$a" '(model|effort)'
  check "$r: ほかの役を起動する道具を持たない" not grep -qE '^tools:.*[ ,](Agent|Task)([ ,(]|$)' "$a"
  check "$r: 指示が英語" no_japanese "$a"
  # 「All 12 items」の数。項目を足したときに直し忘れると、役が 1 つ残したまま終わったと報告しうる
  n=$(grep -oE 'All [0-9]+ items' "$a" | tr -cd '0-9')
  if [ -n "$n" ]; then
    check "$r: 確認項目の数が文の数と同じ" test "$n" -eq \
      "$(awk '/^## /{ on = /^## Items to check/ } on && /^[0-9]+\. /' "$a" | wc -l)"
  fi
  check "$r: 呼び出し元の決まりに出てくる" grep -qF "\`$r\`" "$T/run-agent-graph/references/orchestrator.md"
done
# disable-model-invocation があると、agent の skills 欄から読み込めなくなる
check "全体図に disable-model-invocation が無い" not fm_key "$M" disable-model-invocation
check "全体図は / の補完に出さない" fm_has "$M" "user-invocable: false"
check "run-agent-graph は利用者が呼んだときだけ動く" fm_has "$R" "disable-model-invocation: true"
check "run-agent-graph に model と effort が無い" not fm_key "$R" '(model|effort)'
for f in run-agent-graph/references/orchestrator.md run-agent-graph/references/notes-template/en.md UPDATE.md; do
  check "指示が英語: $f" no_japanese "$T/$f"
done
# 指示が挙げる references/ のファイルが雛形にあるか (展開先のパスと ${CLAUDE_SKILL_DIR} の形の両方)
while IFS= read -r p; do
  check "指示が挙げるファイルがある: $p" test -f "$T/run-agent-graph/$p"
done < <(grep -rhoE 'references/[a-z-]+(/[a-z-]+)?\.(sh|md)' "$R" "$T/run-agent-graph/references" "$T/agents" | sort -u)
# どちらも、見本を流したときに飛ばされた決まり。手順の中から外すと、また読まれなくなる
# shellcheck disable=SC2016
check "依頼が空かを見る前に、途中の機能を探す" test \
  "$(grep -n -m1 -F 'Look for `.agent-work/`' "$R" | cut -d: -f1)" -lt "$(grep -n -m1 -F 'the request is empty and' "$R" | cut -d: -f1)"
check "調査から次へ進む条件に、分割を見ることが入っている" grep -qE '^\| Research \|.*Splitting a large feature' \
  "$T/run-agent-graph/references/orchestrator.md"
check "雛形の変更記録の最初の節が今の版" test "$(grep -m1 -oE '^## [0-9]+\.[0-9]+\.[0-9]+' "$T/CHANGELOG.md")" = "## $VER"

echo "初回の展開"
newrepo A
deploy A
check "初回は 0" test "$rc" = 0
check "版を出す" out_has "Deployed (version $VER)"
check "無視されていなければ注意を出さない" not out_has "Note:"
check "置いた役が雛形と同じ" diff -r "$T/agents" A/.claude/agents
check "全体図を SKILL.md の名前で置く" cmp -s "$M" A/.claude/skills/workflow-map/SKILL.md
RUN=A/.claude/skills/run-agent-graph
check "run-agent-graph を SKILL.md の名前で置く" cmp -s "$R" "$RUN/SKILL.md"
check ".template が残らない" test -z "$(find A/.claude -name '*.template')"
check "references/ が雛形と同じ" diff -r "$T/run-agent-graph/references" "$RUN/references"
check "展開の記録に日付と版が入る" grep -qF "$(date +%Y-%m-%d): deployed from the template of setup-agent-graph, version $VER." "$RUN/ADAPTATIONS.md"
check "埋め残しが無い" not grep -rqE '@[A-Z_]+@' A/.claude
check "雛形の変更記録と更新手順は置かない" test ! -e "$RUN/UPDATE.md" -a ! -e "$RUN/CHANGELOG.md"

echo "同じ版"
echo '手入れ' >> A/.claude/agents/verifier.md
deploy A
check "同じ版は 0" test "$rc" = 0
check "同じ版と伝える" out_has "Same version ($VER)"
check "手入れを消さない" grep -qx '手入れ' A/.claude/agents/verifier.md
check "足りないものが無ければ何も足さない" test "$(wc -l < out)" -eq 1
rm A/.claude/agents/ui-checker.md A/.claude/skills/workflow-map/SKILL.md "$RUN/SKILL.md" "$RUN/references/orchestrator.md"
mkdir "$RUN/_version-9.9.9"
deploy A
check "消えた役を伝える" out_has "Missing: .claude/agents/ui-checker.md"
check "消えた全体図を伝える" out_has "Missing: .claude/skills/workflow-map/SKILL.md"
check "消えた run-agent-graph の中身を伝える" out_has "Missing: .claude/skills/run-agent-graph/SKILL.md"
check "消えた references/ を伝える" out_has "Missing: .claude/skills/run-agent-graph/references/orchestrator.md"
check "消えたものを勝手に置き直さない" test ! -e A/.claude/agents/ui-checker.md
check "取り込んでいない更新を伝える" out_has "an update is still waiting"

# core.autocrlf の clone では VERSION の末尾に CR が付く
printf '%s\r\n' "$VER" > "$RUN/VERSION"
deploy A
check "VERSION が CRLF でも同じ版" out_has "Same version ($VER)"

echo "更新"
echo 1.0.0 > "$RUN/VERSION"
deploy A
check "更新は 0" test "$rc" = 0
check "前の版と新しい版を出す" out_has "Placed the new version (1.0.0 -> $VER)"
check "受け箱が雛形と同じ" diff -r "$T" "$RUN/_version-$VER"
check "前の受け箱は残さない" test ! -e "$RUN/_version-9.9.9"
check "展開先の VERSION は変えない" grep -qx 1.0.0 "$RUN/VERSION"
check "更新でも手入れを消さない" grep -qx '手入れ' A/.claude/agents/verifier.md
# 文字の順で比べると 1.10.0 が 1.2.0 より古く見える
echo 1.10.0 > "$RUN/VERSION"
deploy A
check "展開先のほうが新しければ 1" test "$rc" = 1
check "スキルの更新を案内する" out_has "npx skills update setup-agent-graph -g"
rm "$RUN/VERSION"
deploy A
check "VERSION の無い run-agent-graph は 1" test "$rc" = 1

echo "名前の衝突"
newrepo B
mkdir -p B/.claude/agents/team
printf -- '---\nname: mine\n---\n' > B/.claude/agents/designer.md
printf -- '---\nname: "verifier"\n---\n' > B/.claude/agents/team/qa.md
printf -- '---\nname: verifier-lite\n---\n' > B/.claude/agents/other.md
printf -- '---\nname: integrator # our role\n---\n' > B/.claude/agents/comment.md
printf -- '---\nname: reviewer\n---\nexample:\nname: implementer\n' > B/.claude/agents/body.md
printf -- '---\ndescription: no name\n---\nname: implementer\n' > B/.claude/agents/noname.md
printf -- '---\nname: ui-checker\n---\n' > shared.md
ln -s "$PWD/shared.md" B/.claude/agents/link.md
deploy B
check "衝突は 1" test "$rc" = 1
check "同じファイル名を伝える" out_has ".claude/agents/designer.md"
check "ファイル名が違っても、同じ name を伝える" out_has ".claude/agents/team/qa.md (name: verifier)"
check "name の後ろにコメントがあっても伝える" out_has ".claude/agents/comment.md (name: integrator)"
check "symlink の先の name も伝える" out_has ".claude/agents/link.md (name: ui-checker)"
check "本文の name: は挙げない" not out_has "body.md"
check "frontmatter に name が無ければ、本文の name: も挙げない" not out_has "noname.md"
check "名前の一部が同じだけのものは挙げない" not out_has "other.md"
check "衝突したら何も置かない" test ! -e B/.claude/skills -a ! -e B/.claude/agents/verifier.md
newrepo C
mkdir -p C/.claude/skills/workflow-map
echo other > C/.claude/skills/workflow-map/SKILL.md
deploy C
check "同じ名前のスキルがあれば 1" test "$rc" = 1
check "同じ名前のスキルを伝える" out_has ".claude/skills/workflow-map"
check "同じ名前のスキルがあれば何も置かない" test ! -e C/.claude/agents

echo "途中で止まった後のやり直し"
newrepo F
mkdir -p F/.claude/agents F/.claude/skills/workflow-map F/.claude/.run-agent-graph.tmp
cp "$T/agents/designer.md" F/.claude/agents/
deploy F
check "雛形と同じものだけなら、続きから置ける" test "$rc" = 0 -a -f F/.claude/skills/run-agent-graph/VERSION
check "揃えるための場所を残さない" test ! -e F/.claude/.run-agent-graph.tmp
newrepo G
mkdir -p G/.claude/skills
chmod 555 G/.claude/skills
deploy G
chmod 755 G/.claude/skills
# root は権限で止まらないので、止まったときだけ見る
if [ "$rc" != 0 ]; then
  check "途中で止まったら、展開済みに見えない" test ! -e G/.claude/skills/run-agent-graph
  deploy G
  check "止まった後に流し直すと置ける" test "$rc" = 0
fi

# deploy.sh の一覧に無いファイルは、欠けたまま展開されても気付けない
echo "雛形の欠け"
cp -R "$SKILL" lacking
newrepo E
while IFS= read -r f; do
  mv "lacking/template/$f" kept
  lacking/references/deploy.sh E > out 2>&1; rc=$?
  check "欠けていれば 1: $f" test "$rc" = 1 -a ! -e E/.claude
  mv kept "lacking/template/$f"
done < <(cd "$T" && find . -type f | sed 's|^\./||')

echo "場所と引数"
newrepo 'D d'
echo .claude/ > 'D d/.gitignore'
deploy 'D d'
check "空白の入ったパスに置ける" test "$rc" = 0 -a -f 'D d/.claude/agents/verifier.md'
check "無視されていれば注意を出す" out_has "Note: .claude/ is ignored by git"
mkdir B/sub plain
deploy B/sub
check "サブディレクトリは 64" test "$rc" = 64
check "ルートを伝える" out_has "Not the repository's root"
deploy plain
check "git のリポジトリでなければ 64" test "$rc" = 64
deploy
check "引数が無ければ 64" test "$rc" = 64
deploy A B
check "引数が 2 つなら 64" test "$rc" = 64
check "置く前に止まる" test ! -e plain/.claude -a ! -e B/sub/.claude

echo "snapshot.sh"
SNAP=$tmp/A/.claude/skills/run-agent-graph/references/snapshot.sh
snap() { (cd "$1" && "$SNAP") 2>> out; }
# $1: リポジトリ, $2・$3: 控えの id。変わったファイルを「状態 パス」で、空白で区切って 1 行に出す
changed() { git -C "$1" -c core.quotepath=false diff --name-status "$2" "$3" | tr '\t' ' ' | paste -s -d ' ' -; }
newrepo H
echo 1 > H/cart.ts; echo 'log/' > H/.gitignore; mkdir H/log H/sub
git -C H add cart.ts .gitignore
git -C H -c user.name=t -c user.email=t@example.com commit -qm add
echo 利用者の編集 >> H/cart.ts; echo staged > H/staged.ts; git -C H add staged.ts
state=$(git -C H status --porcelain)
start=$(snap H)
check "index と作業ツリーを変えない" test "$(git -C H status --porcelain)" = "$state"
check "変わっていなければ同じ id" test "$(snap H)" = "$start"
echo 1 > 'H/新 しい.ts'; echo x > H/log/a.log
implemented=$(snap H/sub)
check "新しいファイルだけが出る (始める前の編集と、無視されるファイルは出ない)" test "$(changed H "$start" "$implemented")" = 'A 新 しい.ts'
echo 2 >> 'H/新 しい.ts'; echo t > H/low.spec.ts; rm H/staged.ts
check "新しいファイルの書き換え・追加・削除が出る" test "$(changed H "$implemented" "$(snap H)")" = 'A low.spec.ts D staged.ts M 新 しい.ts'
git init -q I; echo 1 > I/a
check "コミットの無いリポジトリでも取れる" test -n "$(snap I)"
git -C H worktree add -q ../J 2>/dev/null; echo 1 > J/b
check "worktree でも取れる" test "$(changed J HEAD "$(snap J)")" = 'A b'

printf '通過 %d / 不通過 %d\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
