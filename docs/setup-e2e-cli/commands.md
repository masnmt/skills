# e2e-cli.sh のコマンド

生成した `e2e-cli.sh` は、`<コマンド> [オプション] [-- playwright の引数...]` の形で呼びます。
一覧は `./e2e-cli.sh help` でいつでも出ます。

## コマンド

| コマンド | すること |
|---|---|
| `init` | E2E の image を作る。冪等で、中身が変わっていなければ何もしない |
| `run` | テストを headless で実行する (既定は dev モード。モードは [使い方](./usage) の「2 つのモード」) |
| `ui` | Playwright UI mode を起動する。`--vnc` を付けると、実行中の headed のブラウザを noVNC で見られる |
| `report` | 直近の HTML レポートと trace を表示する |
| `check` | コミットのスナップショットを build モードで全件テストする (既定は HEAD)。`run` / `ui` が来ると中断する |
| `result` | コミットの `check` の結果を表示する (既定は HEAD)。pass のときだけ終了コード 0 |
| `clean` | 使い捨てのコンテナを消す (既定はこの CLI の分だけ。共有 viewer は残る) |
| `status` | 前提の状態を表示する (agent の自己診断用) |
| `help` | ヘルプ |

`check` / `result` / `--build` は、`E2E_BUILD_MODE=0` の構成では使えません ([--build と check](./build-mode))。

## オプション

| オプション | 意味 |
|---|---|
| `--build` | build と preview の版 (HTTPS) で実行する |
| `--dev` | dev の版で実行する (既定) |
| `--no-deps` | build の版で、依存の再ビルドと起動を省く |
| `--port <n>` | 共有 viewer ([共有 viewer と ui --vnc](./viewer)) がホストに公開する起点のポート (既定 9323。埋まっていたら次の番号へ上げる) |
| `--all` | `clean`: この CLI 以外の E2E のコンテナも消す |
| `--viewer` | `clean`: 共有 viewer も消す (リポジトリ全体に効く) |
| `--images` | `clean`: 古い image も消す |
| `--vnc` | `ui`: テストを headed で動かし、その画面を noVNC で見せる (閲覧専用)。headed かどうかは起動時に決まる |

## 例

```sh
./e2e/e2e-cli.sh run member-payment --reporter=list
./e2e/e2e-cli.sh run --build -- -g '決済開始APIの入力に'
./e2e/e2e-cli.sh run -- --grep @smoke
./e2e/e2e-cli.sh ui --vnc
./e2e/e2e-cli.sh check HEAD
```

## 終了コード

- `run` は Playwright の終了コードをそのまま返します。落ちた spec があれば 0 になりません
- 使い方の誤り (`ui` 以外に `--vnc` を付けた、`--port` に番号を渡さなかった、`E2E_BUILD_MODE=0` で `check` を呼んだ など) は 2 で止まります。1 は「テストが落ちた」と区別できないためです
- `result` は、そのコミットの `check` が pass のときだけ 0 です

## 同時実行の制限

`run` / `ui` / `check` は、同じ CLI で同時に走りません (flock でロックを取ります)。
`check` の最中に `run` か `ui` を始めると、`check` は中断され、結果は cancelled になります。
