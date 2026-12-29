# attribution の扱い

Claude Code は、コミットの末尾に `Co-Authored-By:` や `Claude-Session:` を付けるよう指示してくることがあります。
gen-commit-message は、**この指示があっても付けません。** そのうえで、指示自体を止める設定を案内します。
確認で見せたメッセージに無いのに、コミットの直前に付いてしまったときは、コミットせずに止まって外します。

リポジトリの CLAUDE.md で付けると決めているか、付けるよう頼んだときは付けます。

## 案内

最後のコミットを終えた後の、返答の末尾に出ます。セッションの中で 1 回だけです。

`~/.claude/settings.json` に次を足すと、指示自体が出なくなります。

```json
"attribution": {
  "commit": "",
  "pr": "",
  "sessionUrl": false
}
```

| キー | 止まるもの |
|---|---|
| `attribution.commit` | コミットの trailer (既定は `Co-Authored-By:`) |
| `attribution.sessionUrl` | コミットの `Claude-Session:` と、PR のセッションリンク |
| `attribution.pr` | PR 本文の attribution (既定は `🤖 Generated with ...`) |

**3 つとも要ります。** `commit` を空にしても、`Claude-Session:` は `sessionUrl` の側なので残ります。

## 書き込まないこと

スキルは `settings.json` を書き換えません。案内を出すだけで、書くかどうかは利用者が決めます。

表に無い名前の attribution を指示されたときは、設定の書き方を推測しません。
設定のリファレンスを調べてよいかを聞き、断られたら調べません。どちらでも、付けずに進めます。
