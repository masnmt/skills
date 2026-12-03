- **PHP の設定。** `php.ini-production` を元にし、送れる大きさ（`post_max_size`・`upload_max_filesize`）だけを足した（`php/local.ini`）。
- **PHP を動かす利用者。** 共用のレンタルサーバの多くと同じく、ファイルの持ち主と同じ利用者で動かす。
  持ち主と違う利用者で動かすときの書き込みの権限を見るなら、`LOCAL_UID`・`LOCAL_GID` を変えて起こし直す（`www-data` は 33）。
- **`open_basedir`。** PHP が読み書きできる場所を限るレンタルサーバもある。試すなら `php/local.ini` の行を外して `docker compose up -d --build`。
