# skills

[English](README.md) | 日本語

ソフトウェア開発の作業で使う、Claude Code 向けのスキル集です。
使い方の詳しい説明は [ドキュメント](https://masnmt.github.io/skills/) にあります。
覚書スキルと E2E スキルは、両方入れると効き目が掛け算になります
([組み合わせて使う](https://masnmt.github.io/skills/guide/combine))。

## スキル

### gen-commit-message (コミットスキル)

作業ツリーの変更を HEAD と比べ、リポジトリの言語と様式でコミットメッセージを書いて、確認を取ってからコミットします。
revert しやすい単位でコミットを分けることを提案し、直前のコミットの続きなら amend を提案します。
→ [ドキュメント](https://masnmt.github.io/skills/gen-commit-message/)

### gen-pr-message (PR スキル)

base branch からのコミットと差分を読み、PR のタイトルと本文を書いて、確認を取ってから push して GitHub に PR を作ります。
ローカルではなくリモートの最新の base と比べ、リポジトリに PR テンプレートがあればその構成で書きます。
「なぜ」は会話とコミットメッセージから取り、推測では埋めません。
報告・タイトル・本文は日本語です。
→ [ドキュメント](https://masnmt.github.io/skills/gen-pr-message/)

### setup-maintainings (覚書スキル)

コードの「なぜ」を書き残す覚書の仕組みを、リポジトリに用意します。
agent に長期の保守を任せていて、「なぜこうなっているか」が失われて困った経験がある人向けです。
覚書を書くスキルを展開し、構成・公開範囲・覚書の言語を聞いてから、リポジトリに合わせる作業まで進めます。
構成は、覚書をコードと同じリポジトリに置くか、別の private repo に持って同じ作業ツリーに重ねるかを選びます。
重ねる方は、公開しているリポジトリや、既存のリポジトリを汚したくないときに向きます。
覚書は、日本語と英語のどちらで書くかを選べます。
→ [ドキュメント](https://masnmt.github.io/skills/setup-maintainings/)

### setup-e2e-cli (E2E スキル)

Playwright の E2E を Docker で動かす環境と、それを回す `e2e-cli.sh` をリポジトリに用意します。
既存の compose の構成を実測してから資産を置きます。
E2E は `run` / `ui` / `report` と、コミットの後に裏で回す `check` で回します。
→ [ドキュメント](https://masnmt.github.io/skills/setup-e2e-cli/)

### setup-local-https (HTTPS スキル)

ローカルの開発環境を、警告の出ない HTTPS で開けるようにします。
ホストの mkcert で証明書を発行し、Docker の Caddy が TLS を終える構成を、要件を満たす一番小さな形でリポジトリに生成します。
配信するのは静的なファイル・ホストで動いているアプリのサーバ・PHP (`.htaccess` が要るなら Apache) から選べます。WSL2 では、Windows のブラウザに認証局を信頼させる手順まで案内します。
→ [ドキュメント](https://masnmt.github.io/skills/setup-local-https/)

### setup-agent-graph (グラフ開発スキル)

機能の追加を、調査・設計・実装・検証・統合の工程に分けて 11 のエージェントで進める仕組みを、リポジトリに用意します。
用意した後は `/run-agent-graph <作りたいもの>` で使います。作る役と確かめる役が別で、合否は終了コードで決めます。
決まりが見つからないことは聞き、設計を承認してから実装に進み、コミットと PR の説明文までで止まります。
1 回で多くのエージェントを起動するので、利用量が大きくなります。小さな変更には、起動が 6 回の軽い流れがあります。
質問と報告は会話の言語で出ます。
→ [ドキュメント](https://masnmt.github.io/skills/setup-agent-graph/)

## 経緯

コミットスキル・覚書スキル・E2E スキルは、作者が業務で使いながら育ててきたものを、個人の dotfiles から移したスキルです。
gen-commit-message は 2026 年 4 月に Claude Code のカスタムコマンド (`commands/`) として書き始め、6 月からはスキルとして dotfiles で管理してきました。
E2E スキルと覚書スキルは、2026 年 9 月から業務のリポジトリで使い続けています。
PR スキルは、2026 年 9 月に dotfiles でスキルとして書き始め、12 月に移しました。
HTTPS スキルは、2026 年 12 月に、あるリポジトリで手で作った環境から起こしたスキルです。
グラフ開発スキルは、2027 年 1 月に書き、小さな EC サイトの見本で 1 回通して直したスキルです。
公開前に何にぶつかって直してきたかは、各スキルの変更記録の末尾の「前史」にあります
([gen-commit-message](skills/gen-commit-message/CHANGELOG.md)・[gen-pr-message](skills/gen-pr-message/CHANGELOG.md)・[setup-maintainings](skills/setup-maintainings/CHANGELOG.md)・[setup-e2e-cli](skills/setup-e2e-cli/CHANGELOG.md)・[setup-local-https](skills/setup-local-https/CHANGELOG.md)・[setup-agent-graph](skills/setup-agent-graph/CHANGELOG.md))。

## インストール

[skills](https://github.com/vercel-labs/skills) CLI で、スキルを名前で指定して入れます。

```sh
npx skills add masnmt/skills --skill gen-commit-message
npx skills add masnmt/skills --skill gen-pr-message
npx skills add masnmt/skills --skill setup-maintainings -g
npx skills add masnmt/skills --skill setup-e2e-cli -g
npx skills add masnmt/skills --skill setup-local-https -g
npx skills add masnmt/skills --skill setup-agent-graph -g
```

入れる先のエージェントを聞かれたら Claude Code を選びます。
アップデートとアンインストールは [導入方法](https://masnmt.github.io/skills/guide/install) にあります。

## 動作環境

Claude Code v2.1.69 以降・git・bash 3.2 以降 (macOS 標準の bash で動きます)。gen-pr-message には gh (GitHub CLI) も、setup-e2e-cli と setup-local-https には Docker (Compose v2) も、setup-local-https には mkcert も要ります。
Linux と macOS で使えます。Windows では WSL2 の中で使います。
詳しくは [動作環境](https://masnmt.github.io/skills/guide/requirements) にあります。

## 指摘の報告

各スキルは、実行で詰まったところがあると、報告の最後に「スキル:<名前>自身への指摘」を出します。
[フォーム](https://forms.gle/2Eny2q2nKpQ6o8TZ6) で、スキルを選んで指摘をそのまま貼ってください。
作業中のリポジトリや利用者を特定できるものは書かないよう指示し、出す前に検査もさせています。
送る前に一度読んでください ([指摘の報告](https://masnmt.github.io/skills/guide/feedback))。

## 開発

スキルの直し方・版の付け方・テストの流し方は [CONTRIBUTING.md](CONTRIBUTING.md) にあります。

## ライセンス

[MIT](LICENSE)
