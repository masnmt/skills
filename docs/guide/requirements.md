# 動作環境

## 共通

- **Claude Code v2.1.69 以降。** 同梱のスクリプトを `${CLAUDE_SKILL_DIR}` で探すため、
  この変数を置き換えないエージェントではスクリプトの場所が分からず動きません
- git
- **bash 4 以降。** macOS 標準の bash 3.2 では、gen-commit-message の `simplify-range.sh` と
  setup-e2e-cli の `update-assets.sh` が動きません

## gen-commit-message

上の共通のものだけで動きます。

## setup-maintainings

- git 2.13 以降

## setup-e2e-cli

- Docker (Compose v2)
- git 2.31 以降
- `check` には flock (util-linux) が要ります。無ければ `check` だけが動きません

WSL で使うときは、WSL の中の Docker Engine で動かし、Windows のブラウザから
`*.e2e.localhost` を開けます ([共有 viewer](/setup-e2e-cli/viewer))。
