# Step 3: 生成する

## 生成のスクリプトを流す

**`assets/generate.sh` で写して埋める。** 手で写すと、写し漏れと埋め残しが出る。

```bash
bash <スキルのディレクトリ>/assets/generate.sh <backend> <環境のフォルダ> KEY=VALUE...
# 例
bash <スキルのディレクトリ>/assets/generate.sh php-apache docker/rental-server \
  PROJECT=myapp-rental-server 'HOSTS=myapp.localhost, localhost' 'HOST_LIST=myapp.localhost localhost' \
  HTTPS_PORT=443 HTTPS_URL=https://myapp.localhost/ UPSTREAM=apache:80 HTTP_PORT=8080 \
  SITE=../../dist/site DOCROOT=public PHP_VERSION=8.5 MAX_BODY=16 UID="$(id -u)" GID="$(id -g)" ENV_DIR=docker/rental-server
```

- **環境のフォルダが既にあれば、何もせずに止まる**（終了コード 1）。Step 1 の「既にあるとき」に戻る
- **埋め残しがあれば、場所を出して終了コード 3 で止まる。** 出たプレースホルダを `KEY=VALUE` で足し、フォルダを消してから流し直す（生成したばかりで手を入れていないので、消してよい）
- **README の書き起こしの分（`__TITLE__` など）は埋めずに残し、一覧を出す。** 下の「README を書く」で書き起こす
- 値に空白を含むものは、引用符で囲む（`'HOSTS=myapp.localhost, localhost'`）

## 写すもの（スクリプトがすること）

環境のフォルダ（Step 1 の置き場所）に、次を写す。`.template` は外して置き、プレースホルダを埋める。

| 元（`assets/` の下） | 先（環境のフォルダの下） | いつ |
| --- | --- | --- |
| `front/issue-certs.sh` | `issue-certs.sh` | いつも |
| `front/certs.gitignore` | `certs/.gitignore` | いつも（そのまま） |
| `front/Caddyfile.template` | `caddy/Caddyfile` | backend が `caddy/Caddyfile.template` を持たないとき |
| `php/Dockerfile.template`・`php/local.ini.template` | `php/Dockerfile`・`php/local.ini` | `php-caddy`・`php-nginx`・`php-apache` |
| `backends/<backend>/` の中身 | 同じ相対パス | いつも。`README.md.template` は下の「README を書く」 |

**`backends/<backend>/` は、一覧で拾わずに全部写すこと。** backend にファイルが増えると、一覧は黙って古くなる。
backend の中に `caddy/Caddyfile.template` があれば、`front/Caddyfile.template` の代わりにそれを使う（`static`・`proxy`・`php-caddy`）。

## プレースホルダ（`KEY=VALUE` で渡すもの）

`__名前__` の形。スクリプトには `名前=値` で渡す。

| プレースホルダ | 中身 | 例 |
| --- | --- | --- |
| `__PROJECT__` | compose のプロジェクト名 | `myapp-rental-server` |
| `__HOSTS__` | Caddy のサイトのアドレス（ホスト名を `, ` で区切る） | `myapp.localhost, localhost` |
| `__HOST_LIST__` | `issue-certs.sh` に渡すホスト名（空白で区切る） | `myapp.localhost localhost` |
| `__HTTPS_PORT__` | ホストに出す HTTPS のポート | `443` |
| `__HTTPS_URL__` | 開く URL（`https://<最初のホスト名>/`。443 以外なら `:<port>` を付ける） | `https://myapp.localhost/` |
| `__UPSTREAM__` | Caddy が渡す先（`front/Caddyfile.template` を使うとき） | `nginx:80`・`apache:80` |
| `__UID__` / `__GID__` | PHP を動かす利用者（既定は生成する人の `id -u` / `id -g`） | `1000` |
| `__ENV_DIR__` | リポジトリのルートから見た環境のフォルダ（README の使い方に出る） | `docker/rental-server` |

backend に固有のプレースホルダは、`references/backend-<backend>.md`（PHP の共通のものは `references/backend-php.md`）にある。

## 証明書を発行する

```bash
bash <環境のフォルダ>/issue-certs.sh
```

`certs/local.pem` と `certs/local-key.pem` ができる。ホスト名を変えたら、`issue-certs.sh` の `HOSTS` を直して流し直す（Caddy は起こし直す）。

**`certs/` が git に出ないことを確かめる。**

```bash
git -C <リポジトリ> status --porcelain -uall <環境のフォルダ>
```

`certs/.gitignore` のほかに `certs/` の中のファイルが `??` で出たら、無視できていない。コミットする前に直す。

## README を書く

スクリプトが `backends/<backend>/README.md.template` を `README.md` として置き、次の 2 つの節を差し込んである。

- `__CERTS_SECTION__` … `front/certs-section.md` の中身（証明書と、マシンに 1 回だけすること）
- `__PHP_SECTION__` … `php/README-section.md` の中身（PHP の構成だけ。PHP のコンテナに合わせてあるもの）

残りのプレースホルダは、どれもリポジトリの事情なので書き起こす。

| プレースホルダ | 中身 |
| --- | --- |
| `__TITLE__` | README の見出し（何のための環境か） |
| `__PURPOSE__` | 何を、何のために動かすかの 1〜2 文 |
| `__BUILD_COMMANDS__` | 配信するものを作るコマンド（生成物を配信しないなら、行ごと消す） |
| `__SERVE_NOTES__` | 配信するものについての注意（作り直すと消えるもの・初めにすること）。無ければ消す |

**テンプレートの決まった文にも、アプリに固有の注意を足してよい。** たとえば、アプリが `localhost` を特別に扱う（`localhost` では HTTPS でない注意を出さない、など）なら URL の表に、
`.htaccess` で守る作りがアプリのドキュメントにあるなら、その節の名前を添える。
テンプレートのままだと一般の言い方しか残らず、そのアプリで何を確かめられるのかが読み取れない（最初の版を実例で作り直したとき、手で書いた README にあったこの 2 つが落ちた）。

リポジトリの README に環境の一覧（構成の節など）があれば、1 行足すかを利用者に聞く。

## 生成したら

- `shellcheck <環境のフォルダ>/issue-certs.sh`
- `docker compose -f <環境のフォルダ>/compose.yml config -q`（書式と補間の確認）

## 次

`references/step4-verify.md` を読む。
