# 導入方法

[skills](https://github.com/vercel-labs/skills) CLI で、全部のスキルをまとめて扱う例です。
スキルごとの入れ方は、各スキルの「使い方」にあります
([コミットスキル](/gen-commit-message/usage)・[PR スキル](/gen-pr-message/usage)・[覚書スキル](/setup-maintainings/usage)・[E2E スキル](/setup-e2e-cli/usage)・[HTTPS スキル](/setup-local-https/usage)・[グラフ開発スキル](/setup-agent-graph/usage))。

## インストール

```sh
npx skills add masnmt/skills --skill '*' -g
```

- `--skill '*'` で、このリポジトリのスキルを全部入れます
- **入れる先のエージェントを聞かれたら、Claude Code を選びます。** ほかのエージェントでは動きません ([動作環境](./requirements))
- `-g` を付けると利用者のホームに入り、すべてのプロジェクトで使えます。
  Claude Code だけを選ぶと `~/.claude/skills/` に置かれます。ほかのエージェントも一緒に選ぶと `~/.agents/skills/` に置かれ、各エージェントのディレクトリから指されます
- **名前が `setup-` で始まるスキルは `-g` で入れます。** どれもほかのリポジトリに仕組みを置くスキルで、プロジェクトに入れると、スキル自体が置いた先のリポジトリの追跡ファイルになります。
  コミットスキルと PR スキルは、プロジェクトにだけ入れることもできます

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
npx skills update gen-commit-message gen-pr-message setup-maintainings setup-e2e-cli setup-local-https setup-agent-graph -g
```

- タグを付けずに入れたスキルは、main の先頭に上がります
- 各スキルの版と変更の内容は、GitHub の [Releases](https://github.com/masnmt/skills/releases) と、スキルのディレクトリの `CHANGELOG.md` にあります
- 覚書スキル・E2E スキル・グラフ開発スキルは、リポジトリに置いた仕組みの更新もスキルが行います。
  先にスキルをアップデートしてから、置いた先のリポジトリで呼び直します
  ([覚書スキルの更新の取り込み](/setup-maintainings/update)・[E2E スキルの資産の更新](/setup-e2e-cli/update)・[グラフ開発スキルの更新](/setup-agent-graph/usage#更新する))
- HTTPS スキルが生成したファイルは、そのリポジトリのものです。スキルを上げても変わりません。
  生成したリポジトリで呼び直すと、既にある環境を見て、直すかを聞きます ([使い方](/setup-local-https/usage))

### 更新を知らせる

skills CLI は、スキルの新しい版が出ても知らせません。
Claude Code の SessionStart フックで週に 1 回 `npx skills check -g` を流すと、更新があったときに Claude Code の起動時に知らせます。
入れるかどうかは任意です。

次のスクリプトを `~/.claude/hooks/skills-update-check.sh` に置きます。

<<< @/guide/skills-update-check.sh

`~/.claude/settings.json` に、次のフックを足します。
ほかのフックがすでにあれば、`hooks` の中の `SessionStart` の配列に足します。
`bash` で呼ぶので、スクリプトに実行の権限は要りません。

```json
{
  "hooks": {
    "SessionStart": [
      {
        "matcher": "startup",
        "hooks": [
          { "type": "command", "command": "bash \"$HOME/.claude/hooks/skills-update-check.sh\"" }
        ]
      }
    ]
  }
}
```

- 確かめるのは、新しいセッションを始めたときだけです (`--resume` や `/clear` では確かめません)。
  前に確かめてから 7 日たっていなければ、何もしません。記録は `~/.cache/skills-update-check/` に置きます
- 確かめる処理は裏で流すので、起動は待たされません。
  そのかわり、更新を知らせるのは、確かめた次の起動のときです。知らせるのは 1 回だけで、上げなければ次の週にまた知らせます
- `setup-` で始まるスキルに更新があれば、設定したリポジトリでそのスキルを呼び出すと、そこに置いたものも更新されることも添えます。
  名前だけで見分けるので、ほかのリポジトリから入れた `setup-` で始まるスキルにも添えます
- 見るのは `-g` で入れたスキルの全部で、ほかのリポジトリから入れたスキルも含みます。
  プロジェクトに入れたスキルは見ないので、そのプロジェクトで `npx skills check -p` を流します
- 版を固定して入れたスキルは、新しい版が出ても知らせません。`skills check` は、入れたときのタグと比べます
- `npx` (Node.js) が無ければ、何もしません。skills CLI の利用状況の送信は、`DISABLE_TELEMETRY=1` で止めています
- やめるときは、`settings.json` からフックを外し、スクリプトと `~/.cache/skills-update-check/` を消します

## アンインストール

```sh
npx skills remove gen-commit-message gen-pr-message setup-maintainings setup-e2e-cli setup-local-https setup-agent-graph -g
```

スキルを消しても、名前が `setup-` で始まるスキルがリポジトリに置いたものは残ります。
置いたものはそのリポジトリの持ち物なので、要らなければリポジトリの側で消します。
