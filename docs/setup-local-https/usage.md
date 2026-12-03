# 使い方

ローカルの開発環境を HTTPS で開けるようにするスキルです。
ホストの mkcert で証明書を発行し、Docker の Caddy が TLS を終える構成を、要件を満たす一番小さな形でリポジトリに生成します。

```
ブラウザ ──HTTPS──> Caddy (TLS を終える。証明書はホストの mkcert が発行) ──HTTP──> 後ろ (要るときだけ)
```

報告と生成するファイル (README・設定のコメント) は日本語です。

## 導入方法

4 つのスキルをまとめて入れる手順は [導入方法](/guide/install) にあります。このスキルだけを入れるなら、次のとおりです。

```sh
npx skills add masnmt/skills --skill setup-local-https -g
```

`-g` を付けて、利用者のホームに入れます。ほかのリポジトリに環境を生成するスキルなので、プロジェクトに入れると、スキル自体が生成先のリポジトリの追跡ファイルになります。

Docker (Compose v2) と mkcert が要ります ([動作環境](/guide/requirements))。

## 呼び方

HTTPS で開きたいリポジトリで `/setup-local-https` を呼びます。**呼んだときだけ動きます。**
引数を付けると、その回の指示になります (配信するもの・ホスト名・置き場所など)。

## 聞かれること

最初に要件を聞かれ、答えから構成が決まります ([構成の選び方](./backends))。

1. 何を配信するか — 静的なファイル・PHP・別のアプリのサーバ (Node.js の開発サーバなど)
2. PHP なら、`.htaccess` が要るか
3. PHP で `.htaccess` が要らないなら、Web サーバ (nginx) の振る舞いまで真似たいか

続けて、名前・置き場所・ホスト名・ポートを決めます。どれも既定があり、確認の文面にまとめて出ます。

| 項目 | 既定 |
|---|---|
| 置き場所 | `docker/<環境の名前>/` |
| ホスト名 | `<リポジトリ名>.localhost` と `localhost` |
| HTTPS のポート | 443。ほかの環境が使っていれば、空いている番号 (8443 など) を提案する |
| PHP の版 | 相手のサーバか、アプリの要件に合わせる |
| PHP を動かす利用者 | ファイルの持ち主 (共用のレンタルサーバの多くと同じ) |
| 送れる大きさの上限 | 16MB。PHP と、PHP に渡す側 (Caddy・nginx) でそろえる |

**`*.localhost` は、`/etc/hosts` に書かなくても開けます。** ブラウザも curl も、`*.localhost` を DNS を引かずにこのマシンへ向けます。
主に `localhost` ちょうどではない名前で開くのは、アプリが `localhost` を特別に扱うことがあるためです (「HTTPS で開いていない」の注意を `localhost` では出さない、など)。

## マシンの準備

**mkcert の認証局を、ブラウザが信頼している必要があります。** マシンごとに 1 回で済みます。
スキルは、済んでいるかを読むだけで確かめ、足りなければ手順を示して止まります。**マシンの信頼ストアを変える操作は、スキルが代わりに流しません。**

| 環境 | すること |
|---|---|
| Linux | mkcert を入れ (Debian・Ubuntu なら `sudo apt install mkcert libnss3-tools`)、`mkcert -install` を流す |
| macOS | `brew install mkcert` (Firefox を使うなら `brew install nss` も) の後、`mkcert -install` を流す。認証局はシステムのキーチェーンに入り、管理者のパスワードを求められる |
| WSL2 | WSL の中で上の Linux と同じことをした後、認証局を Windows の証明書ストアにも取り込む。ブラウザは Windows 側で動いているため |

WSL2 での取り込みは、Windows の PowerShell で流します。パスは WSL の中で `wslpath -m "$(mkcert -CAROOT)/rootCA.pem"` を流して出します。

```powershell
Import-Certificate -CertStoreLocation Cert:\CurrentUser\Root -FilePath <wslpath で出たパス>
```

## 置かれるもの

| もの | 中身 |
|---|---|
| 環境のフォルダ (既定 `docker/<環境の名前>/`) | `compose.yml`・Caddy の設定・後ろの設定 (あれば)・`issue-certs.sh`・`README.md` |
| `certs/` (環境のフォルダの中) | mkcert が発行した証明書と鍵。**git の管理外** (中の `.gitignore` で隠す) |

**生成したファイルは、そのリポジトリのものです。** リポジトリの事情に合わせて直してかまいません。
スキルを上げても、生成済みの環境は変わりません。同じリポジトリで呼び直すと、既にある環境を見て、直すか・別の名前で作るかを聞きます。

生成した `README.md` に、使い方 (証明書の発行・起こし方・止め方) と、その構成で本番に合わせてあるもの・合わせていないものが書かれます。
アプリに固有の注意 (アプリが `localhost` を特別に扱う、など) も書き足されます。

## 起こして確かめる

生成の後、スキルが環境を起こし、mkcert の認証局で証明書を検証して開けることを確かめます (`curl -k` で検証を飛ばしません)。
PHP の構成では、アプリが HTTPS と判定しているかを、アプリの振る舞い (Cookie の `Secure` など) で 1 つ確かめます。

**ブラウザで警告が出ないことは、利用者が確かめます。** curl が通っても、ブラウザの信頼ストアに認証局が無ければ警告が出ます。

## 詳しく

- [構成の選び方](./backends)
- [動作環境](/guide/requirements)
