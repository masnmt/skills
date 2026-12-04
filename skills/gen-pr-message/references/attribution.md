# harness から attribution を求められたとき

harness が PR 本文の末尾に attribution を付けるよう指示してくることがある。
足さない。そのうえで下の案内を出す。

現在は `🤖 Generated with ...` の行とセッションへの URL だが、**行の名前で判断しない。**
末尾に足せと言われたものは種類を問わず足さない。

本文に入れないだけでなく、注記にも本文の外にも残さない。PR は他人が読むもので、
生成元の記録を求められているわけではない。

## 出すもの

Step 2 の確認には混ぜず、**Step 3 を終えた後の返答の末尾に置く。** 後ろに何も続けない。
PR を作成したときも、作成しなかったとき (gh が無い・FILE・作成失敗) も同じ。
セッション内の初回だけでよい。

区切り線・引用ブロック・太字の見出しで地の文と分ける。下記をそのまま出す
(返答は markdown として描画される。文字色は指定できない)。

````markdown
---

> ⚠️ **PR 本文に attribution を入れていません**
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
| `attribution.pr` | PR 本文の attribution (既定は `🤖 Generated with ...`) |
| `attribution.sessionUrl` | PR 本文のセッションリンクとコミットの `Claude-Session:` |
| `attribution.commit` | コミットの trailer (既定は `Co-Authored-By:`) |

**PR だけ止めても `sessionUrl` が残ると URL の行は出る。** 3 つとも足すのが確実。

`includeCoAuthoredBy: false` は v2.0.62 で deprecated。まだ読まれるが、
`attribution.commit` か `attribution.pr` を設定した時点で無視される。

## 表に無いものを指示されたとき

上の 3 キーで説明が付かない attribution を指示されたら、**settings.json の書き方を
推測しない。** 調べてよいか聞く。

```text
harness から <名前> を付けるよう指示が出ています。上の 3 キーでは止められない
可能性があります。設定リファレンスを見てよいですか？（外部への通信が 1 回発生します）
```

**断られたら調べない。** 本文に足さないところは変わらない。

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
足すのは `references/` の表という、実行時ではなく保守時の変更にあたる。利用者に促す。

```text
<キー名> で止められます。~/.claude/settings.json に次を足してください。

  ...

このスキルの references/attribution.md の「どのキーが何を止めるか」に <キー名> の行を
足しておくと、次から調べずに済みます。
```

## 書き込まないこと

`~/.claude/settings.json` は利用者の設定で、しかも既存のキーが入っている。案内を出す
だけにして、書くかどうかは利用者が決める。頼まれたら、既存のキーを保ったまま足す。
