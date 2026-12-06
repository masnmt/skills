# Step 1: 準備 (base・テンプレート・変更の読み出し)

## 用語

以降、次の 2 つを区別する。混ぜると壊れる。

| 記法 | 中身 | 例 | 使う場所 |
|---|---|---|---|
| `<base>` | ブランチ名だけ | `main` | `pr.sh create` の 1 行目、`git fetch origin <base>` |
| `<base-remote>` | リモート追跡ブランチ | `origin/main` | `git log` / `git diff` の基点。比較は常にこちら |

`<base>` に `origin/` を含めない。

## 準備を流す

下記をそのまま実行する。判定を自分で組み立てないこと。

```bash
"<スキルのディレクトリ>/references/pr.sh" prepare --fetch [--head <branch>] [<base>]
```

利用者がブランチを指定していたら、**PR 先 (base) か PR 元かを見分けて渡す。**
取り違えると、PR 元が base として扱われてコミットが無い (終了 6) になる。

- PR 先 (「develop に向けて」) → `<base>` に渡す（`origin/` 付きでもよい）
- PR 元が今いるブランチと違う (「feature-x の PR を作って」・重ねた PR) → `--head <branch>` に渡す。
  受け付けるのはローカルのブランチだけ (無ければ終了 64)
- どちらか決められなければ、流す前に利用者に聞く

base の決定・fetch・テンプレート検出・コミットと差分の読み出し・`gh=` と `push=` を
1 回で出す。**終了ステータスで分岐する。** `retry=https` が付いていたら HTTPS へ
読み替えて fetch を通したということ。

| 終了 | すること |
|---|---|
| 0 | 下の「確認」へ |
| 1 | 下記を表示して入力を待ち、PR 先のブランチを `<base>` に渡して再実行。`local=` があれば再実行せずに終了する |
| 2 | `references/broken-head.md`。stderr の `dangling=` を使う |
| 3 | 下記を表示して聞く。黙って続行しないこと |
| 4 | 下記を表示して聞く。黙って続行しないこと |
| 6 | コミットが無い。PR にするものが無いと伝えて終了する。利用者が名指したブランチを `<base>` に渡していたら、PR 元 (`--head`) の取り違えでないか先に確かめる |
| 64 | 引数を確かめて呼び直す。`--head` のブランチがローカルに無いときもこれ (stderr が理由) |

終了 1 のとき。**stderr に `missing=` があれば、候補はあったがその ref が origin に
無かったということ。** 何が無かったかと、どこから来た名前か (`from=`) を添える。

```text
PR 先 (base) のブランチ名を入力してください。
```

```text
指定された develop は origin にありません（gh-merge-base の設定から取りました）。
PR 先 (base) のブランチ名を入力してください。
```

**`local=` も出ていたら、そのブランチはローカルにだけある** (重ねた PR の下のブランチを
まだ push していないなど)。PR 先は origin に要るので、先に push してもらうよう伝えて
終了する。**このスキルから base を push しないこと** — 確認で承認されるのは PR 元の push だけ。

```text
feat-a はローカルにだけあり、origin にありません。PR 先のブランチは origin に要ります。
feat-a を push するか、先に feat-a の PR を作ってから、もう一度呼んでください。
```

終了 3 と 4 のとき。続行するなら `base_remote=` の値をそのまま使い、`pr.sh prepare` を
**`--fetch` 無しで**流し直して残りの出力を得る (`--head` と `<base>` は同じものを渡す)。
**ローカルの `<base>` には落とさない。**
終了 3 なら 1 行目を「認証できないため」に変える。

```text
リモートに到達できないため origin/main が最新か分かりません。
手動で fetch/pull してから進めますか？

YES なら、いったん中断します。fetch/pull 後にもう一度呼んでください。
NO なら、最後に取得できた内容のまま続けます。
```

- **YES**: ここで終了する。本文は作らない
- **NO**: 続行する

## 確認

**`source` が `gh-merge-base` か `origin/HEAD` で、かつ `confirm=0` なら聞かない。**
1 行出して Step 2 へ。

```text
base branch: origin/main（origin/HEAD から検出）
```

聞くのは次のとき。

- `source=argument`
- 終了 1 から入力を受けて再実行したとき
- **`confirm=1`**。`upstream_differs=` が出ていたら、ローカルの `<base>` が別リモートを
  追跡している。**比較は `base_remote=` の方で行う**ことを伝えて確かめる

```text
ローカルの main は upstream/main を追跡していますが、比較と PR は origin/main
に対して行います。よろしいですか？
```

```text
origin/main への PR を作成します。
OK か、違うブランチ名を入力してください。
```

## PR テンプレート

`prepare` の出力の `template=` / `choice=` で決まる。どちらも無ければ何も聞かずに
このスキルの様式で進む。

- **`template=` がある**: `references/pr-template.md` に従う。**テンプレートの構成が
  優先で、このスキルの 5 節を押し付けない。** 足すのは書き方の規則の方
- **`template=` と `choice=` が両方ある**: `template=` を使う。`PULL_REQUEST_TEMPLATE/`
  の方は URL の `?template=` で明示したときだけ使われるもので、既定ではない。
  `choice=` が在ることは Step 2 の確認の注記に出す
- **`choice=` だけが複数ある**（複数テンプレート形式）: `=== commits ===` の
  コミットメッセージを読んでどれに当たるかを決める。決まらなければ
  `pr-template.md` の「適用をやめるとき」へ

## 次

`<base>`・`<base-remote>`・テンプレートの判断を控えたまま
`references/step2-message.md` を読む。
