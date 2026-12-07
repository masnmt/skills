---
name: setup-maintainings
description: リポジトリに edit-maintainings スキル (コードの「なぜ」を MAINTAININGS/ に書き残す決まりと機械検査) を展開する。展開済みなら雛形の新しい版を取り込む。覚書を別の private repo に持つレイヤー構成では、チームメンバーの clone や worktree に覚書を重ねる。
disable-model-invocation: true
allowed-tools: ["Bash", "Read", "Edit", "Write"]
# 一言でいうと「edit-maintainings の展開と更新」のスキル。
#
# **disable-model-invocation を外さないこと。** 展開は .claude/skills/ にファイルを置き、
# レイヤー構成では .git/ の中に別の git dir を作り、.git/config と pre-commit フックを書き換える。
# 利用者が /setup-maintainings で呼んだときだけ動かす。
#
# **model と effort を書かないこと。** 作業セッションの途中で呼ばれることがあり、セッションと
# 違う model への切替はプロンプトキャッシュを無効化して、会話の履歴全体を読み直させる。
#
# Bash は references/deploy.sh と git、Read は template/ と展開したスキルの文書を開くため。
# Edit と Write は、展開後の適応 (ガードレールの文面・MAINTAININGS/ の立ち上げ) と更新の取り込みに要る。
#
# 版はここだけに書き、上げるときは同じ PR で CHANGELOG.md に節を足す (CONTRIBUTING.md の「版」)。
# 雛形の版 (template/edit-maintainings/VERSION。展開先が比べる版) とは別。
metadata:
  version: "1.1.1"
---

# edit-maintainings の展開と更新

コードの覚書 (`MAINTAININGS/`) を書くスキル edit-maintainings を、作業中のリポジトリに展開する。
展開したスキルはそのリポジトリのもので、リポジトリに合わせて手を入れて使う (adapt)。
雛形の新しい版は上書きせず、変更記録に従って取り込む。

引数が指定されていたら、その回の指示として扱う。

`references/` と `template/` は `${CLAUDE_SKILL_DIR}/` の下を指す。作業ディレクトリからの相対パスではない。

## 1. 状態を見る

**対象はリポジトリのルート (`git rev-parse --show-toplevel`)。** サブディレクトリにいてもルートに展開する
— `.claude/skills/` はルートにあって初めてスキルとして読まれる。git リポジトリの外なら止まって伝える。

`${CLAUDE_SKILL_DIR}` が対象のリポジトリの中にあれば、このスキルがプロジェクトに入っている。
対象の追跡ファイルになるので、`npx skills add masnmt/skills --skill setup-maintainings -g` で入れ直すよう伝える (続けてよい)。

```bash
ls -d "$(git rev-parse --show-toplevel)/.claude/skills/edit-maintainings"
"${CLAUDE_SKILL_DIR}/template/layer/attach.sh" --repo-layered "$(git rev-parse --show-toplevel)"; echo "exit=$?"
```

- `edit-maintainings` がある → 展開済み。3 へ
- 無く、`attach.sh --repo-layered` が 0 → レイヤー構成の repo だが、この作業ツリー (worktree) には覚書が重なっていない。4 へ
- 無く、1 → 2 へ

## 2. 初回の展開

**先に構成を聞き、通常構成かレイヤー構成が選ばれたら公開範囲を聞く。どちらも勝手に決めないこと。**
「チームの覚書 repo に加わる」なら展開しないので、公開範囲は聞かない (聞いても答えの使い道が無い)。

構成は後から変えられない (通常構成からレイヤー構成への移行は扱わない。覚書が公開の履歴に残るので隠せない)。

- **通常構成** — 覚書をコードと同じリポジトリにコミットする。覚書が読まれてよいリポジトリ (private や社内) 向け
- **レイヤー構成** — 覚書だけを別の private repo に持ち、同じ作業ツリーに重ねる。
  公開リポジトリで、覚書はチームの中だけで共有したいとき向け。
  公開していなくても、既存のリポジトリを汚したくない (覚書のファイルやコミットを足したくない・足せない) ときも向く。
  覚書のコミットは `git mt` で別に行い、覚書を置く private repo を利用者が用意する
- **チームの覚書 repo に加わる** — 誰かがこのリポジトリをレイヤー構成で使い始めているなら、展開はしない。4 へ。
  手元の clone からは見分けられない (公開側には目印を置かない) ので、この選択肢を必ず出す

公開範囲は、覚書に固有用語 (顧客・取引先・社内のプロジェクトやホストの名前・人名など) を書いてよいかを決める。
答えに合わせた段落が、展開するスキルの `references/step2-write.md` の「書かないもの」に入る。

- **公開している (公開する予定がある)** → `--public`。覚書にも固有用語を書かず、一般用語に置き換える。
  レイヤー構成で覚書を private repo に持つ場合も同じ
- **公開していない** → `--private`。固有用語をそのまま書いてよい。公開することになったら、その前に覚書の扱いを決める

答えに合わせて流す (公開範囲は `--public` か `--private` のどちらかが要る。レイヤー構成なら `--layer` も付ける)。

```bash
"${CLAUDE_SKILL_DIR}/references/deploy.sh" [--layer] <--public か --private> "$(git rev-parse --show-toplevel)"
```

- **0 なら、出力の「次にやること」を続けて行う。** `.claude/skills/MAINTAINING/edit-maintainings.md` のチェックリストで、
  中で指している手順は展開した `.claude/skills/edit-maintainings/references/` にある。
  `MAINTAININGS/` の置き場所や覚書 repo の URL など、リポジトリの事情で決まるものは利用者に聞く
- **1 なら、出力の理由をそのまま見せて止まる。** レイヤー構成で公開側に持ち物や言及があると止まる (覚書の存在が公開されるため)
- 「注意:」で始まる行 (別のフックがあって入れなかった など) は、報告に含める

**コミットと push は利用者の確認を取ってから。** 通常構成では置いたファイルを公開側でコミットする。
レイヤー構成は `.claude/skills/edit-maintainings/references/layout.md` の「展開した後にやること」に従う
(remote を足し、チェックリストを消してから `git mt` でコミットする。覚書 repo への push はその後で、報告の利用者に残る作業に挙げる)。

## 3. 更新

`--layer` も公開範囲も付けない。構成はスクリプトが覚書レイヤーの有無で判定し、公開範囲は展開先の step2 の段落にもう入っている (付けると止まる)。
公開範囲が変わったと言われたら、展開先の `references/step2-write.md` の「書かないもの」の段落を、`template/disclosure/` の該当する版に書き換える。
非公開から公開に変わるなら、既にある覚書の固有用語も洗って利用者に見せ、置き換えるか (通常構成なら履歴をどうするかも) を決めてもらう。

```bash
"${CLAUDE_SKILL_DIR}/references/deploy.sh" "$(git rev-parse --show-toplevel)"
```

- **「新版 (…) を置いた」** → 続けて `.claude/skills/edit-maintainings/_version-<版>/UPDATE.md` の手順で取り込む。
  丸ごと上書きしないこと (展開先の adapt が消える)
- **「同版」** → 何もしない。「取り込み残りがある」も出たら、その `_version-<版>/` を取り込むか消すかを利用者に聞く
- **「展開先の方が新しい」** → このスキルが古い。`npx skills update setup-maintainings -g` で更新してから呼び直すよう伝えて止まる

## 4. 覚書レイヤーを重ねる (チームメンバー・worktree)

レイヤー構成のリポジトリで、この作業ツリーにまだ覚書が無いとき。**展開スクリプトは流さない** — 空の覚書レイヤーを作ると、チームの覚書と別のものになる。

手順は `template/layer/layout.md` の「チームメンバーの導入」。

1. 覚書 repo の URL を利用者に聞く
2. 一時ディレクトリに clone する (`git clone <覚書 repo> <一時ディレクトリ>`)
3. clone の中の `.claude/skills/edit-maintainings/layer/attach.sh` に、対象のルートを渡して流す。
   このスキルの `template/` の attach.sh ではなく clone の方を使う (チームが取り込んでいる版に揃う)
4. 一時ディレクトリを消す

## 報告

置いたもの・入れたフック・`.git/config` に足した alias (レイヤー構成の `git mt`)・コミットしたかどうかを書く。
利用者に残る作業 (push・チームメンバーへの案内・チェックリストの残り) を最後に並べる。
その後ろに、あれば下の「スキル自身への指摘」を出す。

## スキル自身への指摘

**この実行で詰まったところがあれば、報告の最後に出す (途中で止まったときも)。** 摩擦は使った実行にしか見えず、その場で言わないと次の実行で同じところで詰まる。
スキルのファイル (`template/` を含む) は自分で直さない (直すかどうかは管理者が決める)。

- この実行で実際に起きたことだけ書く。「こうだったら不便そう」は書かない
- 無ければ何も出さない。書くことを探さない
- 1 件は 3 段落。`直す先:` / `起きたこと:` / `直し方:` で始める。
  段落の間は空行で区切る。起きたことと直し方は、文がいくつになってもよい
- **直す先はスキルの中のパスで書く** (`references/deploy.sh`・`template/UPDATE.md`)。
  展開先の `.claude/skills/edit-maintainings/` で見つけたものは、雛形の同じファイルにもあるときだけ `template/` の側で書く。
  adapt で入ったところはそのリポジトリの事情なので出さない
- **作業中のリポジトリと利用者を特定できるものを書かない。** 指摘はフォームでスキルの管理者へ送られ、作業中のリポジトリの外へ出る。
  当たるのは、リポジトリ・案件・顧客や取引先・人の名前、作業中のリポジトリのファイル名・ブランチ名、社内の URL・ホスト名・パス (覚書 repo の URL を含む)、メールアドレス・アカウント ID。
  エラー文やコマンドを写すときは、その語だけを `<作業中のリポジトリのファイル>` `<覚書 repo>` のように伏せ、残りは原文のまま写す。
  秘密 (パスワード・トークン・秘密鍵) はどこにも写さない
- 2 件目からは `---` の行を挟んで、同じ枠に続ける

出す前に、枠の中身を `feedback-check.sh` に渡す (作業中のリポジトリで流す)。特定できそうなものを拾い、行番号を付けて出す。

```bash
bash "${CLAUDE_SKILL_DIR}/references/feedback-check.sh" [<語>...] <<'FEEDBACK'
（枠の中身）
FEEDBACK
```

`<語>` には、環境から取れない固有名 (この作業で目にした案件名・顧客名など) を渡す。
拾った行は伏せて流し直す。残してよいのは、外の人が読んでも特定できないと判断したもの (`http://localhost` など) だけ。終了 0 なら何も拾っていない。

見出し・枠・最後の 1 行は下記のとおりに出す。
枠に入れるのは、段落が繋がったり崩れたりせず、そのままフォームに貼れるようにするため。

````markdown
## スキル:setup-maintainings自身への指摘

```text
直す先: references/deploy.sh

起きたこと: （この実行で何が起きたか）

直し方: （どう直すか）
```

以上を https://forms.gle/2Eny2q2nKpQ6o8TZ6 で報告してください。
````
