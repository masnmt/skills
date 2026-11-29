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
- `-g` を付けると利用者のホームに入り、すべてのプロジェクトで使えます。`~/.agents/skills/` に置かれ、`~/.claude/skills/` から指されます
- **覚書スキルと E2E スキルは `-g` で入れます。** どちらもほかのリポジトリに仕組みを置くスキルで、プロジェクトに入れると、スキル自体が置いた先のリポジトリの追跡ファイルになります。
  コミットスキルは、プロジェクトにだけ入れることもできます

入れたら、新しいセッションで `/gen-commit-message` のように、スキルの名前が補完に出ることを確かめます。

## アップデート

```sh
npx skills update gen-commit-message setup-maintainings setup-e2e-cli -g
```

- 各スキルの版は、スキルのディレクトリの `VERSION` にあります
- 覚書スキルと E2E スキルは、リポジトリに置いた仕組みの更新もスキルが行います。
  先にスキルをアップデートしてから、置いた先のリポジトリで呼び直します
  ([覚書スキルの更新の取り込み](/setup-maintainings/update)・[E2E スキルの資産の更新](/setup-e2e-cli/update))

## アンインストール

```sh
npx skills remove gen-commit-message setup-maintainings setup-e2e-cli -g
```

スキルを消しても、覚書スキルと E2E スキルがリポジトリに置いたものは残ります。
置いたものはそのリポジトリの持ち物なので、要らなければリポジトリの側で消します。
