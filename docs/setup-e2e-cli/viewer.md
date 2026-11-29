# 共有 viewer と ui --vnc

## 共有 viewer

`report` と `ui` の画面は、ホストにポートを直接出しません。
代わりに、**リポジトリに 1 つ**立つ Caddy (viewer) がホストの 1 ポートに集め、**ホスト名で行き先を分けます**。

```
http://<E2E_ID>.e2e.localhost:<port>/       直近の HTML レポート (report)
http://<E2E_ID>.ui.e2e.localhost:<port>/    UI mode (ui)
http://<E2E_ID>.vnc.e2e.localhost:<port>/   noVNC (ui --vnc)
```

- **ポートは覚えなくて済みます。** 起点は 9323 で、埋まっていたら 9324、9325 と上げます。取れた番号は `status` と起動時のバナーに出ます
- **`/etc/hosts` も DNS も要りません。** curl も Chromium も `*.localhost` をループバックへ解決します。ブラウザは `*.localhost` を secure context として扱うので、TLS が無くても警告は出ません
- 同じリポジトリの複数の `e2e-cli.sh` の `report` を、同時に開けます。同じポートで、ホスト名だけが違います
- `run` の終了時に出る URL は、その時点ではまだ 502 です。`report` を起動して初めて行き先が立ちます

### ループバックにだけ公開する

viewer は **ホストの 127.0.0.1 にだけ**公開します (資産 1.5.3 から)。
viewer はホスト名だけで行き先を選び、認証がありません。LAN から届くと、UI mode を操作でき、trace (通信の中身・cookie) も読めてしまいます。
`*.localhost` はループバックに解決されるので、閉じても開き方は変わりません。

- **WSL でも Windows のブラウザから開けます。** WSL の NAT モードで、WSL の中の Docker Engine が 127.0.0.1 に公開したポートに、Windows から `localhost` と `*.e2e.localhost` で届きます
- 1.5.2 以前の資産で起こした viewer は、落とすまで前の公開 (LAN から届く) のままです。`run` / `ui` / `report` が警告を出すので、使っている人がいなければ `clean --viewer` で落とします

### 落とし方

viewer は `run` / `ui` / `report` の終了では落ちません。同じリポジトリの別の `E2E_ID` が使っているかもしれないためです。
`clean` でも既定では残ります (`clean --all` でも残ります)。要らなくなったら `clean --viewer` で消します。

資産を入れ替えても、動いている viewer は古い設定のままです。設定が古いと、起動のたびに警告が出ます。

## ui --vnc

`ui --vnc` で起動すると、UI mode から実行したテストが headed のブラウザで動き、その画面を noVNC で見られます。

- UI mode の画面の中にも、同じ画面のパネルが浮かびます。別のタブで大きく見るときは `<E2E_ID>.vnc.e2e.localhost` を開きます
- **閲覧専用です。** VNC サーバーはコンテナの中のループバックにだけ待ち受け、外へは閲覧の経路だけを出します
- headed かどうかは起動時に決まり、途中で切り替えられません
- `--vnc` を `ui` 以外に付けると、終了コード 2 で止まります
