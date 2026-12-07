# Step 3: 資産を配置して e2e-cli.sh を書く

## ファイルを書くとき

**新しく書くファイル（`e2e-cli.sh`・README・`.gitignore`・足す compose.yml / Dockerfile / env）は
Write ツールで書く。** 利用者は、書く中身をファイルとして見てから許可できる。Bash のヒアドキュメント
（`cat > ファイル <<'EOF'`）で書くと、中身の `chown` や `docker compose … down` のような行まで
実行するコマンドとして確認に出て、何を許すのかが分かりにくくなる（実機利用で起きた）。
資産は書き換えずに写すものなので、`cp` で写す。

## 資産を置く

`<スキルのディレクトリ>/assets/` から Step 1 で決めた置き場所へコピーする
（`compose.yml` / `Dockerfile` / `Caddyfile` / `Caddyfile.viewer` / `entrypoint.sh` /
`vnc-panel.js` / `common.sh` / `CONTRACT.md` / `VERSION`）。**一覧で拾わず、`*.template` 以外を
全部コピーすること** — 上流でファイルが増えると一覧は黙って古くなる。

**書き換えずにコピーする。** リポジトリ差分は環境変数で吸収する。吸収できない差分が
出たら、それは資産側のバグとして扱い、利用者に報告する（生成先で直すと次回の生成で
失われる）。

置き場所 3（既存の E2E 環境）を指されているなら、コピーはしない。差分の提示に留める。

`Dockerfile` を書き換えるなら `references/baked-image.md` を読む。原則は書き換えない
こと。`Cannot find module` が出たときも同じ。

## e2e-cli.sh を書く

`assets/e2e-cli.sh.template` のプレースホルダを Step 2 の実測値で埋める。
export すべき環境変数の一覧と既定値は `assets/CONTRACT.md` にある。

アプリ側に足りない設定（`allowedHosts` / `playwright.config.ts` の環境変数読み）が
Step 2 で見つかっていれば、ここで差分を示す。

`E2E_CHECK_COPY` は Step 2 で build が読む無視済みのファイルが見つかったときだけ埋める。
無ければコメントのまま残す。

Step 1 の足切りで build モードが成立しないと判断したなら `E2E_BUILD_MODE=0` を立てる。
**それでも build モード用の 4 つ（`E2E_NODE_IMAGE` / `E2E_BUILD_CMD` / `E2E_PREVIEW_CMD` /
`E2E_NODE_MODULES_VOLUME`）に値を置くこと** — compose の補間は `profiles` の絞り込みより
前に走るので、無いと読み込みの時点で落ちる（`assets/CONTRACT.md`）。

書けたら `shellcheck` を通す。

```bash
shellcheck <cli>
```

## check の置き場所を作る

**`E2E_BUILD_MODE=0` なら、この節は丸ごと飛ばす。** `check` を使わないので
`.worktrees/` は要らず、空のディレクトリを置くだけになる。

`check` はリポジトリのルートの `.worktrees/e2e-<E2E_ID>/` にコミットのスナップショット
（`git worktree`）を作り、終わったら消す。そこを git から隠す `.worktrees/.gitignore` を置く。

```text
*
!.gitignore
```

既にあれば上書きしない。`git check-ignore .worktrees/e2e-<E2E_ID>` が通ることだけを確かめる。

アプリのディレクトリがルートなら、Step 2 で見つけた除外の差分をここで示す。

## テストのディレクトリの .gitignore を置く

コンテナの中の `HOME` はテストのディレクトリ（`E2E_WORKDIR` を bind mount した先）なので、
最初の `run` の後に npm と Chromium がそこへ書く。テストの成果物もそこにできる。
テストのディレクトリに `.gitignore` を置き、次の行を入れる。

```text
/.cache/
/.local/
/.npm/
/test-results/
/playwright-report/
/node_modules/
```

既にあれば上書きしない。足りない行だけを示して足す。
`E2E_OUTPUT_DIR` / `E2E_REPORT_DIR` を既定から変えたなら、その名前に合わせる。

## README を書く

`e2e-cli.sh` と同じディレクトリに `README.md` を作る。**`e2e-cli.sh` の冒頭が
「手順の詳細は …/README.md」と指しているので、無いと宛先の無い案内になる。**

`CLAUDE.md` の節と読者が違う。あちらは Claude への作業上の指示で、こちらは人が読む手順。
同じ内容を写さず、少なくとも次を書く。

- 何を叩くか。**一覧は `<cli> help` の出力から取ること** — 手で選ぶと `init` と `help` が
  落ちる（どちらも本文の説明にしか出てこないので、使い方の一覧から漏れる）
- spec の置き場所と、対象アプリを起こす前提（証明書・依存・開発用データ）
- `E2E_BUILD_MODE=0` なら、`check` / `result` / `--build` が使えないことと、その理由
- **`ui` を起こし直したら、前のタブは閉じてルートの URL から開き直すこと。** UI mode の URL は
  `trace/uiMode.html?ws=<ID>` へ飛び、ID は起動ごとに変わる。前のタブを再読み込みすると、
  止めたサーバーへ繋ぎに行って spec の一覧が空になる（壊れたように見えるが、サーバーは正常）

**資産のファイル名を並べないこと。** 資産が増えても README は追随しないので、一覧は必ず
腐る（実際に `Caddyfile.viewer` が抜けたまま残っていた）。書くのは役割の区別だけ
——「触るのは `e2e-cli.sh`、`lib/` は資産なので触らない」。

置き場所 3（既存の E2E 環境）を指されているなら、ここでも書き換えず差分の提示に留める。

## CLAUDE.md に節を足す

`assets/claude-md-section.template` のプレースホルダを埋め、リポジトリのルートの
`CLAUDE.md` に節として足す。無ければ作る。

- `__CLI__` … ルートから見た `e2e-cli.sh` のパス（例 `./e2e/e2e-cli.sh`）
- `@smoke` のタグが無ければ、`--grep @smoke` の行を消す
- **`E2E_BUILD_MODE=0` なら、「コミットした後」と「push する前」の節を丸ごと消す**
  （どちらも `check` / `result` の話）。代わりに「`check` は使えないので、確かめるのは
  コミットの前」の 1 行と、`status` の読み方を残す

**書き込む前に差分を見せて了承を取る。** 利用者の指示が並ぶファイルなので、黙って足すと
気付かれないまま効き続ける。

2 本目以降は節を増やさない。同じ節のコマンド例に CLI を並べる。

## 2 本目以降で必ず分けるもの

`E2E_ID` を変えれば芋づるで分かれるように書く（利用者に手で揃えさせない）。

| 対象 | 分けないとどうなるか |
|---|---|
| `E2E_PROJECT` | 2 本目が 1 本目のコンテナを掴む |
| `E2E_NAME_PREFIX`（`container_name`） | 一意制約に触れて起動が失敗する |
| `E2E_OUTPUT_DIR` / `E2E_REPORT_DIR` | 生成物を上書きし合う |
| `E2E_TEST_DIR` | 2 本目も全 spec を走らせる |

共有してよいもの: イメージ（内容ハッシュタグなので同一資産なら再ビルド不要）、ネットワーク、
アプリの node_modules volume、**viewer**。

**`E2E_PORT` は分けなくてよい**（1.4.0 以降）。`report` / `ui` は Host にポートを出さず、
リポジトリに 1 つの viewer が `<E2E_ID>.e2e.localhost` で振り分けるので、2 本目を足しても
ポートは増えない。**`E2E_VIEWER_PREFIX` は逆に本ごとに変えないこと** — 変えると viewer が
本数ぶん立ち、ポートを取り合う。

`clean` はラベル 2 本立て（`ephemeral` と `id`）で自分の分だけ消すこと。
片方の `clean` がもう片方を巻き込むと、並走できなくなる。

## 次

`references/step4-verify.md` を読む。
