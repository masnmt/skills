# 構成の選び方

**要件を満たす一番小さな構成を選びます。** コンテナが少ないほど、本番との違いとして説明することも、壊れる場所も減ります。
どの構成でも、前に立つ Caddy が TLS を終えます。

| 要件 | 構成 | コンテナ |
|---|---|---|
| 静的なファイルだけ (CDN を真似た配信を含む) | `static` | Caddy |
| 別のアプリのサーバ (Node.js の開発サーバなど) | `proxy` | Caddy |
| PHP。`.htaccess` は要らず、Web サーバの振る舞いも真似なくてよい | `php-caddy` | Caddy ＋ PHP-FPM |
| PHP。`.htaccess` は要らないが、nginx のサーバや、TLS を前段のプロキシで終える形を真似たい | `php-nginx` | Caddy ＋ nginx ＋ PHP-FPM |
| PHP。`.htaccess` が要る | `php-apache` | Caddy ＋ Apache ＋ PHP-FPM |

どれにも当たらなければ、スキルは作らずにそう伝えます。

## static

静的なファイルを、Caddy が圧縮して返します (`zstd`・`gzip`)。配信するフォルダは読み取りだけで見せるので、作り直せば起こし直さずに新しいものが出ます。

- CDN のキャッシュの指定 (`Cache-Control`) や、サイトの一番上ではない場所に置く形 (GitHub Pages の `/<リポジトリ名>/` など) は、Caddy の設定のコメントのとおりに足します
- 確かめられないもの: CDN に固有の振る舞い (端のサーバでのキャッシュ・無効化の時間・付け足すヘッダ)

## proxy

ホストで動いているアプリのサーバの前に Caddy を置きます。アプリのサーバは、これとは別に起こしておきます。

- アプリには HTTP で渡し、`X-Forwarded-Proto: https` を付けます。WebSocket (開発サーバの HMR など) もそのまま通ります
- **Caddy をホストのネットワークで動かします。** アプリのサーバが 127.0.0.1 で待っていても届き、LAN にアプリのサーバを出さずに済みます。Caddy も 127.0.0.1 にだけ出します
- アプリのサーバが `Host` を確かめるなら、ホスト名を許す設定が要ります。Vite は既定で `*.localhost` を許します
- **Docker Desktop (macOS など) では確かめていません。** Docker Desktop のホストのネットワークは 4.34 以降の、設定 (Resources → Network の「Enable host networking」) で入れる機能です。入れても開けなければ、スキルはそう伝えます

## php-caddy

Caddy が `.php` を PHP-FPM に直接渡します。一番小さな PHP の構成です。

- PHP には `$_SERVER['HTTPS']` が `on` で届き、`X-Forwarded-Proto: https` も付きます (Web サーバ自身が TLS を終えるサーバに近い形)
- 無いファイルは 404 にします (レンタルサーバと同じ)。フレームワークのように、無いパスを `index.php` に集めるなら、Caddy の設定の `try_files` の行を消します
- `.` で始まるもの (`.env`・書き込みの途中の一時ファイルなど) は出しません
- 確かめられないもの: Web サーバ (nginx・Apache) に固有の振る舞いと `.htaccess`。TLS を前段のプロキシで終えるサーバ (`HTTPS` が無く、`X-Forwarded-Proto` だけで見分ける) の振る舞い

## php-nginx

nginx が配信し、`.php` を PHP-FPM に渡します。前段の Caddy が TLS を終えます。

- PHP には `HTTPS` を渡さず、`X-Forwarded-Proto` で見分けさせます (TLS をプロキシで終えるサーバと同じ)
- 接続元の IP アドレスを、Caddy が付けた `X-Forwarded-For` から戻します。戻さないと、PHP から見える接続元が全員 Caddy になります
- nginx の送れる大きさ (`client_max_body_size`) を PHP とそろえます。nginx の既定の 1m では、1MB を超える要求が 413 になります
- TLS 無しの直の口 (`http://localhost:8080/` など) も出せます。HTTP で開いたときの振る舞いを見るためのものです
- 確かめられないもの: Apache と `.htaccess`

## php-apache

Apache が `.htaccess` を読んで配信し、`.php` を PHP-FPM に渡します。前段の Caddy が TLS を終えます。
前段の nginx の後ろに Apache がいるレンタルサーバも、この形で真似られます (Caddy が前段の nginx の役をします)。

- `.htaccess` は本物の Apache が読みます。`.htaccess` で守る作りが効くかを、そのまま確かめられます
- `.ht` で始まるもの (`.htaccess`・`.htpasswd`) だけを出しません。ほかの `.` で始まるものは出ます (Apache の既定のまま)
- 接続元の IP アドレスと HTTPS の見分け方は、`php-nginx` と同じです
- PHP-FPM で動かすので、`.htaccess` の `php_value`・`php_flag` は効きません。PHP の設定は `.user.ini` で変えます
- 確かめられないもの: 前段のサーバに固有の振る舞い。前段の nginx が静的なファイルを自分で返すサーバでは、そのファイルに `.htaccess` が効きません

## PHP の構成に共通のこと

- **`php.ini-production` を元にします。** 公式のイメージには `php.ini` が無く、そのままでは PHP の既定値で動きます (エラーが画面に出るなど)
- **PHP をファイルの持ち主と同じ利用者で動かします。** 共用のレンタルサーバの多くと同じで、PHP が書いたファイルをホストの利用者がそのまま消せます。違う利用者で動かすときの書き込みの権限を見るなら、`LOCAL_UID`・`LOCAL_GID` を変えて起こし直します
- **`open_basedir` は付けていません。** 付けているレンタルサーバもあるので、PHP の設定のコメントを外すと試せます
- **確かめられないもの:** サーバごとの PHP の設定の違い (無効にした関数・拡張・上限の値) と、実際の証明書。ここで動いても、実際のサーバで一度は確かめます
