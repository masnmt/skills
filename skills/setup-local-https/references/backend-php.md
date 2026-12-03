# PHP の構成に共通のこと（php-caddy・php-nginx・php-apache）

PHP-FPM のコンテナ（`assets/php/`）と、それを Caddy や Web サーバ（nginx・Apache）から使うときの決まり。
構成に固有のことは `references/backend-php-caddy.md`・`references/backend-php-nginx.md`・`references/backend-php-apache.md` にある。

## プレースホルダ

| プレースホルダ | 中身 | 例 |
| --- | --- | --- |
| `__SITE__` | 環境のフォルダから見た、配信するもの（サイトの一番上）の相対パス | `../../dist/my-site` |
| `__DOCROOT__` | サイトの一番上から見た公開ディレクトリ | `public` |
| `__PHP_VERSION__` | PHP の版（公式イメージ `php:<版>-fpm` のタグ） | `8.5` |
| `__HTTP_PORT__` | TLS 無しの直の口（後ろの Web サーバ）のポート。`php-caddy` では使わない | `8080` |
| `__MAX_BODY__` | 送れる大きさ（MB。数字だけ） | `16` |

**サイトの一番上と公開ディレクトリを分けて渡す。** レンタルサーバでは、設定ファイルや保存した内容を公開ディレクトリの外（1 つ上）に置くことが多い。
PHP にはサイトの一番上ごと、PHP に渡す側（Caddy か Web サーバ）には公開ディレクトリだけを、**同じパス（`/srv/site/…`）で**見せる（渡すスクリプトのパスを、そのまま PHP が開けるように）。
公開ディレクトリが一番上そのものなら、`__DOCROOT__` を `.` にする。

**PHP の版のイメージがあるかを、先に確かめる。**

```bash
docker pull -q php:<版>-fpm && docker run --rm php:<版>-fpm php -v | head -1
```

## 合わせてあるもの（PHP のコンテナ）

- **`php.ini-production` を元にする。** 公式イメージには `php.ini` が無く、PHP の既定値で動く（`display_errors` が出るなど、本番と違う）。`php/Dockerfile` が production を写す
- **送れる大きさを、PHP と、PHP に渡す側でそろえる。** PHP は `post_max_size`・`upload_max_filesize`（`php/local.ini`）。渡す側は backend の文書にある
- **PHP をファイルの持ち主と同じ利用者で動かす**（compose の `user: "${LOCAL_UID:-__UID__}:…"`）。共用のレンタルサーバの多く（suEXEC の形）と同じで、PHP が書いたファイルを、ホストの利用者がそのまま消せる。
  PHP-FPM を root 以外で起こすと、プールの `user = www-data` は無視される（NOTICE が出るだけで動く。実測）。
  持ち主と違う利用者で動かすときの書き込みの権限を見るなら、`LOCAL_UID`・`LOCAL_GID` を変えて起こし直す（`www-data` は 33）
- **Web サーバを挟む構成（`php-nginx`・`php-apache`）では、PHP に `HTTPS` を渡さない。** TLS をプロキシで終えるサーバと同じく、PHP は `X-Forwarded-Proto` で HTTPS を見分ける。
  Caddy の `reverse_proxy` は `X-Forwarded-Proto: https` を付け、`Host` をそのまま渡す（既定）。Web サーバは要求ヘッダを FastCGI に渡すので、PHP には `$_SERVER['HTTP_X_FORWARDED_PROTO']` で届く。
  `$_SERVER['HTTPS']` だけで見分けるアプリのための切り替えは、backend の文書にある。
  `php-caddy` では、Caddy が TLS を終えて自分で PHP-FPM に渡すので、PHP には `HTTPS=on` と `X-Forwarded-Proto: https` の両方が届く（実測）
- **Web サーバを挟む構成では、接続元の IP アドレスを `X-Forwarded-For` から戻す（既定）。** 前段の後ろでは、Web サーバから見える接続元が Caddy のコンテナになる。
  戻さないと、`$_SERVER['REMOTE_ADDR']` で数える仕組み（ログインの失敗の上限など）が、全員で 1 つの IP アドレスを数えることになる（1 人が上限まで失敗すると、全員が締め出される）。
  多くのホスティングは、前段の後ろで接続元を戻している。**戻すかは Step 1 で聞き**、戻さないなら backend の文書のとおりに設定を外す。
  信頼するのはプライベートの IP アドレスの範囲なので、**TLS 無しの直の口からは `X-Forwarded-For` を偽れる**（ホストからつなぐと、接続元が Docker のゲートウェイになるため）。手元で確かめるための口なので、そのままにしている。
  `php-caddy` では戻さなくてよい（PHP-FPM に渡すのが Caddy 自身なので、`REMOTE_ADDR` は Caddy に届いた接続元になる）
- **`open_basedir` は既定では付けない。** 付けているレンタルサーバもある。`php/local.ini` のコメントを外すと試せる

## 合わせていないもの

- **サーバごとの PHP の設定の違い**（無効にした関数・拡張・上限の値）と、**実際の証明書**。
  ここで動いても、実際のサーバで一度は確かめることになる。README にも書く（テンプレートにある）
