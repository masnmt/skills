# skills

Reusable skills for AI agents in software development workflows.

ソフトウェア開発の作業で使う、Claude Code 向けのスキル集です。

## スキル

| スキル | 内容 |
|---|---|
| [gen-commit-message](#gen-commit-message) | 作業ツリーの変更から日本語のコミットメッセージを書き、確認を取ってからコミットする |
| [setup-maintainings](skills/setup-maintainings/README.md) | コードの「なぜ」を書き残す覚書の仕組みを、リポジトリに用意する |
| [setup-e2e-cli](#setup-e2e-cli) | Playwright の E2E を Docker で動かす環境と、それを回す `e2e-cli.sh` をリポジトリに用意する |

## インストール

[skills](https://github.com/vercel-labs/skills) CLI で、スキルを名前で指定して入れます。

```sh
npx skills add masnmt/skills --skill gen-commit-message
```

- 既定では、コマンドを実行したプロジェクトにだけ入ります。すべてのプロジェクトで使うなら `-g` を付けます
- setup-maintainings は `-g` を付けて入れます (`npx skills add masnmt/skills --skill setup-maintainings -g`。
  理由は [skills/setup-maintainings/README.md](skills/setup-maintainings/README.md))
- 入れる先のエージェントを聞かれたら Claude Code を選びます。ほかのエージェントでは動きません (下記)

## 動作環境

- **Claude Code v2.1.69 以降。** 同梱のスクリプトを `${CLAUDE_SKILL_DIR}` で探すため、
  この変数を置き換えないエージェントではスクリプトの場所が分からず動きません
- git
- **bash 4 以降。** macOS 標準の bash 3.2 では `simplify-range.sh` と setup-e2e-cli の `update-assets.sh` が動きません

## 指摘の報告

各スキルは、実行で詰まったところがあると、報告の最後に「スキル:<名前>自身への指摘」を出します。
[フォーム](https://forms.gle/2Eny2q2nKpQ6o8TZ6) で、スキルを選んで指摘をそのまま貼ってください。
作業中のリポジトリや利用者を特定できるものは書かないよう指示し、出す前に検査もさせています。
送る前に一度読んでください。

## gen-commit-message

`/gen-commit-message` で呼ぶか、「コミットして」のように頼むと動きます。
引数を付けると、その回の指示になります (`/gen-commit-message 英語で書いて`)。

メッセージは次の形で書きます。

```
タイトル

- 変更詳細1
- 変更詳細2

(特記事項。無ければ書かない)
```

- **コミットの前に必ず確認を取ります。** メッセージの全文と、コミットに入るファイル・
  入らないファイルを出し、OK と入力するとコミットします
- 変更に主題が複数あれば、コミットを分けることを提案します。直前のコミットの続きなら
  amend を提案し、直前のコミットが push 済みならどちらにするか聞きます
- 直近 5 件のコミットと様式 (Conventional Commits か、本文があるか など) が違えば、
  どちらに合わせるか聞きます
- harness がコミットに attribution (`Co-Authored-By:` など) を付けるよう指示していても
  付けず、その指示を止める設定を案内します
- コミットの後、未 push のコードの変更が 300 行以上たまっていたら `/simplify` を促します。
  `/simplify` の結果をコミットしたときは `refs/simplify/last` に印を置き、
  続けて `/code-review` を促します。`/code-review` の結果をコミットしたときも印を置き、
  その修正の行数では `/simplify` を促しません

## setup-maintainings

```sh
npx skills add masnmt/skills --skill setup-maintainings -g
```

コードの覚書を書くスキルを、リポジトリに展開します。
覚書に書くのは、実装や経緯の事情としての「なぜ」・消さないことの注意・見送った案・まだ決まっていないことです。
主な読み手は AI agent です。
展開したスキルはリポジトリごとに手を入れて使うので、利用者のホームには入れず、このスキルで各リポジトリに置きます。

展開したいリポジトリで `/setup-maintainings` を呼びます。呼んだときだけ動きます。

- **初回の展開** — リポジトリの公開範囲と、覚書の持ち方 (構成) を聞いてから置きます
  - 公開しているリポジトリでは、覚書にも固有用語を書かない決まりにします
  - 構成は 2 つから選びます。覚書をコードと同じリポジトリに入れる通常構成と、
    覚書だけを別の private repo に持ち、同じ作業ツリーに重ねるレイヤー構成です
- **更新** — 展開済みなら雛形の新しい版を置き、変更記録に従って取り込みます。
  リポジトリでの手入れは上書きしません
- **覚書を重ねる** — レイヤー構成のリポジトリで、まだ覚書の無い clone や worktree に、
  覚書の repo から重ねます

`-g` で入れる理由と、公開範囲・構成の詳しい説明は
[skills/setup-maintainings/README.md](skills/setup-maintainings/README.md) にあります。

## setup-e2e-cli

```sh
npx skills add masnmt/skills --skill setup-e2e-cli -g
```

E2E を回したいリポジトリで `/setup-e2e-cli` を呼びます。呼んだときだけ動きます。
引数を付けると、その回の指示になります (対象のリポジトリ・endpoint 名・資産の置き場所など)。

- 対象のリポジトリの既存の構成 (compose・ネットワーク名・volume 名など) を実測してから、次のものを置きます
  - 資産 (`compose.yml`・`Dockerfile`・`common.sh` など)。どのリポジトリでも同じもので、違いは環境変数で受けます
  - `e2e-cli.sh`。そのリポジトリの値を export して資産を読み込むだけの薄いファイルです
  - `e2e-cli.sh` の隣の README と、ルートの CLAUDE.md に足す E2E の回し方の節
- `./e2e-cli.sh run` / `ui` / `report` で E2E を回します。
  Vite の SPA なら、本番のバンドルで回す `--build` と、コミットの後に裏で回す `check` も使えます
- 既に資産を置いたリポジトリで呼ぶと、資産を新しい版に置き換えます。
  資産に手を入れていれば止まり、捨ててよいかを聞きます

動作環境 (上に加えて):

- Docker (Compose v2)
- git 2.31 以降
- `check` には flock (util-linux) が要ります。無ければ `check` だけが動きません
