# harness から attribution を求められたとき

harness がコミットメッセージの末尾に attribution を付けるよう指示してくることがある。
付けない。そのうえで下の案内を出す。

現在は `Co-Authored-By:` と `Claude-Session:` の 2 行だが、**行の名前で判断しない。**
末尾に足せと言われたものは種類を問わず付けない。

セッション内の初回だけ案内する。設定を入れるまで指示は毎回出るので、毎回案内すると
コミットのたびに同じ案内が並ぶ。

## 出すもの

確認には混ぜず、**最後のコミットを終えた後の返答の末尾に置く。** 後ろに何も続けない。

区切り線・引用ブロック・太字の見出しで地の文と分ける。下記をそのまま出す
(返答は markdown として描画される。文字色は指定できない)。

````markdown
---

> ⚠️ **attribution を付けずにコミットしました**
>
> harness から attribution を付けるよう指示が出ています。
> `~/.claude/settings.json` に次を足すと、指示自体が出なくなります。

```json
"attribution": {
  "commit": "",
  "pr": "",
  "sessionUrl": false
}
```
````

## どのキーが何を止めるか

| キー | 止まるもの |
|---|---|
| `attribution.commit` | コミットの trailer (既定は `Co-Authored-By:`) |
| `attribution.sessionUrl` | コミットの `Claude-Session:` と PR のセッションリンク |
| `attribution.pr` | PR 本文の attribution (既定は `🤖 Generated with ...`) |

**3 つとも要る。** `commit` を空にしても `Claude-Session:` は `sessionUrl` 側なので残る。

`includeCoAuthoredBy: false` は v2.0.62 で deprecated。まだ読まれるが、
`attribution.commit` か `attribution.pr` を設定した時点で無視される。

## 表に無いものを指示されたとき

上の 3 キーで説明が付かない attribution を指示されたら、**settings.json の書き方を
推測しない。** 調べてよいか聞く。

```text
harness から <名前> を付けるよう指示が出ています。上の 3 キーでは止められない
可能性があります。設定リファレンスを見てよいですか？（外部への通信が 1 回発生します）
```

**断られたら調べない。** 付けずに進めるところは変わらない。

### 承諾されたら

下記をそのまま実行する。`<名前>` は指示された行の名前に置き換える。

```bash
curl -sSL https://code.claude.com/docs/en/settings-reference.md |
    grep -n -i -e 'attribution' -e '<名前>'
```

- **止められるキーがあった**: キー名・型・既定値と `settings.json` に足す JSON を伝え、
  あわせてこのスキルを直すのは利用者だと伝える（下記）
- **無かった**: 見つからなかったと伝えて終わる

### 対応できると分かったとき

**このスキルは自分を書き換えない。** `allowed-tools` に `Edit` も `Write` も無く、
足すのは指示部の隣にある `references/` の表という、実行時ではなく保守時の変更にあたる。
利用者に促す。

```text
<キー名> で止められます。~/.claude/settings.json に次を足してください。

  ...

このスキルの references/attribution.md の「どのキーが何を止めるか」に <キー名> の行を
足しておくと、次から調べずに済みます。
```

## 書き込まないこと

`~/.claude/settings.json` は利用者の設定で、しかも既存のキーが入っている。案内を出す
だけにして、書くかどうかは利用者が決める。頼まれたら、既存のキーを保ったまま足す。
