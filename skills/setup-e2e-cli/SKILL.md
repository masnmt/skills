---
name: setup-e2e-cli
description: Playwright の E2E 実行環境（Docker）と、それを呼ぶ e2e-cli.sh を生成する。compose を直接叩く運用をサブコマンド 1 本に畳み、依存を焼き込んだイメージで初回セットアップを無くす。E2E 環境の新規作成・既存の compose ベース E2E の整理を依頼されたときに使う。
allowed-tools: ["Bash", "Read", "Write", "Edit"]
# 資産の配置と e2e-cli.sh の新規作成に Write、既存の compose と vite.config /
# playwright.config の修正に Edit、docker と shellcheck に Bash、assets/ と
# references/ の読み込みに Read。
#
# **model と effort を書かないこと。** 公開するスキルで、入れた人全員のモデルと effort を
# 固定することになる。生成物を見せて確認するゲートが複数あるので、弱い出力は素通りしない。
disable-model-invocation: true
# 版はここだけに書き、上げるときは同じ PR で CHANGELOG.md に節を足す (CONTRIBUTING.md の「版」)。
# 資産の版 (assets/VERSION。生成先が突き合わせる契約の版) とは別。
metadata:
  version: "1.2.3"
---

# E2E 実行 CLI の生成

Docker で Playwright を動かす環境を作り、利用者接点を `e2e-cli.sh` 1 本に畳む。
既に compose ベースの E2E がある場合の整理にも使う（その場合は既存を読んでから移行する）。

引数が指定されていたら、それを指示として扱う（対象リポジトリ、endpoint 名、資産の
置き場所など）。指定が無い項目は各 Step の既定に従う。

`assets/` と `references/` は `${CLAUDE_SKILL_DIR}/` の下を指す。作業ディレクトリからの相対パスではない。
`references/` の文書のコマンドにある `<スキルのディレクトリ>` は `${CLAUDE_SKILL_DIR}` に置き換えて実行する。

## 何を作るか

| 成果物 | 性質 |
|---|---|
| 資産（`compose.yml` / `Dockerfile` / `Caddyfile` / `Caddyfile.viewer` / `entrypoint.sh` / `vnc-panel.js` / `common.sh`） | プロジェクト非依存。可変値はすべて環境変数で受ける |
| `e2e-cli.sh` | このリポジトリ固有。export の束と資産の読み込みだけの薄いファイル |
| ルートの `CLAUDE.md` に足す節 | このリポジトリ固有。E2E の回し方の指示。雛形は `assets/claude-md-section.template` |
| `e2e-cli.sh` の隣の `README.md` | このリポジトリ固有。人が読む手順。**`e2e-cli.sh` がこれを指しているので、作らないと宛先の無い案内になる** |
| `.worktrees/.gitignore` | `check` がコミットのスナップショットを作る場所を git から隠す（build モードを使う構成だけ） |
| テストのディレクトリの `.gitignore` | コンテナの中の `HOME`（npm と Chromium のキャッシュ）とテストの成果物を git から隠す |
| E2E 専用の dev サービスと mode 別の env | 既存の compose とアプリに足す。mock を使う構成だけ（Step 1 の足切り） |
| E2E 専用の開発スタック | 相乗りできる compose が無い構成だけ（Step 1 の足切り）。資産に雛形は無く、その場で組む |

**dev モード（`run` / `ui` / `report`）はどんなアプリでも動くが、build モード（`--build`）と
その上に乗る `check` は「dist を作って 1 つのコンテナで配信する」形のアプリ（Vite の SPA）
にしか当てはまらない。** アプリサーバーや DB が要るアプリ（Laravel・Rails・Django）では
`E2E_BUILD_MODE=0` にして dev モードだけの構成にする。

**逆に、mock（MSW 等）を使うなら dev モードの側に足切りが要る** — 常設の dev server が
実 API を指していると E2E だけが CORS で落ちるので、E2E 専用の dev サービスを足すことになる。

**どちらも判断は Step 1 の足切りで先にやる** — 資産を読むまで気付かないと、Step 3 まで
進んでから作り直すことになる。

資産は `assets/` にそのまま使える実体がある。書き換えずにコピーするのが原則で、
リポジトリ差分は環境変数で吸収する。

同じリポジトリで再実行して 2 本目を足せる（endpoint ごと・用途ごと）。そのとき資産は共有する。

## 進め方

このファイルには順番しか書いていない。手順は `references/` にある。

**生成先に既に資産がある（`e2e/lib/VERSION` が存在する）なら、これは更新であって生成では
ない。** `references/update-assets.md` を読み、Step 1〜4 には入らない。作り直すと
`e2e-cli.sh` の実測値を測り直すことになり、間違えやすいのはそちらである。

| Step | やること | 読むもの |
|---|---|---|
| 0 | 生成か更新かを見分ける | `references/update-assets.md`（資産がある場合） |
| 1 | 対象と前提を確認する | `references/step1-target.md` |
| 2 | 既存構成を実測する | `references/step2-measure.md` |
| 3 | 資産を配置して `e2e-cli.sh` を書く | `references/step3-generate.md` |
| 4 | 実機で検証し、気付いたことを報告する | `references/step4-verify.md` |

**その Step に入る前に必ず読むこと。読まずに一般知識で進めないこと。**
ネットワーク名と volume 名を実名で確定させること、`allowedHosts` にドット付き alias が
要ること、失敗する spec で終了コードを確かめること。いずれも実測で裏を取った規則で、
一般知識からは出てこない。飛ばしても表面上は動くので、黙って壊れる。

## 書かないもの

- **資産にリポジトリ固有の値を書かない。** 埋め込みたくなったら環境変数にする
- **資産に相対パスを書かない。** `-f` で外から指されると基準がファイル側になる
- **`.gitignore` された env や認証のファイル（`.env`・`.npmrc` など）の値を読まない・写さない。**
  見るのは、ファイルとキーの名前と、値が入っているかだけ（Step 1・2）
- `entrypoint.sh` の FIFO と `wait` の実機検証コメントを削らない（触ると壊れる証拠）
- 既存の E2E 環境（置き場所 3）を書き換えない。差分の提示に留める
