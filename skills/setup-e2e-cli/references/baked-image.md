# 依存を焼き込んだイメージ（bind mount との競合）

## 何が起きるか

テストコードの木を bind mount する構成（`-v <repo>/frontend:/work`）で、イメージ側の
`/work/e2e/node_modules` に `npm ci` の結果を置くと、**実行時に host 側の内容で覆われて消える**。
host に空の `node_modules` ディレクトリがあるとそれが被さる（実測）。

`Cannot find module '@playwright/test'` になる。

## 対処

**bind mount が届かない場所に入れる。**

1. `/opt/e2e-deps` に `package.json` / `package-lock.json` を COPY して `npm ci`
2. `NODE_PATH=/opt/e2e-deps/node_modules` を通す（CJS の `require` 用。playwright の CLI は CJS）
3. **`/node_modules` → `/opt/e2e-deps/node_modules` の symlink を張る**

3 が効く理由: Node は import 元から**上方向に** `node_modules` を探す。
`/work/e2e/tests/*.spec.ts` からは `/work/e2e/node_modules`（bind mount で空）→
`/work/node_modules` → `/node_modules` と辿るので、`/` 直下の symlink で必ず当たる。
**`/` 直下なので bind mount に潰されない**（`/work/e2e/node_modules` への symlink では潰される）。

採らなかった案:
- **匿名 volume を被せる** — volume のライフサイクル管理と「中身を入れる工程」が復活する
  （まさに消したい工程）
- **bind mount を細かく分ける** — 使い捨て spec を置いて走らせる運用が壊れる

## 検証

**必ず bind mount を被せた状態で**確認すること（被せずに確認すると通ってしまう）:

```bash
docker run --rm -v "$PWD/<app>:/work" -w /work/e2e --entrypoint sh <image> -c '
  node -e "console.log(require.resolve(\"@playwright/test\"))"
  npx playwright test --list | tail -2
'
```

## 陳腐化の検知

タグを **Dockerfile と依存 lock の内容ハッシュ**にする（`sha256sum | cut -c1-12`）。
中身が変われば別タグになるので、実行時にハッシュを再計算して不在なら自動で build し直せる。
これで「lock を更新したのに `init` を忘れて古い依存でテストしていた」が構造的に起きない。

**Playwright のバージョンはイメージタグと厳密一致が必須**（不一致はブラウザ起動失敗の主因）。
版は Dockerfile に書かず、`package-lock.json` から読んで `--build-arg` で `FROM` のタグに渡す
（`npm ci` が入れるのは lock の版なので、そこを正にすれば食い違いが起きない）。
ブラウザは base image に同梱されているので `PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1` を付ける。
