# 環境変数渡しの可否（Compose）

Docker 29.7.2 / Compose v5.5.0 で `docker compose config` を流して確認した結果（実測）。
**資産（compose.yml）を書き換えずに使い回すには、可変値をすべてここに載る形で渡す必要がある。**

## 通るもの

| 項目 | 実測 |
|---|---|
| `name:`（プロジェクト名） | `${E2E_PROJECT}` が解決される |
| `networks.default.name` + `external: true` | 解決される |
| `volumes.<v>.name` + `external: true` | 解決される |
| `container_name` | 解決される |
| `entrypoint`（**文字列で渡す**） | `npm run build:ci` → argv 3 要素に分解される |
| `ports` | `"${E2E_PORT}:${E2E_PORT}"`（1.4.0 で資産からは消えた。viewer が集約するため） |
| `networks.default.aliases` | 解決される |
| `profiles` | `["${E2E_PROFILE}"]` |
| `image` / `build.context` / `build.dockerfile` | スカラなので通る |
| `${X:-既定}` / `${X:?エラー文}` | どちらも効く |

## 通らないもの

| 項目 | 実測のエラー |
|---|---|
| **`depends_on` のサービス名（キー）** | `services.b.depends_on additional properties '${E2E_DEP:-a}' not allowed` |
| ブロックごとの出し分け（`depends_on` の有無・サービスの増減） | 変数では不可。`profiles` だけが手段 |
| **`profiles` で使わないサービスの `${X:?}` を省く** | `--profile test` でも `services.app-build.entrypoint` 等が 7 件エラー |
| 変数 1 個を複数の environment 項目や YAML リストへ展開 | スカラ位置にしか効かない |

**`profiles` は補間より後に効く。** 絞り込みで外れるサービスの `${X:?}` も読み込みの
時点で必ず要る（実測。`--profile test` だけを使う構成でも `E2E_NODE_IMAGE` /
`E2E_BUILD_CMD` / `E2E_PREVIEW_CMD` / `E2E_NODE_MODULES_VOLUME` / `E2E_ASSETS` が要った）。
**使わない機能の変数にも値を置くこと。** ただし `external: true` の volume は *値* が
要るだけで、**その volume が実在する必要は無い**（使うサービスを起こしたときに初めて
解決される。実測）。

**`depends_on` が補間できないことは実害にならない。** サービス名は固定でよく（可変なのは中身）、
むしろ **`depends_on` を使わず起動順序を呼び出し側スクリプトに持たせる**ほうが良い:

- dev 版の対象アプリは**別 compose プロジェクト**のサービスで、そもそも `depends_on` で参照できない
- 資産を別の場所へ移しても compose 側の変更が要らなくなる
- 疎通ポーリングは `condition: service_started`（プロセスが起きただけ）より保証が強い

## 最大の落とし穴: 相対パスの基準ディレクトリ

**共有 `compose.yml` を `-f` で外から指すと、bind mount の相対パスは
*compose ファイル側のディレクトリ* を基準に解決される**（実測）。
`proj/` から `../shared/compose.yml` を指し `E2E_SRC=./relative` を渡すと `shared/relative` になった。

対処は 2 つあり、**両方使う**:

- 対象リポジトリのパスは**絶対パス**を環境変数で渡す
- `docker compose --project-directory "$REPO_ROOT"` を付ける（実測で基準が移った）

これを守れば、**1 つの compose.yml を別々のリポジトリから使っても**プロジェクト名・
ネットワーク・bind mount 元がそれぞれ正しく解決される（`repoa` / `repob` で実測。並走も可）。

## volume の subpath

対象アプリが `node_modules` と npm キャッシュを 1 つの volume に同居させている構成では、
`volume: { subpath: node_modules }` の指定が要る。**忘れると volume のルートがマウントされ、
`vue-tsc: not found` のような形で失敗する**（実測で踏んだ）。

## Caddyfile も汎用化できる

Caddy 自身が `{$VAR:既定}` を起動時に展開するので（compose の補間ではない）、
`{$E2E_PREVIEW_HOST:preview.test} { reverse_proxy {$E2E_PREVIEW_UPSTREAM:...} }` と書いて
`environment:` で渡せばよい。`caddy adapt` で解決を確認できる。
