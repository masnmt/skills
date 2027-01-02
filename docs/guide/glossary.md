# 用語

このドキュメントに出てくる言葉です。詳しい説明のあるページへのリンクを添えています。

## git まわり

| 言葉 | 意味 |
|---|---|
| <span class="nowrap">作業ツリー</span> | ファイルを編集するディレクトリ。リポジトリを clone した先 |
| <span class="nowrap">git dir</span> | git が履歴・index・設定を置くディレクトリ。普通は作業ツリーの直下の `.git/`。git dir と作業ツリーの組で 1 つのリポジトリになる |
| <span class="nowrap">重なった repo</span> | 同じ作業ツリーを指す、2 つ目の git dir を持つリポジトリ。変更が元の repo の `git status` に出ない ([確認とコミット](/gen-commit-message/confirm-and-commit)) |
| <span class="nowrap">hunk</span> | diff の中の、ひとかたまりの変更 |
| <span class="nowrap">amend</span> | 直前のコミットを作り直して、変更を足すこと (`git commit --amend`) |

## 覚書スキル

| 言葉 | 意味 |
|---|---|
| <span class="nowrap">覚書スキル</span> | setup-maintainings と、それがリポジトリに展開して覚書を書くスキルをまとめた呼び方 ([覚書スキル](/setup-maintainings/)) |
| <span class="nowrap">覚書</span> | コードの「なぜ」・消さないことの注意・見送った案・まだ決まっていないことを書いた文書。仕様は書かない |
| <span class="nowrap">ガードレール</span> | agent が毎セッション読むファイルに書く短い決まり。「設定やコードを消す前に覚書を読む」など |
| <span class="nowrap">構成</span> | 覚書の持ち方。通常構成とレイヤー構成の 2 つ ([構成](/setup-maintainings/layouts)) |
| <span class="nowrap">レイヤー構成</span> | 覚書だけを別の git リポジトリに持ち、同じ作業ツリーに重ねる構成 |
| <span class="nowrap">覚書レイヤー</span> | レイヤー構成で、覚書だけを持つ別のリポジトリ |
| <span class="nowrap">公開側</span> | レイヤー構成で、覚書を重ねる元のリポジトリ。公開していなくても、この呼び方をする |
| <span class="nowrap">`git mt`</span> | 覚書レイヤーを操作する git の alias (別名)。`git mt status` は覚書レイヤーに向けた `git status` |
| <span class="nowrap">雛形</span> | setup-maintainings と setup-agent-graph が持っている、展開する元の一式 |
| <span class="nowrap">adapt</span> | 展開したスキルに、そのリポジトリに合わせて手を入れること |
| <span class="nowrap">受け箱</span> | 雛形の新しい版を置く場所 (`_version-<版>/`)。中の手順で取り込む ([更新の取り込み](/setup-maintainings/update)) |
| <span class="nowrap">公開範囲</span> | リポジトリを公開しているか。覚書に固有用語を書いてよいかが決まる ([公開範囲](/setup-maintainings/disclosure)) |

## コミットスキル

| 言葉 | 意味 |
|---|---|
| <span class="nowrap">コミットスキル</span> | gen-commit-message の呼び方 ([コミットスキル](/gen-commit-message/)) |
| <span class="nowrap">束</span> | コミットを分けたときの、1 つ 1 つの単位。まだコミットではなく、分け方の提案 ([確認とコミット](/gen-commit-message/confirm-and-commit)) |
| <span class="nowrap">hunk の束</span> | 1 つのファイルが複数の束にまたがるとき、hunk ごとに分けてコミットする束 |
| <span class="nowrap">attribution</span> | Claude Code がコミットの末尾に付けるよう指示してくる `Co-Authored-By:` などの行 ([attribution の扱い](/gen-commit-message/attribution)) |
| <span class="nowrap">印</span> | `/simplify` や `/code-review` の結果をコミットした位置に置く ref (`refs/simplify/last`) ([/simplify と /code-review を促す](/gen-commit-message/simplify)) |

## PR スキル

| 言葉 | 意味 |
|---|---|
| <span class="nowrap">PR スキル</span> | gen-pr-message の呼び方 ([PR スキル](/gen-pr-message/)) |
| <span class="nowrap">base branch</span> | PR を入れる先のブランチ。ブランチの `gh-merge-base` の設定か、`origin/HEAD` から決める ([使い方](/gen-pr-message/usage)) |
| <span class="nowrap">リモート追跡ブランチ</span> | リモートのブランチを手元に写した ref (`origin/main` など)。fetch で更新される。PR スキルは、ローカルの base ではなくこちらと比べる |
| <span class="nowrap">PR テンプレート</span> | リポジトリに置く PR の本文の雛形 (`.github/pull_request_template.md` など)。あれば PR スキルはその構成で書く |
| <span class="nowrap">`.git/PR_MESSAGE.txt`</span> | PR を作らなかったときに、PR スキルがタイトルと本文を書き出すファイル。そのまま流し込んで出し直せる |

## E2E スキル

| 言葉 | 意味 |
|---|---|
| <span class="nowrap">E2E スキル</span> | setup-e2e-cli と、それが生成する E2E の仕組みをまとめた呼び方 ([E2E スキル](/setup-e2e-cli/)) |
| <span class="nowrap">`e2e-cli.sh`</span> | 生成される CLI。リポジトリの値を export して資産を読み込むだけの薄いファイル ([コマンド](/setup-e2e-cli/commands)) |
| <span class="nowrap">資産</span> | `e2e/lib/` に置く、どのリポジトリでも同じ Docker の設定とスクリプト (`compose.yml`・`Dockerfile`・`common.sh` など) |
| <span class="nowrap">`E2E_ID`</span> | `e2e-cli.sh` ごとに付ける名前。コンテナ名・ロック・画面の URL がこれで分かれる |
| <span class="nowrap">dev モード</span> | 起動中の dev サーバーを叩いてテストする (`run` / `ui` / `report`) |
| <span class="nowrap">build モード</span> | アプリを本番のバンドルで配信してテストする (`--build`・`check`) ([--build と check](/setup-e2e-cli/build-mode)) |
| <span class="nowrap">共有 viewer</span> | `report` と `ui` の画面をホストの 1 ポートに集める Caddy。リポジトリに 1 つ立つ ([共有 viewer と ui --vnc](/setup-e2e-cli/viewer)) |
| <span class="nowrap">noVNC</span> | ブラウザで見る VNC。`ui --vnc` で、テスト中のブラウザの画面を見るのに使う |

## HTTPS スキル

| 言葉 | 意味 |
|---|---|
| <span class="nowrap">HTTPS スキル</span> | setup-local-https の呼び方 ([HTTPS スキル](/setup-local-https/)) |
| <span class="nowrap">mkcert</span> | 手元に認証局を作り、そこから証明書を発行する道具。認証局をマシンの信頼ストアに入れると、発行した証明書をブラウザが信頼する |
| <span class="nowrap">`*.localhost`</span> | ブラウザと curl が、DNS を引かずにこのマシンへ向ける名前。`/etc/hosts` に書かなくても開ける |
| <span class="nowrap">TLS を終える</span> | HTTPS の暗号を解き、後ろへは HTTP で渡すこと。HTTPS スキルの環境では、前に立つ Caddy がする |

## グラフ開発スキル

| 言葉 | 意味 |
|---|---|
| <span class="nowrap">グラフ開発スキル</span> | setup-agent-graph と、それが展開する run-agent-graph をまとめた呼び方 ([グラフ開発スキル](/setup-agent-graph/)) |
| <span class="nowrap">役</span> | 工程の一部を受け持つエージェント。`.claude/agents/` に 1 つずつ定義がある。全部で 11 |
| <span class="nowrap">呼び出し元</span> | 利用者と話している Claude。役を起動し、質問・合否の判定・記録を受け持つ |
| <span class="nowrap">全体図</span> | どの役も起動したときに読む、工程・役・申し送りの決まり (`workflow-map`) |
| <span class="nowrap">申し送り</span> | 役から役への連絡。報告に宛先を付けて書き、呼び出し元が渡す |
| <span class="nowrap">軽い流れ</span> | 小さな変更のための、役の起動を 6 回で済ませる進め方 ([機能追加の進み方](/setup-agent-graph/run)) |
