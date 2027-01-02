# 動作環境

## 共通

- **Claude Code v2.1.69 以降。** 同梱のスクリプトを `${CLAUDE_SKILL_DIR}` で探すため、
  この変数を置き換えないエージェントではスクリプトの場所が分からず動きません
- git
- **bash 3.2 以降。** macOS 標準の bash のままで動きます。Homebrew で新しい bash を入れる必要はありません

## OS

| OS | 扱い |
|---|---|
| Linux | 対象です |
| macOS | 対象です。同梱のスクリプトは、macOS 標準の bash と BSD のコマンドで CI にかけています |
| Windows | **WSL2 の中で使います。** Claude Code も WSL2 の中で動かします。ネイティブの Windows (Git Bash) は対象外です |

setup-e2e-cli と setup-local-https を、macOS の Docker Desktop で通しで動かしたことは、まだありません。

## gen-commit-message

上の共通のものだけで動きます。

## gen-pr-message

- [gh (GitHub CLI)](https://cli.github.com/)。無ければ PR は作らず、タイトルと本文を `.git/PR_MESSAGE.txt` に書き出します
- git 2.22 以降
- `origin` が GitHub のリポジトリであること

SSH で push できないときに HTTPS でやり直せるのは、`origin` が github.com のときだけです。
gh の資格情報を git に登録してあること (`gh auth setup-git`) が前提です。

## setup-maintainings

- git 2.13 以降

## setup-e2e-cli

- Docker (Compose v2)
- git 2.31 以降
- `check` には flock (util-linux) が要ります。無ければ `check` だけが動きません。
  macOS には無いので、`brew install flock` で入れます

WSL2 で使うときは、WSL2 の中の Docker Engine で動かし、Windows のブラウザから
`*.e2e.localhost` を開けます ([共有 viewer](/setup-e2e-cli/viewer))。

## setup-local-https

- Docker (Compose v2)
- mkcert。認証局をブラウザに信頼させるまでの手順は、スキルが案内します ([使い方](/setup-local-https/usage))

`proxy` の構成 (ホストで動いているアプリのサーバの前に置く) は、Caddy をホストのネットワークで動かします。
Linux の Docker (WSL2 の中の Docker Engine を含む) で確かめてあり、Docker Desktop (macOS など) ではまだ確かめていません ([構成の選び方](/setup-local-https/backends))。

## setup-agent-graph

展開は、上の共通のものだけで動きます。
展開した `/run-agent-graph` は、そのリポジトリのテストや E2E を手元で動かします。E2E の道具が無ければ、準備のときに、どう確かめるかを聞かれます。
