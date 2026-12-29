#!/usr/bin/env bash
# setup-maintainings の展開スクリプト (references/deploy.sh) と、雛形の layer/attach.sh のテスト。
#
# 使い方:
#   tests/setup-maintainings/run-tests.sh
#
# どこから呼んでもよい (スクリプトの位置を基準にする)。
#
# 終了ステータス:
#   0   全部通った
#   1   通らない項目がある
#
# 使い捨てのリポジトリを作って本物の git でスクリプトを流し、置かれたもの・終了ステータス・
# 出力の行を確かめる。期待値ファイルは持たない (展開日や絶対パスが出力に入るので、
# 出力の全体ではなく要所だけを見る)。
#
# 見るのは 3 つの経路。
#   - 通常構成: 初回の展開 (公開範囲と覚書の言語の指定が要る)・言語で変わる部品の差し込み・
#     同版の再実行・更新の受け箱・版の矛盾・
#     展開したスキルの手順で立ち上げた直後の MAINTAININGS/ が検査を通ること・
#     日本語と英語の書式の参照と節の順を、検査がどちらも拾うこと
#   - レイヤー構成: 初回の展開・公開側に言及があるときに止まること・
#     公開側の .gitignore の否定パターンで公開側のファイルが見えるときの警告
#   - チームメンバーと worktree: 覚書 repo の clone からの attach・worktree での案内
# 見ないもの: SKILL.md の手順 (Claude の振る舞い)・maintainings-checks.sh のほかの検査の一つ一つ・
# attach.sh の例外的な場面 (core.hooksPath・別のフック)。
#
# **利用者の git の設定を読まない** (GIT_CONFIG_GLOBAL=/dev/null・GIT_CONFIG_NOSYSTEM=1)。
# core.hooksPath などがあると attach.sh がフックを入れずに警告だけ出し、結果が環境で変わる。
#
# **ネットワークには出ない。** remote は使い捨ての bare リポジトリを絶対パスで指す。
set -u

cd "$(dirname "$0")" || exit 1
SKILL=$(cd ../../skills/setup-maintainings && pwd)
DEPLOY=$SKILL/references/deploy.sh
ATTACH=$SKILL/template/layer/attach.sh
VER=$(cat "$SKILL/template/edit-maintainings/VERSION")

# 雛形は SKILL.md を持たない (skills CLI に単独のスキルとして見せないため。deploy.sh の install_skill)
if [ -e "$SKILL/template/edit-maintainings/SKILL.md" ]; then
  echo "  NG 雛形に SKILL.md がある (SKILL.md.template の名前で持つこと)"
  exit 1
fi

export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=テスト GIT_AUTHOR_EMAIL=t@example.com
export GIT_COMMITTER_NAME=テスト GIT_COMMITTER_EMAIL=t@example.com

pass=0; fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp" || exit 1

# $1: 項目名, 残り: 通れば 0 を返すコマンド
# 通らなければ、直前に流したスクリプトの出力 (out) も 1 回だけ見せる。
# 項目名だけだと、CI のログから止まった理由を追えない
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

# 直前に流したスクリプトの出力 (out) に、固定の文字列があるか
out_has() { grep -qF -- "$1" out; }

# 展開したものに、差し込む目印 (@DISCLOSURE@ など) の行が残っていないか
no_marks() { ! grep -rqE '^@[A-Z_]+@$' "$1"; }

# 中身があって、ASCII だけか
english_only() { [ -s "$1" ] && ! LC_ALL=C grep -q '[^ -~]' "$1"; }

newrepo() {
  git init -q "$1" &&
    echo hello > "$1/a.txt" &&
    git -C "$1" add a.txt &&
    git -C "$1" commit -qm init
}

SK=.claude/skills/edit-maintainings
DR=.claude/skills/MAINTAINING/edit-maintainings.md

# --- 通常構成 ----------------------------------------------------------------
newrepo A

"$DEPLOY" A > out 2>&1; rc=$?
check "normal/公開範囲が無ければ 64" test "$rc" = 64
check "normal/公開範囲を聞くよう案内する" out_has '--public if the repository is public (or will be), otherwise --private'
check "normal/公開範囲が無ければ何も置かない" test ! -e A/.claude

"$DEPLOY" --public --private A > out 2>&1; rc=$?
check "normal/--public と --private の両方は 64" test "$rc" = 64

"$DEPLOY" --private A > out 2>&1; rc=$?
check "normal/覚書の言語が無ければ 64" test "$rc" = 64
check "normal/覚書の言語を聞くよう案内する" out_has '--notes-lang ja or --notes-lang en'
"$DEPLOY" --private --notes-lang fr A > out 2>&1; rc=$?
check "normal/ja と en 以外の言語は 64" test "$rc" = 64
check "normal/言語が決まらなければ何も置かない" test ! -e A/.claude

"$DEPLOY" --private --notes-lang ja A > out 2>&1; rc=$?
check "normal/初回は 0" test "$rc" = 0
check "normal/VERSION は雛形の版" grep -qxF "$VER" "A/$SK/VERSION"
check "normal/SKILL.md は雛形の SKILL.md.template と同じ" cmp -s "$SKILL/template/edit-maintainings/SKILL.md.template" "A/$SK/SKILL.md"
check "normal/SKILL.md.template は残らない" test ! -e "A/$SK/SKILL.md.template"
check "normal/layout.md は通常構成の版" grep -q '^# Layout: standard' "A/$SK/references/layout.md"
check "normal/layer/ は置かない" test ! -e "A/$SK/layer"
check "normal/disclosure/ は置かない" test ! -e "A/$SK/disclosure"
check "normal/出自に展開日と版が入る" grep -qF "## Deployed from the template on $(date +%Y-%m-%d) (template version $VER)" "A/$DR"
# 出自の文のバッククォートは文字として探す (展開させない)
# shellcheck disable=SC2016
check "normal/出自は setup-maintainings" grep -qF 'Deployed with the setup-maintainings skill (`/setup-maintainings`).' "A/$DR"
check "normal/非公開の段落が入る" grep -q '^\*\*This repository is not public\.' "A/$SK/references/step2-write.md"
check "normal/秘密の段落は残る" grep -q '^\*\*Do not write secrets (passwords, tokens, private keys)' "A/$SK/references/step2-write.md"
check "normal/目印は残らない" no_marks "A/$SK"
check "normal/notes-lang/ は置かない" test ! -e "A/$SK/notes-lang"
check "normal/日本語の決まりが入る" grep -qF '**Write the notes in Japanese.**' "A/$SK/references/step2-write.md"
check "normal/日本語のガードレールが入る" grep -qF 'だけにすること' "A/$SK/references/layout.md"
check "normal/検査スクリプトは実行できる" test -x "A/$SK/references/maintainings-checks.sh"
check "normal/公開範囲を報告する" out_has 'standard layout, disclosure private, notes in ja'
check "normal/次にやることを出す" out_has 'in .claude/skills/MAINTAINING/edit-maintainings.md'

# 英語を選ぶと、人の文書に入る部品 (書き方の決まり・README の骨格・ガードレール) が英語になること。
# 骨格をそのまま写して立ち上げた直後に、検査が何も出さないことも見る
newrepo E
"$DEPLOY" --public --notes-lang en E > out 2>&1; rc=$?
check "en/初回は 0" test "$rc" = 0
check "en/言語を報告する" out_has 'standard layout, disclosure public, notes in en'
check "en/英語の決まりが入る" grep -qF '**Write the notes in English.**' "E/$SK/references/step2-write.md"
check "en/英語のガードレールが入る" grep -qE '^- Refer to .* only from ' "E/$SK/references/layout.md"
mkdir -p E/MAINTAININGS
awk '/^````markdown/ { f = 1; next } /^````/ { f = 0 } f' "E/$SK/references/new-app-template.md" \
  | sed -e 's/<target>/test/' -e '/^  <area>\.md /d' > E/MAINTAININGS/README.md
check "en/骨格は英語だけ" english_only E/MAINTAININGS/README.md
(cd E && "$SK/references/maintainings-checks.sh" MAINTAININGS) > out 2>&1
check "en/立ち上げた直後は検査が何も出さない" test "$(grep -vc '^=== ' out)" = 0

# new-app-template.md の README.md の骨格を写して立ち上げた直後に、検査が何も出さないこと。
# 骨格の規則の段落は削らずに写す決まりなので、そのまま写す。一覧の領域の行だけは、
# 領域のファイルがまだ無いので消す
mkdir -p A/MAINTAININGS
awk '/^````markdown/ { f = 1; next } /^````/ { f = 0 } f' "A/$SK/references/new-app-template.md" \
  | sed -e 's/<対象>/テスト/' -e '/^  <領域>\.md /d' > A/MAINTAININGS/README.md
(cd A && "$SK/references/maintainings-checks.sh" MAINTAININGS) > out 2>&1
check "bootstrap/骨格を写した README.md がある" grep -qF 'ファイル自体への参照はリンクの形' A/MAINTAININGS/README.md
check "bootstrap/立ち上げた直後は検査が何も出さない" test "$(grep -vc '^=== ' out)" = 0
# コードの中のリンクの形は拾わず、地の文の切れたリンクは拾うこと
# バッククォートは文字として書き込む (展開させない)
# shellcheck disable=SC2016
printf '%s\n' '例は `[x.md](gone-code.md)` の形。本物は [y.md](gone-prose.md)。' >> A/MAINTAININGS/README.md
(cd A && "$SK/references/maintainings-checks.sh" MAINTAININGS) > out 2>&1
check "bootstrap/コードの中のリンクの形は拾わない" sh -c '! grep -qF gone-code.md out'
check "bootstrap/地の文の切れたリンクは拾う" out_has 'README.md: ](gone-prose.md)'
rm -rf A/MAINTAININGS

# 参照と節の順の検査を、日本語と英語の書式の両方で見る。生きた参照は何も出ず、切れたものは出ること。
# 片方の書式を見なくなると、その言語の覚書では検査が黙って通る
notes() { # $1: 言語 (ja か en)。覚書 2 つと隣の CLAUDE.md を A に作る
  rm -rf A/MAINTAININGS; mkdir -p A/MAINTAININGS
  printf '%s\n' '# x' '' '```' 'a.md' 'b.md' '```' > A/MAINTAININGS/README.md
  if [ "$1" = ja ]; then
    printf '%s\n' '# b' '' '## 「--force」の扱い' '' '## テストの DB' > A/MAINTAININGS/b.md
    printf '%s\n' '# a' '' '## ある見出し' '' '[b.md](b.md) の「テストの DB」と [b.md](b.md) の「『--force』の扱い」。' \
      '[a.md](a.md) の「ある見出し」。' '' '## まだ決まっていないこと' > A/MAINTAININGS/a.md
    # shellcheck disable=SC2016
    printf '%s\n' '理由は `MAINTAININGS/b.md` の「テストの DB」' > A/CLAUDE.md
  else
    printf '%s\n' '# b' '' '## The "why" of --force' '' '## Test DB (shared)' > A/MAINTAININGS/b.md
    printf '%s\n' '# a' '' '## A heading' '' 'See [b.md](b.md), "Test DB (shared)" and [b.md](b.md), "of --force".' \
      'See [a.md](a.md), "A heading".' '' '## Not yet decided' > A/MAINTAININGS/a.md
    # shellcheck disable=SC2016
    printf '%s\n' 'Why: `MAINTAININGS/b.md`, "Test DB (shared)"' > A/CLAUDE.md
  fi
}
run_checks() { (cd A && "$SK/references/maintainings-checks.sh" MAINTAININGS) > out 2>&1; }

notes ja; run_checks
check "refs-ja/生きた参照は何も出さない" test "$(grep -vc '^=== ' out)" = 0
printf '%s\n' '' '## 後から足した節' '' '[b.md](b.md) の「無い見出し」。[a.md](a.md) の「自分に無い見出し」。' >> A/MAINTAININGS/a.md
# shellcheck disable=SC2016
printf '%s\n' '理由は `MAINTAININGS/b.md` の「無い規則」' >> A/CLAUDE.md
run_checks
check "refs-ja/切れた参照を拾う" out_has 'a.md: ](b.md) の「無い見出し」 (the quoted text is not in that file)'
check "refs-ja/自分のファイルへの切れた参照を拾う" out_has 'a.md: ](a.md) の「自分に無い見出し」 (the quoted text is not in that file)'
check "refs-ja/CLAUDE.md からの切れたポインタを拾う" out_has 'の「無い規則」 (the quoted text is not in that file)'
check "refs-ja/宿題の節の後の節を拾う" out_has 'a.md (the last section is "後から足した節")'

notes en; run_checks
check "refs-en/生きた参照は何も出さない" test "$(grep -vc '^=== ' out)" = 0
printf '%s\n' '' '## Added later' '' 'See [b.md](b.md), "Gone heading". See [a.md](a.md), "Gone from here".' >> A/MAINTAININGS/a.md
# shellcheck disable=SC2016
printf '%s\n' 'Why: `MAINTAININGS/b.md`, "Gone rule"' >> A/CLAUDE.md
run_checks
check "refs-en/切れた参照を拾う" out_has 'a.md: ](b.md), "Gone heading" (the quoted text is not in that file)'
check "refs-en/自分のファイルへの切れた参照を拾う" out_has 'a.md: ](a.md), "Gone from here" (the quoted text is not in that file)'
check "refs-en/CLAUDE.md からの切れたポインタを拾う" out_has ', "Gone rule" (the quoted text is not in that file)'
check "refs-en/宿題の節の後の節を拾う" out_has 'a.md (the last section is "Added later")'
rm -rf A/MAINTAININGS A/CLAUDE.md

"$DEPLOY" A > out 2>&1; rc=$?
check "normal/同版の再実行は 0" test "$rc" = 0
check "normal/同版と言う" out_has "Same version ($VER)"

"$DEPLOY" --public A > out 2>&1; rc=$?
check "normal/展開済みに公開範囲を付けると 64" test "$rc" = 64
"$DEPLOY" --notes-lang en A > out 2>&1; rc=$?
check "normal/展開済みに言語を付けると 64" test "$rc" = 64

echo 1.0.0 > "A/$SK/VERSION"
"$DEPLOY" A > out 2>&1; rc=$?
IN=A/$SK/_version-$VER
check "update/古い展開先には 0" test "$rc" = 0
check "update/受け箱に UPDATE.md" test -f "$IN/UPDATE.md"
check "update/受け箱に CHANGELOG.md" test -f "$IN/CHANGELOG.md"
check "update/受け箱のスキルは SKILL.md の名前" test -f "$IN/edit-maintainings/SKILL.md" -a ! -e "$IN/edit-maintainings/SKILL.md.template"
check "update/受け箱は通常構成の形" test ! -e "$IN/edit-maintainings/layer"
check "update/受け箱に disclosure/" test -f "$IN/disclosure/public.md"
check "update/受け箱に notes-lang/" test -f "$IN/notes-lang/ja/rules.md" -a -f "$IN/notes-lang/en/guardrail-layer.md"
check "update/受け箱の step2 は目印のまま" grep -qx '@DISCLOSURE@' "$IN/edit-maintainings/references/step2-write.md"
check "update/次にやることを出す" out_has "take in the changes from 1.0.0 to $VER by following .claude/skills/edit-maintainings/_version-$VER/UPDATE.md"
check "update/展開先は上書きしない" grep -qx 1.0.0 "A/$SK/VERSION"

echo 99.0.0 > "A/$SK/VERSION"
"$DEPLOY" A > out 2>&1; rc=$?
check "update/展開先の方が新しければ 1" test "$rc" = 1
check "update/npx skills update を案内する" out_has 'npx skills update setup-maintainings -g'

"$DEPLOY" --layer A > out 2>&1; rc=$?
check "normal/通常構成に --layer は 1" test "$rc" = 1

# --- レイヤー構成 ------------------------------------------------------------
newrepo B

"$DEPLOY" --layer --public --notes-lang ja B > out 2>&1; rc=$?
check "layer/初回は 0" test "$rc" = 0
check "layer/覚書レイヤーの git dir" test -d B/.git/layers/maintainings.git
check "layer/layout.md はレイヤーの版" grep -q '^# Layout: layered' "B/$SK/references/layout.md"
check "layer/attach.sh を同梱する" test -x "B/$SK/layer/attach.sh"
check "layer/公開の段落が入る" grep -q '^\*\*This repository is public\.' "B/$SK/references/step2-write.md"
check "layer/日本語のレイヤー用のガードレールが入る" grep -qF -- '- 覚書のコミットは' "B/$SK/references/layout.md"
check "layer/公開側の git status はきれい" test -z "$(git -C B status --porcelain)"
check "layer/git mt status に持ち物が出る" sh -c 'git -C B mt status --porcelain --untracked-files=all | grep -qF "edit-maintainings/SKILL.md"'
check "layer/公開側のフック" test "$(sed -n 2p B/.git/hooks/pre-commit)" = '# edit-maintainings layer pre-commit'
check "layer/覚書レイヤーのフック" test "$(sed -n 2p B/.git/layers/maintainings.git/hooks/pre-commit)" = '# edit-maintainings layer owned-only'

# フックのメッセージは、コミットする人が直接見るので英語と日本語の両方で出す
(cd B && echo 'see MAINTAININGS/x.md' > leak.md && git add leak.md && git commit -qm leak) > out 2>&1; rc=$?
check "layer/公開側のフックが言及を止める" test "$rc" != 0
check "layer/止めた理由を英語で出す" out_has 'Files tracked on the public side mention the notes'
check "layer/止めた理由を日本語で出す" out_has '公開側の追跡ファイルに覚書への言及がある'
git -C B reset -q && rm B/leak.md
(cd B && git mt add -f a.txt && git mt commit -qm stray) > out 2>&1; rc=$?
check "layer/覚書レイヤーのフックが持ち物でないものを止める" test "$rc" != 0
check "layer/持ち物でない理由を両方の言語で出す" sh -c 'grep -qF "Files the notes layer does not own" out && grep -qF "持ち物でないファイルが入っている" out'
git -C B mt rm -q --cached a.txt

# ほかのスキルを一緒に使えること。E2E の資産は公開側のリポジトリに置かれ、スキルをプロジェクトに入れると
# 追跡ファイルになる。どれかに語が入ると、公開側のフックがコミットを止める
before=$(git -C B rev-parse HEAD)
mkdir -p B/e2e/lib && cp -R "$SKILL"/../setup-e2e-cli/assets/. B/e2e/lib/
for s in "$SKILL"/../*/; do
  s=$(basename "$s")
  if [ "$s" != setup-maintainings ]; then mkdir -p "B/vendor/$s" && cp -R "$SKILL/../$s/." "B/vendor/$s/"; fi
done
(cd B && git add e2e vendor && git commit -qm others) > out 2>&1; rc=$?
check "layer/ほかのスキルと E2E の資産をコミットできる" test "$rc" = 0
git -C B reset -q --hard "$before"

# 1.10.0 までの attach.sh は、公開側の info/exclude に日本語の見出しを書いていた。揃え直しても見出しを増やさない
sed -i 's/^# edit-maintainings: .*/# edit-maintainings: 覚書レイヤーの持ち物 (attach.sh が書く)/' B/.git/info/exclude
"B/$SK/layer/attach.sh" --init B > out 2>&1; rc=$?
check "layer/揃え直しは 0" test "$rc" = 0
check "layer/前の版の見出しがあれば足さない" test "$(grep -c '^# edit-maintainings: ' B/.git/info/exclude)" = 1

"$DEPLOY" B > out 2>&1; rc=$?
check "layer/再実行は同版で 0" test "$rc" = 0
check "layer/レイヤー構成と判定する" out_has 'Already deployed in the layered layout'

newrepo C
echo 'see MAINTAININGS/x.md' > C/README.md
git -C C add README.md && git -C C commit -qm readme
"$DEPLOY" --layer --public --notes-lang ja C > out 2>&1; rc=$?
check "layer/公開側に言及があれば 1" test "$rc" = 1
check "layer/言及があれば覚書レイヤーを作らない" test ! -e C/.git/layers
check "layer/言及があればスキルを置かない" test ! -e C/.claude

# 公開側の .gitignore の否定パターンで、公開側の追跡ファイルが覚書レイヤーから見えるとき
newrepo D
mkdir -p D/storage
printf '*\n!.gitignore\n' > D/storage/.gitignore
git -C D add storage/.gitignore && git -C D commit -qm storage
"$DEPLOY" --layer --public --notes-lang en D > out 2>&1; rc=$?
check "layer/否定パターンがあっても 0" test "$rc" = 0
check "layer/英語のレイヤー用のガードレールが入る" grep -qF -- '- Commit notes with' "D/$SK/references/layout.md"
check "layer/否定パターンで見えるファイルを挙げる" out_has '  storage/.gitignore'
check "layer/否定パターンの行を公開側で消せると案内する" out_has 'deleting that line on the public side makes them disappear (they stay tracked)'
printf '*\n' > D/storage/.gitignore
check "layer/否定の行を消すと git mt status に出ない" sh -c '! git -C D mt status --porcelain --untracked-files=all | grep -qF storage/.gitignore'
check "layer/否定の行を消しても公開側の追跡は続く" git -C D ls-files --error-unmatch storage/.gitignore

# --- チームメンバーと worktree -----------------------------------------------
# B の覚書レイヤーの持ち物を全部コミットし、覚書 repo と公開 repo の remote へ push する
git -C B mt status --porcelain --untracked-files=all | sed 's/^?? //' > owned
(cd B && xargs git mt add -- < ../owned) && git -C B mt commit -qm layer
git init -q --bare memo.git
git -C B mt remote add origin "$tmp/memo.git"
git -C B mt push -q origin HEAD
git init -q --bare pub.git
git -C B remote add origin "$tmp/pub.git"
git -C B push -q origin HEAD

git clone -q pub.git B2
"$ATTACH" --repo-layered B2; rc=$?
check "member/新しい clone は覚書があると見分けられない" test "$rc" = 1

git clone -q memo.git memo-clone
"memo-clone/$SK/layer/attach.sh" B2 > out 2>&1; rc=$?
check "member/覚書 repo の clone の attach.sh で重なる" test "$rc" = 0
check "member/覚書が展開される" test -f "B2/$SK/SKILL.md"
check "member/公開側の git status はきれい" test -z "$(git -C B2 status --porcelain)"

"$DEPLOY" B2 > out 2>&1; rc=$?
check "member/重ねた後の展開は同版で 0" test "$rc" = 0

git -C B worktree add -q ../Bwt
"$ATTACH" --repo-layered Bwt; rc=$?
check "worktree/repo-layered は 0" test "$rc" = 0
"$DEPLOY" --layer --public --notes-lang ja Bwt > out 2>&1; rc=$?
check "worktree/展開は 1" test "$rc" = 1
check "worktree/チームメンバーの導入を案内する" out_has 'Adding a team member'

# ---------------------------------------------------------------------------
printf '\n通過 %d / 不通過 %d\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
