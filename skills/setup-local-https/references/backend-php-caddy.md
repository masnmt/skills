# backend: php-caddy（Caddy ＋ PHP-FPM）

PHP で、`.htaccess` が要らず、相手のサーバの Web サーバ（nginx・Apache）の振る舞いまでは真似なくてよいときの構成。一番小さい。
Caddy が TLS を終え、公開ディレクトリを配信し、`.php` を PHP-FPM に直接渡す（`php_fastcgi`）。

```
Caddy（:443。TLS を終え、PHP-FPM に直接渡す）→ PHP-FPM（:9000）
```

PHP に共通のこと（プレースホルダ・PHP のコンテナの設定）は `references/backend-php.md` にある。先に読む。
ただし、HTTPS の見分け方と接続元の IP アドレスは、Web サーバを挟む構成とは違う（下）。

`__UPSTREAM__` は使わない（`caddy/Caddyfile.template` を backend が持つ）。`__HTTP_PORT__` も使わない（TLS 無しの直の口を出さない）。

## 合わせてあるもの（Caddy から PHP-FPM へ）

- **PHP には `$_SERVER['HTTPS']` が `on` で届き、`X-Forwarded-Proto: https` も付く**（実測）。Caddy が TLS を終えて自分で FastCGI を話し（`HTTPS=on`）、`php_fastcgi` は中で `reverse_proxy` を使うので `X-Forwarded-*` も付ける。
  **TLS を前段のプロキシで終えるサーバ（`HTTPS` が無く、`X-Forwarded-Proto` だけで見分ける）の振る舞いを確かめたいなら、この構成では足りない。** `php-nginx` か `php-apache` にする
- **接続元の IP アドレスは戻さなくてよい。** PHP-FPM に渡すのが Caddy 自身なので、`REMOTE_ADDR` は Caddy に届いた接続元になる（ホストから開くと、Docker のゲートウェイ）
- **送れる大きさ（`request_body` の `max_size`）を、PHP の `post_max_size` とそろえる。** Caddy の既定には上限が無い
- **無いファイルは 404 にする**（`php_fastcgi` の `try_files {path} {path}/index.php =404`）。`php_fastcgi` の既定は、無いパスを `index.php` に集める（フレームワーク向け）。
  レンタルサーバと同じ振る舞いにするため 404 にしている。フレームワークを動かすなら、`try_files` の行を消す
- **PATH_INFO 付き（`/index.php/…`）も渡す**（`php_fastcgi` の既定の `split_path .php`）
- **`.` で始まるものは出さない**（`@hidden` で 403）。`php-nginx` と同じ
- **TLS 無しの直の口は出さない。** Caddy しか前に立たないので、HTTP で開いたときの振る舞いを見るなら Caddy に HTTP のサイトを足すことになる。要ると言われたときだけ足す

## 合わせていないもの

- **Web サーバ（nginx・Apache）に固有の振る舞いと `.htaccess`**
- `references/backend-php.md` の「合わせていないもの」

README にも書く（テンプレートにある）。
