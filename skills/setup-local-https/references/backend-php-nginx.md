# backend: php-nginx（Caddy ＋ nginx ＋ PHP-FPM）

PHP で、`.htaccess` が要らないときの構成。nginx が配信し、`.php` を PHP-FPM に渡す。前段の Caddy が TLS を終える。
**nginx は `.htaccess` を読まない。** `.htaccess` に頼るアプリや、Apache の振る舞いを確かめたいなら `php-apache` にする。

```
Caddy（:443。TLS を終える）→ nginx（:80）→ PHP-FPM（:9000）
```

PHP に共通のこと（プレースホルダ・PHP のコンテナの設定・接続元の IP アドレス）は `references/backend-php.md` にある。先に読む。

`__UPSTREAM__` は `nginx:80`。

## 合わせてあるもの（nginx）

- **送れる大きさ（`client_max_body_size`）を、PHP の `post_max_size` とそろえる。** **nginx の既定は 1m で、1MB を超える要求が 413 になる**（PHP の設定を上げても、nginx で止まる）
- **`SCRIPT_FILENAME` を自分で渡す。** nginx の公式イメージの `fastcgi_params` には `SCRIPT_FILENAME` が無い。無いと PHP-FPM が「File not found.」を返す
- **PATH_INFO 付き（`/index.php/…`）も PHP に渡す**（`fastcgi_split_path_info`）。Apache のレンタルサーバと同じ振る舞い
- **`.` で始まるものは出さない**（`deny all`）。アプリが書き込みの途中に作る一時ファイルや、`.env`・`.git`・`.htaccess` を公開ディレクトリに置いてしまったときのため
- **接続元の IP アドレスを戻す**（`set_real_ip_from` と `real_ip_header X-Forwarded-For`）。戻さないなら、`nginx/default.conf` の `set_real_ip_from`・`real_ip_header`・`real_ip_recursive` の行を消す
- **`$_SERVER['HTTPS']` だけで HTTPS を見分けるアプリなら**、`nginx/default.conf` のコメントのとおりに `X-Forwarded-Proto` から `HTTPS` を作って渡す。どちらにするかは、真似たいサーバに合わせて利用者が決める

## 合わせていないもの

- **Apache と `.htaccess`**（`.htaccess` で守る作りは確かめられない。要るなら `php-apache`）
- `references/backend-php.md` の「合わせていないもの」

README にも書く（テンプレートにある）。
