# HTTPS 経路での push の再試行

`pr.sh create` が終了 3 を返したときだけ、この手順を使う。
終了 4（読み替えられない）と 5（認証以外）では使わない。

fetch はここに来ない。 `pr.sh prepare --fetch` が自分で HTTPS へ読み替えて
再試行する。リモートを読むだけで副作用がないので確認が要らない。

## なぜ通るのか

`gh auth setup-git` 済みの環境なら、git の credential helper に `gh` が登録されている。
これは `https://github.com` に対する設定なので、remote が SSH URL だと使われない。
URL を HTTPS に読み替えれば同じ操作が通る。

前置詞の導出はスクリプトが持っている。 終了 3 のとき stdout に `prefix=<前置詞>` が
出るので、それを利用者に見せるだけでよい。**自分で `git@<host>:` を組み立てないこと** —
remote に `git@` が無い形（`github-host:owner/repo`）があり、以前それで復旧経路が
死んでいた。

## 承諾を取る

**push は必ず確認を取ること。** 経路を変えるとはいえリモートを書き換える操作で、
しかも当初の想定とは別の認証情報で認証する。Step 2 で得た承認は「SSH で push してよい」
までで、別の認証情報を使う許可までは含まれていない。

```text
SSH では認証できませんでした（鍵にパスフレーズが必要か、鍵が登録されていません）。
gh の認証情報を使えば HTTPS 経路で push できます。
リポジトリの設定は変更せず、この push の間だけ経路を切り替えます。

  読み替え: github-host: → https://github.com/

push してよいですか？
自分で push してから続けることもできます（push したら、そう伝えてください）。
```

## 承諾されたら

本文は終了 3 の時点で `.git/PR_MESSAGE.txt` に退避済みなので、そのまま流し込む。

```bash
"<スキルのディレクトリ>/references/pr.sh" create --https < .git/PR_MESSAGE.txt
```

| 終了 | すること |
|---|---|
| 0 | push と PR 作成まで済んでいる。`url=` を表示する |
| 4 | 読み替えても認証できなかった（または gh 側の失敗）。「作成しなかったとき」へ |
| 5 | 認証以外で落ちた。「作成しなかったとき」へ |

- **断られた場合**: PR は作成せず、`references/step3-create.md` の
  「作成しなかったとき」へ（本文は退避済み）
- 読み替えはその 1 コマンドの間だけ有効で、`url.*` の設定はリポジトリに残らない
  （スクリプトが `-c` で渡している。実測で確認済み）
- **`gh` が無いときは終了 4 になり、ここには来ない。** 借りる認証情報が無いので
  再試行しても意味がない

## 利用者が自分で push したとき

承諾の代わりに「push した」と返ってきたら、**`--https` を付けずに**流し直す。
`create` は `origin/<branch>` がローカルと一致していれば push を飛ばすので、
PR の作成だけが起きる。

```bash
"<スキルのディレクトリ>/references/pr.sh" create < .git/PR_MESSAGE.txt
```

終了の扱いは `references/step3-create.md` の表のとおり。
**また終了 3 になったら、手元の `origin/<branch>` が古い** (別の clone や端末から
push した)。この clone で `git fetch origin <branch>` を流してもらうか、上の承諾を
取り直す。fetch を自分で組み立てて流さないこと。
