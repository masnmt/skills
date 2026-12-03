# backend: proxy（Caddy だけ。ホストで動いているアプリのサーバへ）

ホストで動いているアプリのサーバ（Node.js の開発サーバなど）の前に Caddy を置き、HTTPS で開けるようにする。後ろのコンテナは無い。
アプリのサーバは、これとは別に起こしておく（Caddy は渡すだけ）。

```
Caddy（:443。TLS を終える）→ ホストの 127.0.0.1:<アプリのポート>
```

## プレースホルダ

| プレースホルダ | 中身 | 例 |
| --- | --- | --- |
| `__APP_PORT__` | ホストでアプリのサーバが待っているポート | `5173` |

`__UPSTREAM__`・`__SITE__`・`__HTTP_PORT__` は使わない（`caddy/Caddyfile.template` を backend が持つ）。

## 合わせてあるもの

- **Caddy をホストのネットワークで動かす**（compose の `network_mode: host`）。コンテナのネットワークからは、ホストの 127.0.0.1 に届かない。
  アプリのサーバを 0.0.0.0 で待たせれば `host.docker.internal`（`host-gateway`）でも届くが、そうすると LAN にもアプリのサーバが出るので、こちらにした。
  Linux の Docker（WSL の中の Docker Engine を含む）で動く（実測）
- **Docker Desktop（macOS など）では、ホストのネットワークは 4.34 以降の、設定で入れる機能。** Settings → Resources → Network の「Enable host networking」を入れてから起こす（入れていなければ、利用者に入れてもらう）。
  Docker Desktop かは `docker info --format '{{.OperatingSystem}}'` が `Docker Desktop` を返すかで分かる。
  **Docker Desktop で `proxy` が動くかは確かめていない。** Docker の文書は、ホストのネットワークが TCP と UDP の層で働き、コンテナからホストのサーバに届くと書くが、127.0.0.1 にだけ出したホストのサーバに届くか・Caddy の `default_bind 127.0.0.1` がホストの 127.0.0.1 に出るかは書いていない。
  起こした後、Step 4 の確かめで開けなければ、作らずに利用者に伝える（生成したフォルダを消すかは利用者に聞く）
- **Caddy は 127.0.0.1 にだけ出す**（`default_bind 127.0.0.1`）。ホストのネットワークで動くので、`ports` の代わりにこれで絞る
- **HTTPS のポートは `https_port` で決める。** ホストのネットワークでは、Caddy がホストのポートを直接取る
- **80 番と管理用のポートを取らない**（`auto_https disable_redirects` と `admin off`）。取ると、ホストのほかのサーバやほかの Caddy とぶつかる。
  `admin off` が無いと、Caddy の管理用のポート（127.0.0.1:2019）がホストに出る（実測）
- **アプリには HTTP で渡し、`X-Forwarded-Proto: https` を付ける。`Host` はそのまま渡す。** WebSocket もそのまま通る（開発サーバの HMR など）
- **アプリのサーバが `Host` を確かめるなら、ホスト名を許す設定が要る。** Vite は既定で `localhost` と `*.localhost` を許す。`*.localhost` 以外の名前にしたら、アプリの側（Vite なら `server.allowedHosts`）に足す

## 合わせていないもの

- **本番の前段（ロードバランサや CDN）に固有の振る舞い**と、**実際の証明書**

README にも書く（テンプレートにある）。
