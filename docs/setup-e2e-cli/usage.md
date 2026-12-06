# 使い方

Playwright の E2E を Docker で動かす環境と、それを回す `e2e-cli.sh` をリポジトリに用意するスキルです。
compose を直接叩く運用をサブコマンド 1 本に畳み、依存を焼き込んだ image で初回のセットアップを無くします。

## 導入方法

5 つのスキルをまとめて入れる手順は [導入方法](/guide/install) にあります。このスキルだけを入れるなら、次のとおりです。

```sh
npx skills add masnmt/skills --skill setup-e2e-cli -g
```

`-g` を付けて、利用者のホームに入れます。ほかのリポジトリに仕組みを置くスキルなので、プロジェクトに入れると、スキル自体が置いた先のリポジトリの追跡ファイルになります。

## 呼び方

E2E を回したいリポジトリで `/setup-e2e-cli` を呼びます。**呼んだときだけ動きます。**
引数を付けると、その回の指示になります (対象のリポジトリ・endpoint 名・資産の置き場所など)。
既に compose で動く E2E があるリポジトリなら、それを読んでから移行します。

## 置かれるもの

| もの | 性質 |
|---|---|
| 資産 (`lib/` の `compose.yml`・`Dockerfile`・`common.sh`・`Caddyfile` など) | どのリポジトリでも同じもの。違いは環境変数で受ける |
| `e2e-cli.sh` | そのリポジトリ固有。値を export して資産を読み込むだけの薄いファイル |
| `e2e-cli.sh` の隣の `README.md` | 人が読む手順 |
| ルートの `CLAUDE.md` に足す節 | Claude への E2E の回し方の指示 ([Claude Code での回し方](./with-claude)) |
| `.worktrees/.gitignore` | `check` がコミットのスナップショットを作る場所を git から隠す (build モードを使う構成だけ) |
| テストのディレクトリの `.gitignore` | コンテナの中の `HOME` (npm と Chromium のキャッシュ) とテストの成果物を git から隠す |
| E2E 専用の dev サービスと mode 別の env | mock (MSW など) を使う構成だけ。既存の compose とアプリに足す |
| E2E 専用の開発スタック | 相乗りできる compose が無い構成だけ。その場で組んでリポジトリに足す |

資産は書き換えずにコピーします。リポジトリごとの違いは `e2e-cli.sh` の環境変数で受けます ([環境変数の契約](./contract))。

## 2 つのモード

| モード | コマンド | 当てはまるアプリ |
|---|---|---|
| dev モード | `run` / `ui` / `report` | どんなアプリでも。起動中の dev サーバーを叩く |
| build モード | `--build` と、その上に乗る `check` | dist を作って 1 つのコンテナで配信する形 (Vite の SPA) |

アプリサーバーや DB が要るアプリ (Laravel・Rails・Django など) では、`E2E_BUILD_MODE=0` にして dev モードだけの構成にします。
どちらに当たるかは、生成の最初に見分けます ([初回の生成](./generate))。

## 更新と 2 本目の追加

- **資産を置いたリポジトリで呼ぶと、資産の更新になります** (`e2e/lib/VERSION` があるとき)。
  作り直しはしません ([資産の更新](./update))
- 2 本目の `e2e-cli.sh` を足すこともできます (endpoint ごと・用途ごと)。資産は共有します

## 詳しく

- [初回の生成](./generate)
- [e2e-cli.sh のコマンド](./commands)
- [Claude Code での回し方](./with-claude)
- [共有 viewer と ui --vnc](./viewer)
- [--build と check](./build-mode)
- [資産の更新](./update)
- [環境変数の契約](./contract)
