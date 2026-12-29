# 構成: レイヤー (覚書を別の private repo で持ち、公開 repo の作業ツリーに重ねる)

覚書の持ち方 (構成) によって変わる決まりだけを、このファイルに集めてある。
展開するときに構成に合った版がここに置かれるので、ほかの `references/` は構成を問わずこのファイルを指す。

## この構成のしくみ

**公開 repo の作業ツリーに、覚書だけを持つ別の git リポジトリ (覚書レイヤー) を重ねている。**
覚書レイヤーの git dir は `.git/layers/maintainings.git` (worktree では `.git/layers/worktrees/<worktree の名前>.git`) で、作業ツリーは公開 repo と同じものを使う。
覚書レイヤーが持つのは、各所の `MAINTAININGS/`・`.claude/rules/maintainings.md`・`.rgignore`・このスキル (`.claude/skills/edit-maintainings/`)・その設計記録。
公開 repo からは `.git/info/exclude` でこれらが見えず、公開されない。
覚書レイヤーからは、自分の持ち物以外が見えない (覚書レイヤーの git dir の `info/exclude`)。
`rg` は `.rgignore` の再包含で覚書も検索する (`.claude/rules/maintainings.md` は隠しディレクトリにあるので `--hidden` を付けたときだけ)。

**1 つのパスを両方のレイヤーで持たないこと。** checkout のたびに互いを上書きし合って壊れる。

## ガードレールファイル

**リポジトリ直下の `.claude/rules/maintainings.md`。**
覚書レイヤーが持ち、Claude Code が毎セッション読み込むので、スキルが呼ばれていない作業中にも効く。
置くのは次の 2 つ。

- ガードレール (文面は下の「ガードレールの文面」)
- 規則から根拠の節を指すポインタ

**公開側の CLAUDE.md には、覚書に触れることを何も書かない。**
公開してよい規則は CLAUDE.md に書いてよいが、根拠へのポインタは付けず、ポインタだけをこちらに置く
(`` CLAUDE.md の「テストの DB」の根拠は `MAINTAININGS/common.md` の「テストの DB」 `` のように)。
公開したくない規則は、規則ごとこちらに置く。

**ポインタはリポジトリのルートから書く:** `` `MAINTAININGS/common.md` の「テストの DB」 ``、`` `apps/web/MAINTAININGS/form.md` の「確認画面」 ``
(リンクの形 `[…](apps/web/MAINTAININGS/form.md) の「…」` でもよい)。
英語で書くなら `` `MAINTAININGS/common.md`, "Test DB" ``。
Step 3 の検査 8 がこの形を照合する。
ルートからの道筋を省くと照合の網から外れ、改名で黙って切れる。

## ガードレールの文面

- 設定やコードを消したり既定に戻したりする前に、近くの `MAINTAININGS/` の該当ファイルを読むこと
  (どのファイルに何があるかは、その `MAINTAININGS/README.md`)
- 公開側で追跡されるファイル (CLAUDE.md・README・コードのコメントなど) から覚書に触れないこと。
  覚書を指すのはこのファイルだけ。書き足す・新設・改名するときは `edit-maintainings` スキルを使うこと
- 覚書のコミットは `git mt` で行うこと (公開側の `git status` には出ない)

## 参照規律

**公開側で追跡されるファイルに、覚書の存在が 1 か所も現れないこと。**
見るのは、追跡ファイルのパスにも中身にも語 `maintainings` (大文字小文字を問わない) が現れないこと。
覚書レイヤーの持ち物はどれもパスか中身にこの語を含むので、持ち物を公開側へ混ぜたときもこれで止まる。
公開側の pre-commit フックが止める (中身は `.claude/skills/edit-maintainings/layer/pre-commit.sh` の写し)。
コミットせずに確かめるときは `.claude/skills/edit-maintainings/layer/pre-commit.sh --worktree` を流す。
このスキルの検査では見ない (フックと二重にしない)。

**逆向きに、覚書レイヤーには持ち物しか入れない。**
覚書レイヤーの pre-commit フック (中身は `layer/layer-pre-commit.sh` の写し) が、持ち物の一覧に当たらないパスのコミットを止める。

## 参照規律の仕組みを用意する

`layer/attach.sh` が 2 つのフックを入れている — 公開側の `.git/hooks/pre-commit` と、覚書レイヤーの git dir の `hooks/pre-commit`。
ただし `core.hooksPath` が設定されている・別のフックが既にある、のどちらかなら `attach.sh` は入れずに警告だけ出す。
先頭 2 行目が `# edit-maintainings layer pre-commit` (公開側)・`# edit-maintainings layer owned-only` (覚書レイヤー) でなければ入っていないので、利用者に報告し、既存のフックから呼ぶ形を相談する。

## 書く前にやること

**Step 1 に進む前に、覚書レイヤーを remote に揃える。**
覚書レイヤーは公開側と別の repo なので、公開側を pull しても揃わない。
覚書は別の環境からも push されるので、遅れたまま書くと、古いガードレールと覚書を読んで判断し、remote に既にある修正を重ねて書く (`git mt push` が non-fast-forward で拒まれて初めて気付く)。

1. `git mt fetch` の後に `git mt status -sb` を見る
2. behind なら `git mt pull --rebase --autostash` で揃えてから Step 1 に進む (未 push のコミットも未コミットの覚書も、remote の上に載せ直す)。
   衝突したら止めて利用者に伝える
3. remote が無い・fetch できない (認証やネットワーク) なら、揃えられなかったことを報告に書いて進める

## 覚書のコミット

**覚書の変更は、公開側の `git status` にも、Claude Code が見る git の状態にも出ない。**
コミットは `git mt` (覚書レイヤーを指す alias。公開側の `.git/config` にある) で行う:
`git mt status` / `git mt add <パス>` / `git mt commit` / `git mt push`。
**`git mt add .` や `-A` でまとめて足さない。**
公開側の `.gitignore` の否定パターン (`!.env.example` など) は覚書レイヤーの exclude より強く、公開側の追跡ファイルが `git mt status` に未追跡として出ることがある。
まとめて足すとそれも入る (覚書レイヤーのフックがコミットを止める)。
覚書レイヤーの側では消せない。
否定パターンが公開側の追跡済みのファイルを戻すためだけにあるなら (`*` と `!.gitignore` だけの `.gitignore` など)、公開側でその行を消すと出なくなる。
git は追跡済みのファイルを ignore しないので、追跡は続く (同じものを新しく足すときは `git add -f` が要る)。
ただし公開側のコミットになり、取り込んだ資産の文書がその行を書くよう求めていることもあるので、消すかは利用者に聞く。
コードと同じコミット・PR にはできない。
チームへは、覚書レイヤーの remote (private repo) への push で共有する。
Step 3 の「既存の文書から移したら」の `git diff` は、移し元が覚書レイヤーの持ち物 (`.claude/rules/maintainings.md` など) なら `git mt diff` に読み替える。

## 壊さないための注意

- **公開側で `git clean -fdx` を流すと、覚書のファイルも消える。** 公開側からは ignore されたファイルに見えるため。
  コミット済みなら `git mt checkout -- .` で戻るが、未コミットの書きかけは失われる
- **覚書を公開側に `git add -f` しない。** pre-commit フックが止めるが、`--no-verify` では素通りする
- **`git worktree add` した先には覚書が無い。** その worktree で使うなら、下の「チームメンバーの導入」と同じ手順で、覚書 repo の clone から `attach.sh <worktree のパス>` を流す。
  展開スクリプトや `attach.sh --init` は、空の覚書レイヤーを作らないよう止まる
- **worktree の覚書レイヤーは、`git worktree remove` では消えない。** push していない覚書を失わないよう、`.git/worktrees/` ではなく `.git/layers/worktrees/<名前>.git` に置いてある。
  要らなくなったら手で消す。同じ名前で worktree を作り直すと引き継ぐ
- **`git worktree move` した後は `git mt` が動かない** (覚書レイヤーが古い位置を指している)。
  移した先で `.claude/skills/edit-maintainings/layer/attach.sh --init .` を流すと直る

## 展開した後にやること

展開後のチェックリストから指される。
**チェックリストも覚書レイヤーの持ち物なので、最初のコミットより前に消す。**
コミットの後に消すと、もう一度コミットと push が要る。

1. 覚書 repo (private) を remote に足す (`git mt remote add origin <覚書 repo>`)。
   覚書 repo を作るのは利用者なので、無ければ報告して用意してもらう (remote は後から足してもよい)
2. チェックリストの済んだ項目を消す (この項目も。全部済んだら小見出しごと)
3. 覚書レイヤーに最初のコミットをする。`git mt status` に未追跡で出た持ち物を、パスを指定して足す (`git mt add <パス>…` → `git mt commit`)。
   `git mt add .` は使わない (「覚書のコミット」)

最初のコミットより後に起きることは、チェックリストに入れず、報告で利用者に残る作業として挙げる。

- 覚書 repo への push (`git mt push -u origin HEAD`)
- チームメンバーへ、下の「チームメンバーの導入」を伝えること

## 更新を取り込んだ後にやること

更新の手順 (`_version-<版>/UPDATE.md`) から指される。

- `layer/` のスクリプトを取り込んだら、`.claude/skills/edit-maintainings/layer/attach.sh --init .` を流してフックを入れ直す
- `.claude/skills/edit-maintainings/layer/pre-commit.sh --worktree` が通ることを確かめる
- 取り込んだ変更は `git mt` でコミットする (公開側の `git status` には出ない)
- `layer/` が変わった更新なら、push した後で、チームメンバーにも `attach.sh --init .` を流してもらうよう利用者に伝える。
  フックは写しなので、`git mt pull` では入れ替わらない (古い写しはコミットのたびに注意を出す)

## チームメンバーの導入

覚書 repo (private) に読み書きできるメンバーが、自分の公開 repo の clone に覚書レイヤーを重ねる手順。

1. 覚書 repo を一時的な場所に clone する (`git clone <覚書 repo> <一時ディレクトリ>`)
2. その中の `.claude/skills/edit-maintainings/layer/attach.sh` に、自分の公開 repo の clone のルートを渡して流す
3. 一時ディレクトリを消す (覚書の取り出し元に使っただけで、以降は使わない)

公開側の作業ツリーに同じパスのファイルが既にあれば、`attach.sh` は何も変えずに止まる。
