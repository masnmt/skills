# 導入方法

[skills](https://github.com/vercel-labs/skills) CLI で、3 つのスキルをまとめて扱う例です。
スキルごとの入れ方は、各スキルの「使い方」にあります
([コミットスキル](/gen-commit-message/usage)・[覚書スキル](/setup-maintainings/usage)・[E2E スキル](/setup-e2e-cli/usage))。

## インストール

```sh
npx skills add masnmt/skills --skill '*' -g
```

- `--skill '*'` で、このリポジトリのスキルを全部入れます
- **入れる先のエージェントを聞かれたら、Claude Code を選びます。** ほかのエージェントでは動きません ([動作環境](./requirements))
- `-g` を付けると利用者のホームに入り、すべてのプロジェクトで使えます。
  Claude Code だけを選ぶと `~/.claude/skills/` に置かれます。ほかのエージェントも一緒に選ぶと `~/.agents/skills/` に置かれ、各エージェントのディレクトリから指されます
- **覚書スキルと E2E スキルは `-g` で入れます。** どちらもほかのリポジトリに仕組みを置くスキルで、プロジェクトに入れると、スキル自体が置いた先のリポジトリの追跡ファイルになります。
  コミットスキルは、プロジェクトにだけ入れることもできます

入れたら、新しいセッションで `/gen-commit-message` のように、スキルの名前が補完に出ることを確かめます。

### 版を固定して入れる

スキルの版ごとに、タグ `<スキル名>-v<版>` があります (例: `gen-commit-message-v1.5.0`)。
タグを `#` の後ろに付けると、その版で入れられます。

```sh
npx skills add 'masnmt/skills#gen-commit-message-v1.5.0' --skill gen-commit-message
```

- **`@` ではなく `#` で書きます。** `masnmt/skills@gen-commit-message-v1.5.0` は、`gen-commit-message-v1.5.0` という名前のスキルを探しに行きます。
  skills CLI が `@` の後ろをタグとして読むのは、`v1.2.3` の形のときだけです
- zsh では `#` が記号として読まれることがあるので、全体を引用符で囲みます
- **版を固定したスキルは、アップデートしても上がりません。** CLI は入れたときのタグを覚えていて、アップデートでも同じタグを取りに行きます。
  上げるときは、新しいタグか、タグを付けずに入れ直します

## アップデート

```sh
npx skills update gen-commit-message setup-maintainings setup-e2e-cli -g
```

- タグを付けずに入れたスキルは、main の先頭に上がります
- 各スキルの版と変更の内容は、GitHub の [Releases](https://github.com/masnmt/skills/releases) と、スキルのディレクトリの `CHANGELOG.md` にあります
- 覚書スキルと E2E スキルは、リポジトリに置いた仕組みの更新もスキルが行います。
  先にスキルをアップデートしてから、置いた先のリポジトリで呼び直します
  ([覚書スキルの更新の取り込み](/setup-maintainings/update)・[E2E スキルの資産の更新](/setup-e2e-cli/update))

## アンインストール

```sh
npx skills remove gen-commit-message setup-maintainings setup-e2e-cli -g
```

スキルを消しても、覚書スキルと E2E スキルがリポジトリに置いたものは残ります。
置いたものはそのリポジトリの持ち物なので、要らなければリポジトリの側で消します。
