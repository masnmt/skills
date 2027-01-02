# はじめに

masnmt/skills は、ソフトウェア開発の作業で使う [Claude Code](https://code.claude.com/) 向けのスキル集です。
スキルは、Claude Code が読む指示 (`SKILL.md`) と、指示から呼ぶスクリプトの組です。
[skills](https://github.com/vercel-labs/skills) CLI で、使いたいスキルだけを名前で選んで入れます。

## スキルの一覧

| スキル | すること | 呼び方 |
|---|---|---|
| [コミットスキル (gen-commit-message)](/gen-commit-message/) | 作業ツリーの変更から、リポジトリの言語と様式でコミットメッセージを書き、確認を取ってからコミットする | `/gen-commit-message`、または「コミットして」と頼む |
| [PR スキル (gen-pr-message)](/gen-pr-message/) | base branch からのコミットと差分から、日本語の PR タイトルと本文を書き、確認を取ってから push して PR を作る | `/gen-pr-message`、または「PR を作って」と頼む |
| [覚書スキル (setup-maintainings)](/setup-maintainings/) | コードの「なぜ」を書き残す覚書の仕組みを、リポジトリに用意する | `/setup-maintainings` (呼んだときだけ動く) |
| [E2E スキル (setup-e2e-cli)](/setup-e2e-cli/) | Playwright の E2E を Docker で動かす環境と、それを回す `e2e-cli.sh` をリポジトリに用意する | `/setup-e2e-cli` (呼んだときだけ動く) |
| [HTTPS スキル (setup-local-https)](/setup-local-https/) | ローカルの開発環境を HTTPS で開ける環境 (Docker の Caddy と、要るときだけ PHP など) をリポジトリに生成する | `/setup-local-https` (呼んだときだけ動く) |
| [グラフ開発スキル (setup-agent-graph)](/setup-agent-graph/) | 機能の追加を、調査・設計・実装・検証・統合の工程に分けて 11 のエージェントで進める仕組みを、リポジトリに用意する | `/setup-agent-graph` (呼んだときだけ動く)。用意した後は `/run-agent-graph <作りたいもの>` |

名前の付け方に決まりがあります。

- **`gen-*`** は、使うたびに文章を作るスキルです (コミットメッセージ・PR の本文)
- **`setup-*`** は、リポジトリに仕組みを置き、後から同じスキルで更新するスキルです

名前が言いにくいので、このドキュメントでは、gen-commit-message を「**コミットスキル**」、gen-pr-message を「**PR スキル**」、setup-maintainings と、それがリポジトリに展開して覚書を書くスキルをまとめて「**覚書スキル**」、setup-e2e-cli と、それが生成する E2E の仕組みをまとめて「**E2E スキル**」、setup-local-https を「**HTTPS スキル**」、setup-agent-graph と、それが展開する run-agent-graph をまとめて「**グラフ開発スキル**」と呼んでいます。

どのスキルも、引数を付けて呼ぶとその回の指示になります (`/gen-commit-message 英語で書いて` など)。

**覚書スキルと E2E スキルは、両方入れると効き目が掛け算になります** ([組み合わせて使う](./combine))。

## 前提

- **Claude Code 専用です。** 同梱のスクリプトを `${CLAUDE_SKILL_DIR}` で探すので、この変数を置き換えないエージェントでは動きません
- 出力 (報告) は日本語です。コミットスキル・覚書スキル・グラフ開発スキルは会話の言語で出します。コミットスキルはメッセージをリポジトリの言語で書き、覚書スキルは覚書を展開のときに選んだ言語 (日本語か英語) で書きます。PR スキルは、PR のタイトルと本文も日本語で書きます
- **push するのは PR スキルだけです。** 確認で OK と入力したときに、PR を作るために push します。コミットスキルはコミットまでで止まります

## 次に読むもの

- [組み合わせて使う](./combine)
- [導入方法](./install)
- [動作環境](./requirements)
- [指摘の報告](./feedback) — スキルが実行の最後に出す「スキル自身への指摘」の送り方
- [用語](./glossary) — このドキュメントに出てくる言葉
