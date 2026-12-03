# origin/HEAD が実在しないブランチを指している

`git rev-parse --verify -q refs/remotes/origin/<base>` が空を返したときの手順。

## 何が起きているか

`symbolic-ref` はリモートに無いブランチを指したまま残ることがある。
`origin/HEAD` はクローン時と `git remote set-head` のときにしか更新されないため、
既定ブランチが改名されるとローカルには古い名前が残る。
`master` から `main` への改名がこれに当たる。

このとき `<base>` = `master` が空でない値として通り、
`master@{upstream}` は `fatal: no such branch`、
`git diff master...HEAD` は `fatal: ambiguous argument` で落ちる（実測）。

## なぜ回避せず終了するのか

**次の候補に落ちたり、`gh repo view` で既定ブランチを引き直したりしない。**
`origin/HEAD` の指す先が壊れているのはリポジトリの状態の異常で、
PR 1 本のために回避してよいものではない。回避するとこの先も毎回壊れたままになり、
`git log origin` や `gh` の既定ブランチ推定など、
このスキルの外でも同じ形で誤り続ける。

## 表示するもの

```text
origin/HEAD が origin/master を指していますが、このブランチはリモートにありません。
既定ブランチが改名されたときにローカルの参照が取り残された状態です。

次のコマンドで直せます。

  git remote set-head origin --auto

直してから、もう一度実行してください。
```

**修復コマンドは提示するにとどめ、スキルが実行しないこと。** `origin/HEAD` は
base branch の決定を左右する参照で、書き換えれば以降の `gh` と `git` の挙動が変わる。
PR を作るよう頼まれた範囲を越える。
