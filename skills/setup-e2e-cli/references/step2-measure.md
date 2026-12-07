# Step 2: 既存構成を実測する

ここが一番の落とし穴。外すと「動くように見えて別のものを掴む」形で壊れる。

```bash
# compose のプロジェクト名は name: 未宣言だとディレクトリ名由来になる。
# その prefix がネットワーク名・volume 名に付くので、実名を目で見て確定する。
docker network ls
docker volume ls
rg -n '^name:|^networks:' <対象の compose.yml>

# volume の中身の形（node_modules がルート直下か、subpath か）
docker run --rm -v <volume>:/v alpine ls /v

# .gitignore されているファイル（build が読むものを探す。node_modules と生成物は読み飛ばす）
git -C <アプリのディレクトリ> ls-files --others --ignored --exclude-standard --directory

# smoke のタグ
rg -l '@smoke' <テストコードの場所>
```

確定させる項目:

- **ネットワーク名**（例 `docker_default`）… E2E は external で相乗りする
- **node_modules volume 名と subpath の有無** … subpath を忘れると `vue-tsc: not found` 等になる。
  **volume が無い構成もある**（アプリの木ごと bind mount していると node_modules は
  ホスト側の実ディレクトリになる）。その場合は名前だけ置いて `E2E_BUILD_MODE=0` にする
- **dev の URL** … **`E2E_DEV_BASE_URL` は「起動中のアプリの URL」であって「dev server の
  URL」ではない**（dev / build の軸は「常設スタックに相乗りするか、使い捨てを自分で立てるか」
  で、`common.sh` の `prepare()` がそう分岐している）。**dev server を持たないアプリ
  （Laravel + Livewire、Rails + Hotwire、素の Django）でも、常設スタックの URL をそのまま
  入れれば dev モードは成立する** — 「dev server が無いから使えない」と読まないこと。
  **ドット付きホスト名か確かめる。** Chromium は単一ラベル名を
  HTTPS へ強制アップグレードするので、`app` では繋がらず `app.test` なら通る。
  **アプリが secure context でしか使えない API（`crypto.randomUUID`・Service Worker・
  クリップボードなど）を使うなら、dev モードも HTTPS にする。** `localhost` 以外の HTTP は、
  ドット付きの名前でも secure context にならない。`crypto.randomUUID` が無いままページが何も
  描かず、全件が落ちた（`TypeError: crypto.randomUUID is not a function`）。Chromium の
  `--unsafely-treat-insecure-origin-as-secure=` を launchOptions に足しても効かなかった（実機利用）。
  開発サーバの前に Caddy を置き（資産の `Caddyfile` の build モードと同じ形）、ドット付きの
  名前の HTTPS を `E2E_DEV_BASE_URL` にする:

  ```text
  app.test {
  	tls internal
  	reverse_proxy dev:5173
  }
  ```

  自己署名は、build モードと同じく Playwright の `--ignore-certificate-errors` で受ける。
  **`*.localhost` なら `E2E_CONNECT_TO` が要る** — curl（8.22）も Chromium も DNS を引かずに
  ループバックへ解決するので、ネットワーク上のコンテナからは届かない（alias を足しても
  引かれない。curl は exit 7、Chromium は空の DOM になった）。Chromium 側は
  `playwright.config.ts` で `--host-resolver-rules` に直す（`assets/CONTRACT.md`）
- **build / preview のコマンド名**（`npm run build:e2e` など）
- **アプリのディレクトリ**と、**テストコードの場所**（`package.json` / lock の位置）
- **build が読む `.gitignore` 済みのファイル**（認証情報など）… `check` はコミットの
  スナップショットで build するので、これが入らない。`E2E_CHECK_COPY` に書く。
  **ただし「無視されている」だけでは入れる理由にならない。** 分ける基準は
  **その値が環境ごとに違うか**:

  | 性質 | 例 | 扱い |
  |---|---|---|
  | 全員同じ値で、無いと build が落ちる | `.npmrc`（パッケージレジストリの認証） | コピーする |
  | **環境ごとに値が違う** | `.env`（各自の接続先） | **コピーしない** |

  環境ごとに違うものを持ち込むと、**`check` だけが人によって違う結果になる**（実例:
  各自の `.env` の API ベース URL が絶対 URL になり、mock が効かず `check` だけ落ちた）。
  代わりに**追跡対象の env を mode 別に用意して、そちらを読ませる**。
  **判断に迷うファイルは、中身を読まずにファイルの名前を挙げて利用者に聞く** — 環境差か共通かは
  中身を見ないと決まらないが、認証情報が入っていることがあり、その値を会話に写さない。
  勝手に入れると気付かれないまま `check` が不安定になる
- **アプリのディレクトリがリポジトリのルートか** … ルートなら `check` の置き場所
  `.worktrees/` がアプリの木に入る。`.gitignore` を読まずに木を歩く設定（Vitest の
  include、`tsconfig.json` の include など）がスナップショットを二重に拾うので、除外の差分を
  Step 3 で示す
- **`@smoke` のタグの有無** … `CLAUDE.md` に足す節で、smoke を回す行を残すかが決まる
- **9323 付近が空いているか** … 共有 viewer が Host に出す起点のポート。埋まっていても
  次の番号へ上がるので実測は要らないが、**既に Playwright を直接動かしている構成なら
  そちらを止めること**（同じ画面が 2 経路で出て紛らわしい）
- **build / preview を 1 つのコンテナで賄えるか** … Step 1 の足切りの裏取り。`preview` は
  `E2E_NODE_IMAGE` 1 つで動く単体コンテナなので、配信にアプリサーバーや DB が要るなら
  `E2E_BUILD_MODE=0`。**そのときも build モード用の変数（`E2E_NODE_IMAGE` /
  `E2E_BUILD_CMD` / `E2E_PREVIEW_CMD` / `E2E_NODE_MODULES_VOLUME`）は省略できない** —
  compose の補間は `profiles` の絞り込みより前に走るため（`assets/CONTRACT.md`）

確定した値は `assets/CONTRACT.md` の環境変数に対応する。Step 3 でそのまま埋める。

compose に値を渡す設計をするなら `references/compose-env-vars.md` を読む。
`docker compose config` が通らないとき、bind mount の相対パスが思った場所を
基準に解決されないときも同じ。

## アプリ側に要る対応

資産だけでは完結しない。既に入っているかをここで確認し、無ければ Step 3 で差分を示す。

Vite の `allowedHosts` にドット付き alias が要る（anti-DNS-rebinding。`host: true`
だけでは 403）。

```ts
server:  { allowedHosts: ['app.test'] },
preview: { allowedHosts: ['preview.test'] },
```

spec を絞れるようにするなら `playwright.config.ts` も環境変数から読ませる
（playwright には `testDir` を指す標準の環境変数が無い）:

```ts
testDir: process.env.E2E_TEST_DIR ?? './tests',
outputDir: process.env.E2E_OUTPUT_DIR ?? './test-results',
// reporter の outputFolder も同様
```

これを開けないと、2 本目を足しても全 spec が走る。

## 既存の E2E があるなら: 先に baseline を取る

**移行する前に、旧経路のまま全件を走らせて pass / fail を記録しておく。**

```bash
<既存の E2E の実行コマンド> 2>&1 | tail -30      # 件数と落ちた spec 名を控える
```

取らずに移行すると、既存の失敗を「移行で壊した」と誤認して無関係な調査に入る。

**既存の E2E がこのスキルで作られたものでないなら、この記録の価値はさらに上がる。**
このスキルの産物なら構成が分かっているので後からでも切り分けられるが、素の Playwright
や独自の compose から移る場合は**後から旧経路を再現できないことがある**（コンテナや
volume を消した後だと戻せない）。**旧経路を壊す前に測ること。** 測れない事情がある
なら、そのことを利用者に伝えてから進む（後で失敗が出ても由来を確定できない、と分かった
上で移行するかは利用者の判断）。

## 次

`references/step3-generate.md` を読む。
