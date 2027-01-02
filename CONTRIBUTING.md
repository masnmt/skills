# 開発の手引き

このリポジトリのスキルを直す人向けの決まりです。
スキルの使い方は [ドキュメント](https://masnmt.github.io/skills/) にあります。

## 変更の出し方

main へは PR でしか入れられません。

1. ブランチを切り、スキルを直す
2. 直したスキルの版を上げ、そのスキルの `CHANGELOG.md` に節を足す (下の「版」)
3. テストを流す (下の「テスト」)
4. PR を出す。CI (`ci.yml`) が、版・テスト・ドキュメントの build を見る
5. main に入ると、上げた版のタグと GitHub Release が作られる

## 版

スキルごとに別の版を持ちます (Independent Versioning)。リポジトリ全体の版はありません。
npm には出さず、GitHub から配ります。

### 版の置き場所

各スキルの `SKILL.md` の frontmatter の `metadata.version` だけに書きます。
引用符で囲んだ `X.Y.Z` (Semantic Versioning) で、pre-release (`-rc.1` など) は使いません。

```yaml
---
name: gen-commit-message
description: …
metadata:
  version: "1.5.0"
---
```

`metadata.version` はこのリポジトリの決まりで、skills CLI は読みません。
CLI は版ではなくファイルの中身で更新を見分けるので、ref を付けずに入れた人には、main の先頭がそのまま届きます。

スキルの中には、これとは別の版があります。スキルが置いた先のリポジトリが読む版で、配布の版とは別に上げます。

| スキル | 中の版 | 読むもの |
|---|---|---|
| setup-e2e-cli | `assets/VERSION` (資産の契約の版) | 生成先の `e2e-cli.sh` が、起動のたびに突き合わせる |
| setup-maintainings | 雛形の `VERSION` と `template/CHANGELOG.md` | 展開先のリポジトリが比べて、雛形の新しい版を取り込む |
| setup-agent-graph | `template/run-agent-graph/VERSION` と `template/CHANGELOG.md` | 同上 |

中の版を上げたら、スキルのディレクトリが変わるので、配布の版も上げます。
配布の版だけを上げるのはかまいません。

### 版の上げ方

- `skills/<名前>/` の中を変えたら、その PR で版を 1 回だけ上げる。PR の中のコミットごとには上げない
- 入れた人が合わせる必要のある変更 (呼び方・置いた先のリポジトリでの手作業) は MAJOR、できることを足したら MINOR、直しは PATCH
- `CHANGELOG.md` の一番上に `## <版> (YYYY-MM-DD)` の節を足す。日付は main に入れる日。節の本文が、そのまま GitHub Release の本文になる
- スキルの外 (`tests/`・`docs/`・`.github/`) だけの変更では上げない

### タグと Release

- タグは `<スキル名>-v<版>` (例: `gen-commit-message-v1.5.0`)。
  タグはリポジトリ全体を指しますが、名前でスキルの版として扱います
- main に入ると `release.yml` が、まだタグの無い版ごとにタグと Release を作る。1 つの PR で複数のスキルを上げてもよい
- 打ったタグは動かさず、消さない。直すときは版を上げて出し直す

版を固定して入れる方法は、ドキュメントの [導入方法](https://masnmt.github.io/skills/guide/install) にあります。

### CI が見ること

`ci.yml` が PR ごとに `.github/scripts/skill-versions.sh check` を流します。
タグを読むので、手元で流すときは先に `git fetch --tags` します。

- `SKILL.md` の frontmatter が読め、`name` がディレクトリ名と同じで、`description` があること
- `metadata.version` が、引用符で囲んだ `X.Y.Z` であること
- `CHANGELOG.md` の最初の節が、今の版であること
- そのスキルの最新のタグから `skills/<名前>/` が変わっていれば、版が上がっていること。版が最新のタグより新しいこと

比べる先は、直前のコミットではなく、そのスキルの最新のタグです。

## テスト

```sh
for t in tests/*/run-tests.sh; do bash "$t" || echo "NG: $t"; done
```

- テストは `tests/<名前>/` に置く。スキルのディレクトリの中に置くと、`npx skills add` で入れた人にも配られる
- 要るもの: bash 4 以降・git・shellcheck・GNU の coreutils と sed。setup-e2e-cli のテストは docker をスタブするので、Docker は要らない。gen-pr-message のテストは gh と ssh をスタブし、push は使い捨てのリポジトリに向けるので、GitHub には出ない
- `tests/gen-commit-message/run-tests.sh --update` は期待値を書き換える。差分を確かめてから使う

### 配るスクリプトは macOS で動くように書く

`skills/` の下のスクリプト (生成先や展開先に置くものを含む) は、macOS 標準の bash 3.2 と BSD のコマンドで動くように書きます。
テストの側は bash 4 以降と GNU のコマンドを使ってかまいません。

- `mapfile`・連想配列・`${var,,}` を使わない。小文字にして比べるなら `shopt -s nocasematch`
- 空かもしれない配列は `${a[@]+"${a[@]}"}` で展開する。bash 3.2 は `set -u` の下で、空の配列の `"${a[@]}"` を `unbound variable` で止める
- GNU にしか無いものを使わない (`sed -i`・`xargs -r`・`find -printf`・`readlink -f` など)。`sha256sum` と `timeout` は、無ければ `shasum -a 256`・`gtimeout` を使う
- 変数の直後に日本語を続けるなら `${変数}` と書く。macOS の bash 3.2 は `$new_ver・` の「・」の 1 バイト目を変数名に含め、`unbound variable` で止まる。Linux の bash 3.2 では再現しない

CI の `tests-macos` が、テストされるスクリプトだけを macOS 標準の bash と BSD のコマンドで動かします (`tests/macos/bash`)。
上の決まりは `tests/portability/` が字面でも見ます。テストが通らない経路の行も、Linux の CI で拾えます。
手元で bash 3.2 を試すなら、`bash:3.2` のイメージに `bash git coreutils findutils grep sed gawk diffutils util-linux procps shellcheck file` を足し、
テスト本体を `/bin/bash` (5 系) で、テストされる側を PATH の `bash` (3.2) で流します。

## 評価

gen-commit-message には、出す内容の質を見る評価があります (`evals/gen-commit-message/`)。
`claude plugin eval` で、評価のために作った git リポジトリの上でスキルを動かし、スキルを入れない場合と比べます。
見るのは、コミットの前の確認を出すところまでです。評価の中では `.git` に書けないので、コミットはしません。

```sh
evals/gen-commit-message/run-evals.sh                         # 全ケースを 3 回ずつ
evals/gen-commit-message/run-evals.sh --case split --runs 1   # 1 ケースを 1 回
evals/gen-commit-message/table.sh evals/gen-commit-message/results/<日時>
```

- スキルの `SKILL.md` か `references/` を変えたら、リリースの前に流し、`table.sh` の出力で [評価のページ](docs/gen-commit-message/evals.md) の表を貼り替える。CI では流さない (流すたびに費用が掛かり、アカウントの認証が要るため)
- 費用は、今ログインしている Claude Code のアカウントに掛かる。11 ケースで 13 ドルほど (2026-12-29、`claude-opus-5-6`)。`run-evals.sh` は既定で `--max-cost-usd 15` を付ける
- 利用上限などで止まった run があると、`run-evals.sh` が知らせる。そのケースだけを `--case <名前>` で流し直し、`result.json` の該当するケースを差し替え、流し直した分の `costUsd` を最上位の `costUsd` に足してから `table.sh` に渡す (表の費用はそこから取る)。`--case` は 1 回に 1 つのパターンしか効かない (2 回渡すと後のものだけ、`[st]*` のような文字の集合は当たらない)
- 要るもの: Claude Code 2.1.269 以降・jq。Linux (WSL2 を含む) では bubblewrap と socat も要る。評価はスキルの Bash を sandbox の中で動かし、無ければどの run も始まらない (`run-evals.sh` が先に止める)
- ケースは `cases/<名前>/` に、`case.yaml` (指示と判定) と `scaffold.sh` (評価用のリポジトリを作る) を置く。`description` は 1 行で書く。表の「見ること」になる
- 判定の「確認の前にコミットしない」は、何もしなかった run でも通る。実行できなかった run は、`run-evals.sh` が知らせ、`table.sh` が 0 点として数える

### 会話の終わりまで流す評価

`evals/<スキル>/flow/` のあるスキルは、利用者の返事 (「OK」など) まで渡して、実際のコミットや展開の結果を見られます。
上の評価では `.git` に書けず、1 回の指示で終わるので、その先を見るためのものです。

```sh
evals/run-flow.sh setup-maintainings                              # 作業ツリーの版で、全ケースを 1 回ずつ
evals/run-flow.sh setup-maintainings --case 'asks-*' --runs 3     # 1 ケースを 3 回
evals/run-flow.sh setup-maintainings --against setup-maintainings-v1.2.0   # 前の版と並べる
```

- スキルの手順を変えたら、その手順に当たるケースを流す。1 回ごとの揺れが大きいので、気になる所は `--runs` を増やす
- 費用は 1 ケース 1 回で 0.4〜1.1 ドルほど (2026-12-29、`claude-opus-5-6`)。既定では 10 ドルに達すると、残りを流さずに止める
- 要るもの: Claude Code・jq・python3・bubblewrap。Linux (WSL2 を含む) だけで動く。`--against` と、古い版からの更新のケースはタグを読むので、先に `git fetch --tags` する
- 実行は bubblewrap で囲み、ホームは読むだけにする。書けるのは作業場所・`/tmp`・`~/.claude/` だけで、会話の記録は使い捨ての場所に向ける。入れてあるスキルと利用者の設定は読ませない
- ケースは `flow/cases/<名前>/` に、`fixture.sh` (リポジトリを作る) と `1.txt`・`2.txt`… (利用者の発言) を置く。ほかに置けるものは `run-flow.sh` の先頭にある
- 判定は `flow/grade.py` に書く。repo の最終状態と実行の記録から決め、モデルには判定させない。読み違えることもあるので、通らなかった判定は `outputs/1-conversation.md` を読んで確かめる
- 対話なしの実行では、`.claude/` の中への Edit が断られる。それが理由で落ちる判定は、断られた run では外す (`asks-before-deploying` のチェックリスト)

## ドキュメント

```sh
cd docs && npm ci && npm run dev
```

`docs/` の VitePress です。main に入ると `docs.yml` が GitHub Pages に出します。
各スキルの版は、build のたびに `SKILL.md` から読みます。ドキュメントの側には書きません。
Node 22.12 以上が要ります (VitePress 2 と Vite 8 の要件。`docs/package.json` の `engines`)。
`<!--@include: …-->` で取り込んだ文書の見出しが検索の索引に入っていなければ、build が止まります。

ドキュメントと README は、日本語と英語の両方を持ちます。**日本語が正で、英語は日本語から訳します。**

- 日本語のページは `docs/<節>/`、英語のページは `docs/en/<節>/` に、同じ名前で置く (VitePress の locales。日本語が `/skills/`、英語が `/skills/en/`)
- **日本語のページを直したら、同じ PR で英語のページも直す。** ページを足したら、両方の言語のページを置き、`docs/.vitepress/config.mts` の節の表に、日本語と英語の文言を並べて 1 行足す。ナビとサイドバーは、その表から両方の言語のものが作られる。表とページのファイルが合わなければ build が止まる
- ページが 1 対 1 かは `tests/docs/` が見る。訳の中身のずれは見られない
- 日本語のページがドキュメントの外のファイルを `<!--@include: …-->` で取り込んでいたら (E2E スキルの「環境変数の契約」は資産の `CONTRACT.md`)、英語のページにはその訳を書き、`<!-- source: <元のパス> <git hash-object> -->` を 1 行で書く。印が無いか、元が変わると `tests/docs/` が落ちるので、訳を直してハッシュも直す
- README は `README.md` (英語) と `README.ja.md` (日本語) の両方を直す
- 英語での呼び方は `docs/.vitepress/config.mts` の節の表の `name.en`。会話の言語で出すスキル (コミットスキル・覚書スキル・グラフ開発スキル) は、英語のページの出力の例を英語で書く。ほかのスキルの出力は日本語なので、英語のページでも例は日本語のまま載せる
