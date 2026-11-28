# skills

Reusable skills for AI agents in software development workflows.

ソフトウェア開発の作業で使う、Claude Code 向けのスキル集です。

## スキル

| スキル | 内容 |
|---|---|
| [gen-commit-message](#gen-commit-message) | 作業ツリーの変更から日本語のコミットメッセージを書き、確認を取ってからコミットする |
| [setup-maintainings](skills/setup-maintainings/README.md) | コードの「なぜ」を書き残す覚書の仕組みを、リポジトリに用意する |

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
- **bash 4 以降。** macOS 標準の bash 3.2 では `simplify-range.sh` が動きません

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
