# 差分を読まないファイル

**ロックファイルは `git diff HEAD` の対象から外す。** 差分を取ってもそこから変更の意図は
読み取れず、数千行のノイズで本来読むべき変更が埋もれる。

`package-lock.json` `yarn.lock` `pnpm-lock.yaml` `bun.lockb` `composer.lock`
`Gemfile.lock` `Cargo.lock` `poetry.lock` `uv.lock` `go.sum` など。

バイナリは除外しなくてよい。`git diff` が `Binary files ... differ` の 1 行しか
出さないので、何 MB あってもノイズにならない。

**`git diff HEAD --stat` に実際に出てきたものだけ**を除外する。
存在しないパスを並べても意味がない。

```bash
git diff HEAD -- ':(exclude)*package-lock.json' ':(exclude)*pnpm-lock.yaml'
```

**先頭の `*` を省かないこと。** 省くと最上位のものにしか一致せず、
`frontend/package-lock.json` のような入れ子が除外されない (実測)。
pathspec の `*` は `/` にも一致するので、これで深さを問わなくなる。

**除外するのは diff を読むときだけで、コミット対象からは外さない。**

変更詳細には、**diff ではなく原因になった変更のほうから**書く。
「依存を更新したから `package-lock.json` が変わった」のであって、
ロックファイルの中身は根拠にならない。
