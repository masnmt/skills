# Step 4: 起こして確かめる

**確かめのコマンドは bash のスクリプトに書いて流す。** zsh では、変数に入れた引数（`R='--resolve …'` など）が空白で分かれず、curl が 1 つの引数として受け取って落ちる（実測）。

## 起こす

```bash
docker compose -f <環境のフォルダ>/compose.yml up -d --build
docker compose -f <環境のフォルダ>/compose.yml ps
```

`port is already allocated` で落ちたら、Step 1 のポートを選び直す（`proxy` はホストのポートを直接取るので、`address already in use` で落ちる）。
ほかの理由でポートを取れないとき（macOS で 1024 より小さい番号を取れない、など）も、8443 などの番号に替える。

## HTTPS で開けるか（証明書の検証を飛ばさない）

**`curl -k` で確かめないこと。** `-k` は証明書の検証を飛ばすので、mkcert の証明書が使われていなくても（Caddy が自分の認証局で出していても）通ってしまう。
mkcert の認証局を渡して検証させる。

```bash
ca="$(mkcert -CAROOT)/rootCA.pem"
curl -sS --cacert "$ca" -o /dev/null -w '%{http_code}\n' https://<ホスト名>:<port>/
curl -sS --cacert "$ca" -v -o /dev/null https://<ホスト名>:<port>/ 2>&1 | grep -E 'subjectAltName|issuer:'
```

- `issuer` が `mkcert <利用者>@<ホスト名>` であること
- 証明書に入れたホスト名ごとに開けること（`localhost` も入れたなら、それも）
- curl（8.x）は `*.localhost` を DNS を引かずにループバックへ向けるので、`--resolve` は要らない

## 構成ごとの確かめ

| backend | 確かめること |
| --- | --- |
| `static` | 配信するフォルダのファイルが 200 で返る。`Accept-Encoding: gzip` を付けると `Content-Encoding: gzip` が付く |
| `proxy` | アプリのサーバの応答が返る（止めると 502）。ホストで `ss -ltn`（macOS は `lsof -nP -iTCP -sTCP:LISTEN`）を見て、Caddy が 127.0.0.1 の HTTPS のポートだけを取っている（80 番と 2019 番を取っていない） |
| `php-caddy`・`php-nginx`・`php-apache` | 下の「PHP の構成」 |

## PHP の構成

```bash
# PHP の版・動かしている利用者・送れる大きさ
docker compose -f <環境のフォルダ>/compose.yml exec -T php \
  php -r 'echo PHP_VERSION, " uid=", posix_getuid(), " post_max_size=", ini_get("post_max_size"), PHP_EOL;'
# 公開ディレクトリの外は出ない（設定ファイルなど）
curl -sS --cacert "$ca" -o /dev/null -w '%{http_code}\n' https://<ホスト名>:<port>/<公開ディレクトリの外のファイル名>   # 404
```

**後ろのアプリが HTTPS と判定するかを、アプリの振る舞いで 1 つ確かめる。** 何で見えるかはアプリによる。見つからなければ、何で確かめるかを利用者に聞く。

| 見えるもの | 確かめ方 |
| --- | --- |
| Cookie の `Secure` | HTTPS で開くと `Set-Cookie` に `secure` が付き、TLS 無しの直の口では付かない |
| アプリが組み立てる URL | リダイレクト先（`Location`）やページの中の絶対 URL が `https://` になる |
| HTTPS でないときの注意 | アプリが出す注意が、HTTPS では出ず、直の口（`localhost` 以外の名前で開く）では出る |

**アプリのフォルダに確かめ用のファイルを置かない。** 配信しているのは利用者のアプリで、消し忘れると残る。
（`.htaccess` の確かめのように、置かないと確かめられないものは、利用者に聞いてから置き、終わったら消す）

構成に固有の確かめ:

| backend | 確かめること |
| --- | --- |
| `php-caddy` | `.` で始まるもの（`/.hidden`）が 403。無いファイル（`/nope.php`）が 404 |
| `php-nginx` | `.` で始まるもの（`/.hidden`）が 403。接続元の IP を戻すなら、アプリの振る舞い（IP ごとの数え方など）で確かめる |
| `php-apache` | `/.htaccess` が 403。公開ディレクトリに置いた `.htaccess` が効く（アプリが置いているものがあればそれで。無ければ利用者に聞く）。`docker compose logs apache` にモジュールや `.htaccess` の読み込みのエラーが無い |

## ブラウザで開く

**ブラウザで警告が出ないことは、利用者に確かめてもらう。** curl が通っても、ブラウザ（WSL2 なら Windows 側）の信頼ストアに認証局が無ければ警告が出る。
出たら Step 2 に戻る。

**ブラウザが名前を引けない（警告ではなく「サーバが見つからない」）なら、`/etc/hosts` に `127.0.0.1 <名前>.localhost` を足してもらう。** 書き換えは sudo が要るので、利用者に流してもらう。
`*.localhost` を自分でループバックへ向けないブラウザ（Chrome と Firefox は向ける）で起こる。

## 報告

作ったもの（環境のフォルダ・URL）、確かめたこと、利用者に残ること（ブラウザでの確認・Windows への取り込み・コミット）を書く。
**`certs/` がコミットに入らないこと**も書き添える。
