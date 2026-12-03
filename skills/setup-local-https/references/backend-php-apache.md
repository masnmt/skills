# backend: php-apache（Caddy ＋ Apache ＋ PHP-FPM）

PHP で、`.htaccess` が要るときの構成。Apache が `.htaccess` を読んで配信し、`.php` を PHP-FPM に渡す（`mod_proxy_fcgi`）。前段の Caddy が TLS を終える。
**前段の nginx の後ろに Apache がいるレンタルサーバ**も、この形で真似られる（Caddy が前段の nginx の役をする）。

```
Caddy（:443。TLS を終える）→ Apache 2.4（:80。.htaccess を読む）→ PHP-FPM（:9000）
```

PHP に共通のこと（プレースホルダ・PHP のコンテナの設定・接続元の IP アドレス）は `references/backend-php.md` にある。先に読む。

`__UPSTREAM__` は `apache:80`。

## 合わせてあるもの（Apache）

- **公式イメージ `httpd:2.4` に、モジュールを足す**（`apache/Dockerfile`）。`.htaccess` でよく使う `mod_rewrite`・`mod_expires`（`mod_headers` は元から有効）と、
  PHP-FPM に渡す `mod_proxy`・`mod_proxy_fcgi`、接続元の IP を戻す `mod_remoteip`。足せなかったら build を止める（黙って足りないイメージを作らない）
- **公開ディレクトリで `.htaccess` を読む**（`AllowOverride All`）。レンタルサーバと同じく、アプリが `.htaccess` で書き換え・アクセスの制限・ヘッダを足せる
- **`.php` は、ファイルがあるときだけ PHP-FPM に渡す**（`<FilesMatch>` の中の `<If "-f %{REQUEST_FILENAME}">` で `SetHandler "proxy:fcgi://php:9000"`）。
  無いファイルを渡すと、PHP-FPM の「File not found.」になる。Apache の 404 にそろえる
- **PATH_INFO 付き（`/index.php/…`）も受ける**（`AcceptPathInfo On`）
- **`.ht` で始まるもの（`.htaccess`・`.htpasswd`）だけを出さない。** 公式イメージの `httpd.conf` の既定のまま。**ほかの `.` で始まるもの（`.env`・書き込みの途中の一時ファイル）は出る** — Apache の既定と同じで、
  `php-nginx`（`.` で始まるものをすべて出さない）とは違う。アプリが `.htaccess` で守っているかを確かめるための構成なので、Apache の既定に合わせている
- **接続元の IP アドレスを戻す**（`RemoteIPHeader X-Forwarded-For` と `RemoteIPInternalProxy`）。戻さないなら、`apache/site.conf` のその 2 行を消す
- **送れる大きさは、PHP の側（`post_max_size`）で決まる。** Apache の `LimitRequestBody` の既定は 1GiB（2.4.54 から）なので、PHP の上限が先に効く
- **`$_SERVER['HTTPS']` だけで HTTPS を見分けるアプリなら**、`apache/site.conf` のコメントのとおりに `SetEnvIf X-Forwarded-Proto https HTTPS=on` を足す。どちらにするかは、真似たいサーバに合わせて利用者が決める
- **`.htaccess` の `php_value`・`php_flag` は効かない。** PHP-FPM で動かすので、PHP の設定は `.user.ini` で変える（mod_php のサーバとは違う）。
  mod_php の振る舞いが要るなら、この構成では足りない（Step 1 で作らずに伝える）

## 合わせていないもの

- **前段のサーバに固有の振る舞い**（前段の nginx が、静的なファイルを自分で返していないか・送れる大きさに上限を設けていないか）。
  前段が静的なファイルを自分で返すサーバでは、そのファイルに `.htaccess` が効かない。ここ（Caddy は全部を Apache へ渡す）では確かめられない
- `references/backend-php.md` の「合わせていないもの」

README にも書く（テンプレートにある）。
