# Changelog of the edit-maintainings template

The reader is Claude Code taking in an update in a deployed repository (the procedure is in [`UPDATE.md`](UPDATE.md)).

Every deployed repository has its own adjustments, and the old template it came from is not at hand. So a diff between old and
new files cannot tell "changes upstream" from "adjustments specific to the repository". **This record is the only grounds for
telling them apart.** A section is not a summary of the diff; it says which file changed, what changed, why, and how to apply it
to a deployment that has been adapted.

Entries up to 1.10.0 are in Japanese: only deployments made in Japanese need them.

## How versions are numbered

The semver in `edit-maintainings/VERSION`. When the template changes, raise VERSION and add a section here (newest on top).

- **MAJOR** ... applying this record is not enough to take it in. On the scale of deploying again and redoing the adaptations
- **MINOR** ... added files, changed procedures or conventions. Can be taken in by following this record
- **PATCH** ... fixed typos and wording. The behavior does not change

## 1.12.0 (2026-12-30)

Gaps found by running the deployment to the end are closed: the branch and the author of the first commit of the notes layer, how to
call the public side's hook when another pre-commit hook exists (both only in the layered layout), and the allowlist of the reference
discipline (standard layout).

- `layer/attach.sh` ... with `--init`, the branch of a new notes layer is `main` when `init.defaultBranch` is not set (it was git's
  fallback, `master`). It also prints a note when the author (`user.name`, `user.email`) is set only on the public side, which the notes
  layer does not read. An existing notes layer keeps its branch. If git runs another pre-commit hook (`core.hooksPath` included), the copy
  is now placed as `hooks/pre-commit-layer`, and the line that calls it is printed. If the script has not been adapted, replace the whole
  file, then run it with `--init .`. If another hook already calls the check in its own way, it can stay, but the note is printed until
  the hook has the word `pre-commit-layer`
- `layer/layout.md` (deployed as `references/layout.md`) ... in "After deploying", step 1 compares the branch with the notes repo's
  default branch, and step 3 passes the public side's author for the first commit when the note about it was printed. A repository
  whose notes are already pushed can skip this. "Setting up enforcement" now has the line that calls the copy from another hook
- `edit-maintainings/references/layout.md` (standard layout) ... in "Setting up enforcement", the allowlist now has this skill's own
  files. Take it in only if the repository has no test or hook yet; an existing one already lets them through
- `MAINTAINING/edit-maintainings.md` ... two decisions were added: after the one on the notes layer's git dir, and before the one on an
  out-of-date copy of a hook. Write them at the same places (layered layout only)

## 1.11.1 (2026-12-29)

A comment no longer names the other skills, and the entry for 1.11.0 now says how to take in the check script when coming from a
version before 1.10.0. The behavior has not changed.

- `edit-maintainings/references/feedback-check.sh` ... only the comment about the copies of this file changed: it no longer lists the
  skills that have one. The same file is also placed in repositories where the name of this skill must not appear in tracked files,
  and the public side's pre-commit hook stopped commits there. If the script has not been adapted, replace the whole file
- `CHANGELOG.md` and `UPDATE.md` ... see the check script in the entry for 1.11.0. Nothing to take in

## 1.11.0 (2026-12-29)

The skill's instructions, the design record, and the output of the scripts are now in English, and the language of the notes
(Japanese or English) is chosen at deployment. The behavior of the checks and of the layered layout has not changed.

**Do not take in the translation.** A deployment made before this version is in Japanese, and it keeps working as it is.
Replacing its wording would lose the repository's adaptations. (Scripts that have not been adapted may be replaced where an item
below says so.) Only if the user asks for English, translate the deployed files in
place, keeping the adaptations, and leave the notes in `MAINTAININGS/` as they are.
Later entries in this record are in English; when applying them to a Japanese copy, write what you add in Japanese.

What to take in:

- `edit-maintainings/references/step2-write.md` ... the new "Language" section near the top states the language of the notes, the
  form of references, and the name of the section for open items. A Japanese deployment has the same rules in
  「参照の書き方」 and 「体裁の規則」, so nothing needs to be added. If the repository writes its notes in English, put
  `notes-lang/en/rules.md` there
- `edit-maintainings/SKILL.md` ... the description now has example requests in both English and Japanese. If the team also makes
  requests in English, add the English examples to the deployed description
- `layer/pre-commit.sh` and `layer/layer-pre-commit.sh` (layered layout only) ... the messages are printed in English and Japanese,
  because the person committing sees them. If the scripts have not been adapted, replace the whole files, then run
  `.claude/skills/edit-maintainings/layer/attach.sh --init .` to reinstall the hooks. If the team reads only Japanese, this can be skipped
- `layer/attach.sh` (layered layout only) ... it no longer adds its comment line to the public side's `.git/info/exclude` when a line
  starting with `# edit-maintainings: ` is already there. Needed only if you replace the file with the English version
  (otherwise a second comment line would be added). The rest is comments and messages
- `edit-maintainings/references/maintainings-checks.sh` ... only comments and messages changed since 1.10.0. Coming from 1.10.0, there
  is nothing to take in. **Coming from before 1.10.0, take in the code changes of 1.10.0 as well.** This directory holds only the
  English version, so if the script has not been adapted, replace the whole file with it, in a Japanese deployment too (its output is
  read by the agent). If it has been adapted, carry over the code described in the entry for 1.10.0 by hand.
  The other files 1.10.0 changed (`step2-write.md`, `step3-verify.md`, `layout.md`) are documents: add what its entry describes, in Japanese
- `MAINTAINING/edit-maintainings.md` ... two decisions were added after the one on the disclosure: "The instructions are in English
  only, and the language of the notes is chosen at deployment" and "A translation is not taken in as an update". Write them at the
  same place in the deployed file
- `notes-lang/` ... new (directly under the template, outside the skill). The parts that go into the repository's own documents, per
  language: the skeleton of `MAINTAININGS/README.md`, the guardrail text, and the rules that depend on the language. They are used at
  the first deployment. No file is placed in a deployed repository
- `UPDATE.md` ... "What not to do" now says not to take in a translation. For reference only; it is not placed in the deployment

## 1.10.0 (2026-12-29)

英語で書いた覚書も検査できるようにした。以前は日本語の書式だけを見ていて、英語で書いた切れた参照が何も出ずに通っていた。
あわせて、自分のファイルの見出しを指す参照が、切れていても出なかったのを直した。

覚書を日本語で書いているリポジトリでは、書き方は変わらない。
取り込んだ後に検査を流すと、今まで出なかった切れた参照 (自分のファイルを指すもの) が出ることがある。出たら参照を直す。

- `edit-maintainings/references/maintainings-checks.sh` … 3 か所。スクリプトに手を入れていなければファイルごと置き換えてよい
  - 検査 3 と 8 が、`](file.md) の「引用」` に加えて `](file.md), "引用"` の形も照合するようにした。
    `unquote` 関数を足し、`check_quotes` と `check_pointers` の正規表現を広げた
  - 引用を探すとき、同じ引用を持つリンクの参照を先に消すようにした (`has_quote` 関数)。`check_quotes` と `check_pointers` から呼ぶ
  - 検査 5 が「Not yet decided」も「まだ決まっていないこと」と同じに見るようにした
- `edit-maintainings/references/step2-write.md` … 「体裁の規則」の「まだ決まっていないこと」の行に英語の節の名前を、
  「参照の書き方」の節への参照の項目の次に英語の形の項目を足した。展開先へはそのまま足す
- `edit-maintainings/references/step3-verify.md` … 検査の一覧に英語の節の名前を、「見出しを改名・移動したら」の
  コマンドに英語の形を探す 1 行を足した。展開先へはそのまま足す
- `edit-maintainings/references/layout.md` と `layer/layout.md` … 「ガードレールファイル」のポインタの書き方に、英語の形の 1 行を足した。
  展開先へは、自分の構成の版の行をそのまま足す
- `MAINTAINING/edit-maintainings.md` … 設計判断の「アンカー形式のリンク」の前に、両方の書式をいつも見る判断と、
  自分のファイルを指す参照の判断の 2 項目を足した。展開先の同じ位置にそのまま写す。
  展開後のチェックリストの、検査が前提にする規約の項目にも英語の形を足した (済んで消してあれば触らない)

## 1.9.0 (2026-12-07)

スキル自身への指摘の下書きの検査が、拾った秘密らしい値を値ごと出していたのを、値を伏せて出すようにした。
値をもう一度画面と会話に写さないため。

- `edit-maintainings/references/feedback-check.sh` … 「秘密らしい値」の 2 つの `grep` の後に `sed` を挟み、
  トークンの形は頭 (`ghp_` など)、代入の形は名前と区切り (`token=`) だけを残して、値を `<伏せた>` にした。
  ヘッダの終了ステータスの説明に 2 行足し、写しの数の説明を 6 つに直した。
  展開先へは、スクリプトに手を入れていなければファイルごと置き換えてよい
- `MAINTAINING/edit-maintainings.md` … 設計判断の「実行の最後にスキル自身への指摘を出す」に、
  拾った秘密らしい値は出力で伏せる 1 文を足した。展開先の同じ位置にそのまま写す

## 1.8.0 (2026-12-07)

展開した実行から届いた指摘で直した。立ち上げた直後の README.md で検査が通らない、覚書でない文書の
行き先が無い、レイヤー構成で最初のコミットにチェックリストが残る、`git mt status` に出る公開側の
ファイルを消す手立てが無い、覚書レイヤーが remote より遅れたまま書いてしまう、の 5 つ。

- `edit-maintainings/references/maintainings-checks.sh` … 検査 2〜4 (リンク・引用参照・アンカー) が、
  コードの中 (コードフェンスの中の行と、`](` を含むコードスパン) を見ないようにした。
  `code_free` 関数を足し、`check_links`・`check_quotes`・`check_anchors` の `grep` に、ファイルではなく
  `code_free "$f"` の出力を渡す。ヘッダの一覧の 4 の下に 1 行足した。
  展開先へは関数と 3 か所の呼び出しとヘッダの行を写す。スクリプトに手を入れていなければファイルごと置き換えてよい
- `edit-maintainings/references/new-app-template.md` … README.md の骨格の規則の段落の、
  ファイルへの参照の例を `[<領域>.md](<領域>.md)` から `[README.md](README.md)` にした。
  展開先へは同じ置き換えをする。既に立ち上げた `MAINTAININGS/README.md` は触らなくてよい
  (検査がコードの中を見なくなったので、どちらの例でも通る)
- `edit-maintainings/references/step1-target.md` … 関門の行き先の一覧の最後に、覚書でも仕様でもない文書
  (記事の下書きなど) の項目を足した。置き場は利用者に聞き、`MAINTAININGS/` の下には置かない。
  展開先へは項目をそのまま同じ位置に足す
- `edit-maintainings/SKILL.md` … 「Step 1 の前に `references/layout.md` を読む」の段落の最後に、
  layout.md に「書く前にやること」の節があれば行ってから Step 1 に進む 1 文を足した。展開先へはそのまま足す
- `layer/layout.md` (レイヤー構成の `references/layout.md`) … 3 か所。通常構成の展開先には取り込むものが無い
  - 「覚書のコミット」の前に「書く前にやること」の節を足した。`git mt fetch` と `git mt status -sb` で
    remote と比べ、遅れていれば `git mt pull --rebase --autostash` で揃えてから Step 1 に進む。
    展開先へは節をそのまま同じ位置に挿す
  - 「覚書のコミット」の `git mt add .` の段落に、否定パターンが追跡済みのファイルを戻すためだけに
    あるなら公開側でその行を消せること (追跡は続く・消すかは利用者に聞く) を足した。展開先へはそのまま足す
  - 「展開した後にやること」を、remote を足す → チェックリストを消す → 最初のコミットの順にし、
    push とチームメンバーへの案内を、報告で利用者に残す作業に移した。
    展開先へは節を置き換える。展開済みのリポジトリでは済んでいる手順なので、やり直すものは無い
- `layer/attach.sh` … 公開側のファイルが覚書レイヤーから未追跡に見えているときの警告に、
  公開側で否定の行を消せば出なくなること (追跡は続く・消すかは利用者に聞く) を 3 行足した。
  展開先へは `.claude/skills/edit-maintainings/layer/attach.sh` の同じ警告の後に 3 行を写す。
  スクリプトに手を入れていなければファイルごと置き換えてよい
  (置き換えたら `layout.md` の「更新を取り込んだ後にやること」でフックを入れ直す)
- `MAINTAINING/edit-maintainings.md` … チェックリストで、layout.md の「展開した後にやること」を指す項目を
  最後に移し、最後に行う旨を書き足した。展開先のチェックリストは済んだ項目が消えているはずなので、
  残っていればこの項目だけ同じ形に直す。
  設計判断に「展開後のチェックリストには、最初のコミットまでにすることだけを置く」
  「書く前に覚書レイヤーを remote に揃える」「検査 2〜4 はコードの中を見ない」
  「覚書でも仕様でもない文書は `MAINTAININGS/` に置かず、置き場は利用者に聞く」を足し、
  「覚書レイヤーにも pre-commit フックを入れる」の最後の文を、公開側で否定の行を消せる場合のことに
  書き直した。展開先の同じ位置にそのまま写す

## 1.7.0 (2026-11-29)

実行で詰まったところを、報告の最後に「スキル自身への指摘」として出すようにした。
摩擦は使った実行にしか見えないので、その場で出させ、雛形の管理者のフォームへの報告を促す。

- `edit-maintainings/SKILL.md` … 末尾に「スキル自身への指摘」の節を足した。
  出すかどうかの決まりと、書式を読むファイルだけを置いている。
  展開先へは、受け箱の SKILL.md からこの節を写し、展開先の SKILL.md の末尾に足す
- `edit-maintainings/references/self-feedback.md` … 新設。指摘の書き方 (1 件 3 段落・直す先はスキルの中のパス・
  リポジトリと利用者を特定できるものを書かない)、出す前の検査、出す形 (見出し・枠・報告先のフォームの 1 行)。
  展開先へはそのまま写す。報告先を変えたいリポジトリは、最後の 1 行を書き換える (adapt)
- `edit-maintainings/references/feedback-check.sh` … 新設。指摘の下書きから、リポジトリや利用者を特定できそうなもの
  (git から取ったリポジトリ・remote・ブランチ・利用者の名前と、絶対パス・URL・メールアドレスなどの形) を拾って出す。
  書き換えはしない。展開先へはそのまま写す
- `MAINTAINING/edit-maintainings.md` … 設計判断に「実行の最後にスキル自身への指摘を出す」を足した。
  見送ったものに、同じ作業ツリーに 2 つ目の git dir を重ねる既存の道具 (git-dupe・git-side・GitOne) と、
  採らない理由を足した。設計判断の「構成は展開時に選ぶ」に、公開していなくても既存のリポジトリを
  汚したくないならレイヤー構成が向くこと、「公開側」は重ねる元のリポジトリの呼び方であることを書き足した。
  展開先の同じ節にそのまま写す

## 1.6.0 (2026-11-28)

雛形と展開スクリプトを setup-maintainings スキル (`npx skills add masnmt/skills --skill setup-maintainings -g`)
で配るようにした。展開も更新の受け取りも `/setup-maintainings` で行い、展開スクリプトを手で流して
出た指示を貼り付ける手間を無くした。
あわせて、リポジトリの公開範囲によって覚書に書いてよいものが変わる、という規則を入れた
(公開しているなら覚書にも固有用語を書かず一般用語に置き換える)。展開時に利用者に聞いて決める。

- `edit-maintainings/references/step2-write.md` … 「内容の規則」と「体裁の規則」の間に
  「書かないもの」の節を足した。秘密 (パスワード・トークン・秘密鍵) はどのリポジトリでも書かない
  段落と、固有用語を書いてよいかは公開範囲で決まる段落。公開範囲で変わる段落は `@DISCLOSURE@` の
  行にあり、初回の展開で `disclosure/` の該当する版に置き換わる。展開先へは、リポジトリを公開して
  いるか (公開する予定があるか) を利用者に聞き、受け箱の step2 の「書かないもの」の節を同じ位置に
  写して、`@DISCLOSURE@` の行を受け箱の `disclosure/public.md` か `private.md` の中身に置き換える。
  公開しているなら、既にある覚書の固有用語を洗って利用者に見せ、置き換えるかを決めてもらう
- `disclosure/` … 新設 (雛形の直下で、スキルの外)。「書かないもの」に入る段落の、公開範囲ごとの版
  (`public.md`・`private.md`)。展開先に取り込むのは選んだ版の中身だけで、ファイルは置かない
- `UPDATE.md` … 冒頭の、この受け箱を置くものの名前を setup-maintainings スキルにした。
  「このディレクトリの中身」に `disclosure/` を足した。
  受け箱の中にしか無いファイルなので、展開先で直すものは無い
- `MAINTAINING/edit-maintainings.md` … 出自の節の、展開に使ったものの名前と、雛形の改良が
  届く経路 (「同スキルを再び呼ぶと」) を直した。設計判断に「雛形は setup-maintainings スキルで
  配る」と「公開範囲で、覚書に書いてよい語が変わる」を足し、見送ったものの「pre-commit の許可リスト」に、
  許可リストを写しの外に置けない理由と要る repo での adapt の仕方を書き足した。
  「チームメンバーの導入は `layer/attach.sh` 1 本」の「メンバーは dotfiles を持たない前提」を
  「展開スクリプトを持たない前提」にした。原型を作ったリポジトリの名前を伏せた。
  展開先へは、設計判断の項目・見送ったものの書き足し・チームメンバーの項目の言い換えをそのまま写す。
  出自の節の「展開した」ものの名前は、展開時に焼き込まれた経緯なので直さなくてよい。
  雛形の改良が届く経路の文 (「同スクリプトを再実行すると」) は今は成り立たないので、
  「同スキルを再び呼ぶと」に直す
- `layer/attach.sh` … usage のコメントの、展開スクリプトの名前を一般名に直した。
  挙動は変わらない。スクリプトに手を入れていなければファイルごと置き換えてよい
  (置き換えたら `layout.md` の「更新を取り込んだ後にやること」でフックを入れ直す)
- 展開スクリプトは setup-maintainings の `references/deploy.sh` になった (雛形の外なので、
  展開先へ取り込むものは無い)。展開先の方が新しいときの案内は
  `npx skills update setup-maintainings -g` に変わった。初回の展開には `--public` か `--private` が
  要るようになった (2 回目以降に付けると止まる)

## 1.5.0 (2026-11-28)

公開リポジトリで使いたいが、覚書はそのリポジトリでは管理したくない (チームでは共有したい)、
という要件から、展開時に構成を選べるようにした。通常構成 (覚書をコードと同じリポジトリで
持つ) の挙動は変わらない。レイヤー構成は、覚書だけを持つ別の git リポジトリを同じ作業ツリーに
重ねる形 (`deploy-edit-maintainings.sh --layer`)。構成で変わる決まりを
`references/layout.md` の 1 ファイルに集めたので、通常構成の展開先でも文言の移し替えが要る。

- `edit-maintainings/references/layout.md` … 新設 (通常構成の版)。構成で変わる決まり —
  ガードレールファイル・ガードレールの文面・参照規律・その仕組みの作り方・覚書のコミット — を
  集めた。中身は step2 の「参照の書き方」の CLAUDE.md の項目と、new-app-template.md の 2 の
  文面・3 の全文を移したもの。展開先へは新版の同名ファイルを置く。展開先で
  new-app-template.md の 3 (テストの作り方) や step2 の該当項目を adapt していたら、その手入れを
  layout.md の対応する節 (「参照規律の仕組みを用意する」「ガードレールファイル」) へ移す
- `layer/` … 新設 (雛形の直下で、スキルの外)。レイヤー構成の `layout.md` と、覚書レイヤーを
  重ねる `attach.sh`、公開側の pre-commit フックになる `pre-commit.sh`、覚書レイヤーの
  pre-commit フックになる `layer-pre-commit.sh`。通常構成の展開先には取り込まない
- `edit-maintainings/SKILL.md` … 「進め方」の表の後に、Step 1 の前に `references/layout.md` を
  読む段落を足した。展開先へはそのまま同じ位置に挿す
- `edit-maintainings/references/step1-target.md` … 関門の
  「(規則を残した CLAUDE.md からは、根拠の節を指すポインタを置く)」を、ポインタの置き場を
  layout.md の「ガードレールファイル」に向ける文に置き換えた
- `edit-maintainings/references/step2-write.md` … 「参照の書き方」の最後の項目 (CLAUDE.md から
  指すときの書式) を layout.md へ移し、layout.md を指す項目に置き換えた
- `edit-maintainings/references/step3-verify.md` … 検査の一覧の 8 と、「見出しを改名・移動
  したら」の 2 文 (「`CLAUDE.md` からも見出し名で指されている」と網の範囲)、「既存の文書から
  移したら」の最後の項目を、ガードレールファイルの言い方にした。「参照規律」の節は
  「参照規律と覚書のコミット」に改め、中身を layout.md を指す文に置き換えた
- `edit-maintainings/references/new-app-template.md` … 2 と 3 の中身を layout.md へ移し、
  layout.md を指す文に置き換えた (見出しは「ガードレールファイルにガードレールを足す」
  「参照規律の仕組みを用意する」)
- `edit-maintainings/references/maintainings-checks.sh` … 検査 8 を一般化した。
  `check_claude_pointers` を `check_pointers` (ガードレールファイルと、そこから見た道筋を
  引数に取る) に置き換え、リポジトリ直下の `.claude/rules/*.md` を見る
  `check_rules_pointers` を足した。通常構成ではそこから覚書を指さないので、指摘は今までと同じ。
  展開先へは 2 つの関数とループ内の呼び出し 2 か所、ヘッダの一覧の 8 を写す。スクリプトに
  手を入れていなければファイルごと置き換えてよい
- `MAINTAINING/README.md` … 「コードの覚書とは別物」の項目の、参照規律の括弧書きを
  ガードレールファイルの言い方にした。展開先へは括弧書きを置き換えるだけでよい
- `MAINTAINING/edit-maintainings.md` … 出自の節に「構成は layout.md の 1 行目にある」行を、
  設計判断と見送ったものにレイヤー構成の項目を足し、チェックリストの言い方を直した
  (layout.md の「展開した後にやること」を指す項目を足した)。展開先へは、出自の節にその行を
  足し、設計判断と見送ったものの追記をそのまま写す。チェックリストは済んだ項目が消えている
  はずなので触らない
- `UPDATE.md` … 手順 6 に、layout.md の「更新を取り込んだ後にやること」の節があれば行う旨を
  足した。更新の受け箱のスキル一式は、展開先と同じ構成の形で置かれるようになった
- dotfiles 側の `deploy-edit-maintainings.sh` に `--layer` を足した (雛形の外なので、
  展開先へ取り込むものは無い)

## 1.4.0 (2026-10-02)

別のリポジトリで、インフラ構成の README と CLAUDE.md (117KB) から MAINTAININGS へ大量に
移したときの摩擦が出どころ。CLAUDE.md からのポインタ (「消す前に読め」の入口) が切れても
どの検査にも掛からず、移した後に落としたものが無いかの確かめ方も無く、その場で
即興していた。

- `edit-maintainings/references/maintainings-checks.sh` … 検査 8 (MAINTAININGS の親
  ディレクトリにある CLAUDE.md の `MAINTAININGS/file.md` の「引用」の切れ) を足した。
  バッククォートの形とリンクの形の両方を拾い、直前がパスの文字なら別の場所の
  MAINTAININGS として除く。展開先へは `check_claude_pointers` 関数と、ループ内の
  `check_size` の直前の呼び出し 1 行、ヘッダの一覧の 8 を写す。スクリプトに手を
  入れていなければファイルごと置き換えてよい
- `edit-maintainings/references/step2-write.md` … 「参照の書き方」の末尾に、CLAUDE.md
  から指すときの書式 (`MAINTAININGS/` から書く) を足した。展開先へは項目をそのまま追記する。
  展開先の CLAUDE.md が `MAINTAININGS/` を省いた書き方をしているなら、検査 8 が
  照合できないので書式を揃える
- `edit-maintainings/references/step3-verify.md` … 検査の一覧を 8 つにした (「検査するのは…」の
  2 行を置き換える)。「見出しを改名・移動したら」の最後の 1 文を、網の範囲が隣の
  CLAUDE.md まで広がったことに合わせて直した。「既存の文書から移したら」の節 (消した行の
  識別子が移した後に残っているかの突き合わせ) を、その直後に足した。「参照規律」に
  「(またはその代わりのフック)」を足した
- `edit-maintainings/references/step1-target.md` … 関門の末尾 (「MAINTAININGS にしか
  書いていない仕様を作らないこと」の直前) に、既存の文書から移すときも段落ごとに関門を
  通す段落を足した。展開先へはそのまま挿す
- `edit-maintainings/references/new-app-template.md` … 3 の末尾に、テストの仕組みが無い
  場所では pre-commit フックで代わりにできることと、その弱点 (clone ごとの有効化・
  ステージされたものしか見ない・作業ツリーを見るモードが要る) を足した。展開先で 3 を
  書き換えているなら、趣旨が入っているかを確かめるだけでよい

## 1.3.0 (2026-09-28)

CLAUDE.md は毎セッション文脈に載る恒久的な税で、規則が増えるほど 1 つ 1 つの効き目も
薄まるのに、肥大に気付く仕組みが無かった。MAINTAININGS の行数報告 (検査 6) と同じ
「合否にしない報告」の引き金を足した。

- `edit-maintainings/references/maintainings-checks.sh` … 検査 7 (リポジトリ直下の
  CLAUDE.md が 100 行以上のときの行数の報告。閾値は決めの問題) を足した。位置は
  git のルートで決めるので、git の外では黙って飛ぶ。展開先へはループ後の
  CLAUDE.md のブロックとヘッダの一覧の 7 を写す。スクリプトに手を入れていなければ
  ファイルごと置き換えてよい
- `edit-maintainings/references/step3-verify.md` … 「機械検査」の検査の一覧を
  7 つに更新した。1.1.0 で検査 6 を足したときに、ここが 5 つのまま更新漏れして
  いたのも同時に直した。展開先へは「検査するのは…」からの 2 行を置き換える

## 1.2.1 (2026-09-28)

dotfiles 側で配布関連のスクリプトを `scripts/skill-dist/` に集めたのに合わせ、
`MAINTAINING/edit-maintainings.md` の展開スクリプトへの言及を新パスに直した。
挙動は変わらない。展開済みのリポジトリでは、生成時に焼き込まれた旧パスを
直す必要はない (展開の経緯の記述で、更新の取り込みには効かない)。

## 1.2.0 (2026-09-28)

Step 1 の関門は 3 つの行き先 (README・見た目の文書・CLAUDE.md) を持つが、判別の問いが
あるのは README 行きだけで、CLAUDE.md 行きは「作業上の注意」という括りしか無かった。
規則が MAINTAININGS に落ちる・経緯が CLAUDE.md に載る、の取り違えを関門で止められない
ので、対になる問いを足した。

- `edit-maintainings/references/step1-target.md` … 関門の CLAUDE.md の行に判別の問い
  「読み手 (Claude) の次の行動が変わるか」を足した (変わるなら規則で CLAUDE.md、
  「なぜそう決めたか」だけなら記録で MAINTAININGS、両方あるなら分けて置く。CLAUDE.md は
  毎セッション文脈に載るので経緯を書くと恒久的な税になる)。adapt 済みの展開先へは、
  関門の「Claude への作業上の注意 → CLAUDE.md」の行をこの内容で置き換えるだけでよい

## 1.1.0 (2026-09-28)

覚書が積み重ねで増える一方だったので、畳む規則を入れた。dotfiles 側の覚書で squash を
1 回実施した実測 (664 行 → 453 行。吸収済みの経緯をポインタと固有の判断に縮める) が
出どころ。読者が節単位で `rg` する MAINTAININGS では、サイズより「古い結論が現在形の
まま残る」害の方が大きいので、規則の核は「結論が変わったら節をその場で書き直す」。

- `edit-maintainings/references/step2-write.md` … 「畳む規則 (増やしっぱなしにしない)」の
  節を「体裁の規則」と「参照の書き方」の間に足した (結論が変わったら節を書き直す /
  コード・テスト・検査・README に吸収されたら縮める / 見送った案・消した決まりは
  実測ごと残す)。adapt 済みの展開先へは、この節をそのまま同じ位置に追記すればよい
  (既存の規則とは独立)
- `edit-maintainings/references/maintainings-checks.sh` … 検査 6 (300 行以上のファイルの
  行数の報告。合否ではなく畳む候補の引き金) を足した。展開先へは `check_size` 関数と
  ループ末尾の呼び出し 1 行、ヘッダの一覧の 6 を写す。スクリプトに手を入れていなければ
  ファイルごと置き換えてよい
- squash の詳細手順 (何をどこへ畳むかの型) はまだ入れていない。実リポジトリの
  MAINTAININGS で 1 回実施してから、次の版で固める

## 1.0.0 (2026-09-28)

初版。別のリポジトリで 2026-09-27 に作った原型を雛形化した。
