<script setup>
import LayoutDiagram from './LayoutDiagram.vue'
</script>

# 構成

覚書の持ち方 (構成) は 2 つあります。初回の展開で選び、**後からは変えられません**。

- **通常構成** — 覚書をコードと同じリポジトリにコミットする
- **レイヤー構成** — 覚書だけを別の private repo に持ち、同じディレクトリに重ねる

通常構成からレイヤー構成へは移せません。覚書が公開の履歴に残ったままになり、隠せないためです。

## このページの言葉

- **作業ツリー** — ファイルを編集するディレクトリ。リポジトリを clone した先です
- **git dir** — git が履歴・index・設定を置くディレクトリ。普通は作業ツリーの直下の `.git/` です。
  git は「git dir」と「作業ツリー」の組で 1 つのリポジトリを扱うので、git dir をもう 1 つ作って同じ作業ツリーを指させると、1 つのディレクトリを 2 つのリポジトリで扱えます
- **公開側** — レイヤー構成で、覚書を重ねる元のリポジトリ。公開していなくても、この呼び方をします
- **覚書レイヤー** — レイヤー構成で、覚書だけを持つ別のリポジトリ。git dir は `.git/` の中 (`.git/layers/maintainings.git`) に置きます
- **`git mt`** — 覚書レイヤーを操作するための git の alias (別名)。展開のときに、公開側の `.git/config` に足します。
  `git mt status` は覚書レイヤーに向けた `git status`、`git mt commit` は覚書レイヤーへのコミットです
- **ガードレール** — agent が毎セッション読むファイルに書く、短い決まり。「設定やコードを消す前に覚書を読む」「覚書を指してよいのはここだけ」など

## 比べると

| | 通常構成 | レイヤー構成 |
|---|---|---|
| <span class="nowrap">覚書の置き場</span> | コードと同じリポジトリ | 別の private repo。同じ作業ツリーに重ねる |
| <span class="nowrap">向くリポジトリ</span> | 覚書をコードと同じ履歴に入れてよいもの | 公開するが、覚書はチームの中だけで共有したいもの。公開していなくても、既存のリポジトリを汚したくないもの |
| <span class="nowrap">git dir</span> | `.git/` の 1 つ | `.git/` (公開側) と `.git/layers/maintainings.git` (覚書レイヤー) の 2 つ |
| <span class="nowrap">ガードレール</span> | `MAINTAININGS/` の親ディレクトリの `CLAUDE.md` | リポジトリ直下の `.claude/rules/maintainings.md` |
| <span class="nowrap">覚書のコミット</span> | コードと同じコミット・PR に入れられる | `git mt` で別にコミットする |
| <span class="nowrap">覚書を指してよい場所</span> | `CLAUDE.md` だけ | 公開側の追跡ファイルのどこにも、覚書の存在が出ない |

## 通常構成

覚書をコードと同じリポジトリにコミットします。

<LayoutDiagram kind="normal" />

- ガードレールは `MAINTAININGS/` の親ディレクトリにある `CLAUDE.md` に置きます。毎セッション読まれるので、スキルが呼ばれていない作業中にも効きます
- `MAINTAININGS/` を指してよいのは `CLAUDE.md` だけです。README・ほかの文書・コードのコメントからは指しません
- これを守らせるため、ソースツリーを走査して `MAINTAININGS` が `CLAUDE.md` の外に現れたら落ちるテストを、そのリポジトリのテストの流儀で作ります

## レイヤー構成

既存のリポジトリ (公開側) の作業ツリーに、覚書だけを持つ別の git リポジトリ (覚書レイヤー) を重ねます。
公開側には、覚書のファイルもコミットも入りません。

- **公開しているリポジトリ** で、覚書はチームの中だけで共有したいとき
- **既存のリポジトリを汚したくない** とき。覚書のファイルやコミットを足す合意が取れない、足す権限が無い、履歴を覚書で汚したくない、など

<LayoutDiagram kind="layer" />

::: tip git の仕組みだけで動く
追加のツールもサーバーも要りません。使っているのは git の標準の機能だけです。

| 使う git の機能 | 役割 |
|---|---|
| 2 つ目の git dir と `core.worktree` (git dir に作業ツリーの場所を書く設定) | 覚書の履歴を公開側と別に持ち、同じ作業ツリーを指す |
| `.git/info/exclude` (追跡しないパスを、リポジトリに入れずに書くファイル) | 公開側からは覚書を、覚書レイヤーからは公開側のファイルを見えなくする |
| alias (`git mt`) | 覚書レイヤーの git dir を指して git を呼ぶ |
| pre-commit フック | 公開側への漏れと、覚書レイヤーへの混入を止める |

チームメンバーが入れるものは、git と bash のほかに何もありません。重ねるためのスクリプトは、覚書の repo の中にあります。
:::

### 覚書レイヤーの持ち物

覚書レイヤーが持つファイル (持ち物) は、次のものです。

- 各所の `MAINTAININGS/`
- `.claude/rules/maintainings.md` (ガードレール)
- `.rgignore` (`rg` (ripgrep) が読む除外の設定。覚書も検索に入るよう、除外を戻している)
- 展開したスキル (`.claude/skills/edit-maintainings/`) とその設計記録

公開側からは `.git/info/exclude` で持ち物が見えず、公開されません。
逆に覚書レイヤーからは、持ち物以外が見えません。

### git mt

覚書のコミットは `git mt` で行います。

```sh
git mt status
git mt add MAINTAININGS/common.md
git mt commit
git mt push
```

- 覚書の変更は、公開側の `git status` には出ません
- **覚書を書く前に、覚書レイヤーを remote に揃えます** (`git mt fetch` の後、遅れていれば `git mt pull --rebase --autostash`)。覚書は別の repo なので、公開側を pull しても揃いません
- **`git mt add .` や `-A` でまとめて足さないこと。** 公開側の `.gitignore` の否定パターン (`!.env.example` など) は覚書レイヤーの exclude より強く、公開側のファイルが未追跡として出ることがあります。
  否定パターンが公開側の追跡済みのファイルを戻すためだけにあるなら、公開側でその行を消すと出なくなります (git は追跡済みのファイルを ignore しないので、追跡は続きます)
- 覚書とコードを同じコミット・PR にはできません。チームへは、覚書の repo への push で共有します
- [コミットスキル (gen-commit-message)](/gen-commit-message/) にコミットを頼むと、覚書レイヤーを自分で見つけ、公開側の変更と覚書の変更を同じ主題ごとに分けて、覚書の方は `git mt` でコミットします

### 2 つのフック

| フック | 止めるもの |
|---|---|
| 公開側の pre-commit | 追跡ファイルのパスか中身に語 `maintainings` (大文字小文字を問わない) が現れるコミット。覚書の存在が公開されるため |
| 覚書レイヤーの pre-commit | 持ち物に当たらないパスのコミット |

フックのメッセージは、英語と日本語の両方で出ます。
公開側のフックは、コミットせずに `.claude/skills/edit-maintainings/layer/pre-commit.sh --worktree` でも流せます。
`core.hooksPath` が設定されている、または別のフックが既にあるときは、そのフックには触らず、写しを `hooks/pre-commit-layer` として隣に置きます。
既存のフックの 2 行目 (`#!/bin/sh` などの次) に次の 1 行を足すと働きます。**足すまでは、公開側への漏れは止まりません。**

```sh
h=$(git rev-parse --git-common-dir)/hooks/pre-commit-layer; [ ! -x "$h" ] || "$h" || exit 1
```

足すかどうかは聞かれます。写しが無い人の環境では何もしないので、リポジトリで共有しているフックにも足せます。

### 壊さないための注意

- **公開側で `git clean -fdx` を流すと、覚書のファイルも消えます。** 公開側からは ignore されたファイルに見えるためです。
  コミット済みなら `git mt checkout -- .` で戻りますが、未コミットの書きかけは失われます
- 覚書を公開側に `git add -f` しないこと。フックが止めますが、`--no-verify` では素通りします
- `git worktree` で作った作業ツリーには、覚書がありません。重ね方と注意は [チームメンバーと worktree](./team) にあります

### 似た道具との違い

同じ作業ツリーに 2 つ目の git dir を重ねる道具は、ほかにもあります。

| 道具 | 違い |
|---|---|
| <span class="nowrap">[git-dupe](https://github.com/BrianWeiHaoMa/git-dupe)</span> | 仕組みはほぼ同じ (`.git` の中の 2 つ目の git dir と `.git/info/exclude`)。個人のファイル向けで、公開側の追跡ファイルに覚書の存在が出ないようにするフックは無い。worktree の git dir は `git worktree remove` で一緒に消える。使う人それぞれがバイナリを入れる |
| <span class="nowrap">[git-side](https://github.com/Solexma/git-side)</span> | bare リポジトリをプロジェクトの外に置き、公開側には触らない。push と pull が強制 (手元か remote のどちらかが勝つ) で、チームで書き合う用途には向かない |
| <span class="nowrap">[GitOne](https://github.com/devidevio/gitone)</span> | ルートの `.git` を無くし、全部のリポジトリを `gitone` 経由で操作する。push のときの所有の検査は強いが、`.git` を前提にする道具が生の git として使えなくなる。私有のリポジトリを公開側の設定に書くと、存在が出る |

覚書スキルのレイヤー構成は、公開側を普通の git リポジトリのまま保ち、覚書の存在を公開側に一切出さないことと、チームで覚書を書き合うことに絞っています。
