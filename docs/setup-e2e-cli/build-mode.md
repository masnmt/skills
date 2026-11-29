# --build と check

## --build

`run --build` は、アプリを本番のバンドルで配信してテストします。
資産の `compose.yml` の 3 つのサービスが、順に受け持ちます。

1. `app-build` が dist を作る
2. `preview` が 1 つのコンテナで配信する
3. `caddy-preview` が HTTPS で終端する (`tls internal`)

dev サーバーでは出ない、本番のバンドルにだけ出る不具合を拾うためのモードです。
Vite の SPA のように「dist を作って 1 つのコンテナで配信する」アプリにしか当てはまりません。

## check

`check <コミット>` は、コミットの**スナップショット**を build モードで全件テストします (既定は HEAD)。
コミットの後に裏で回し、push の前に `result` で結果を見る使い方です ([Claude Code での回し方](./with-claude))。

- スナップショットは `git worktree` で `.worktrees/` の下に作ります。作業ツリーを使わないので、検査の最中に編集しても混ざりません
- `run` / `ui` が来ると中断し、結果は cancelled になります。より新しいコミットの `check` が来ると、古い方は skipped になります
- 結果は `result <コミット>` で見ます。pass のときだけ終了コード 0 です

`check` に要るもの:

- `.worktrees/.gitignore` (中身は `*` と `!.gitignore`)。スナップショットが無視されていなければ止まります
- `E2E_SRC` と `E2E_DEPS_DIR` がリポジトリの中にあること。スナップショットの側へ付け替えるためです
- flock (util-linux)

### .gitignore されたファイル

スナップショットは `git worktree` なので、`.gitignore` されたファイルは入りません。
build に要るもの (`.env.e2e` など) は、`E2E_CHECK_COPY` にリポジトリのルートからの相対パスを空白で区切って書きます。
`..` を含むパスと絶対パスは受け付けません。

## `E2E_BUILD_MODE=0` の構成

アプリサーバーや DB が要るアプリでは、`E2E_BUILD_MODE=0` にします。

- `--build` / `check` / `result` は、入口で理由を出して終了コード 2 で止まります
- `status` が `node_modules` の volume の行を出さなくなります。使わない volume が「無い」と出て、直すべきものに見えるのを防ぐためです
- CLAUDE.md の節から、`check` と `result` の話が無くなります
