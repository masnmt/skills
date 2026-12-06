---
name: setup-local-https
description: ローカルの開発環境を HTTPS で開けるようにする。ホストの mkcert で証明書を発行し、Docker の Caddy が TLS を終える構成を、要件を満たす一番小さな形（Caddy だけ／Caddy ＋ PHP-FPM／nginx か Apache を挟んだ PHP-FPM）でリポジトリに生成する。Linux・macOS・WSL2 で使え、WSL2 では Windows のブラウザに認証局を信頼させる手順まで案内する。HTTPS の開発環境・レンタルサーバに近い PHP の環境・CDN を真似た静的な配信を作るときに使う。
allowed-tools: ["Bash", "Read", "Write", "Edit"]
# 生成に Write、生成したファイルの調整に Edit、mkcert・docker・curl・shellcheck・generate.sh・feedback-check.sh に Bash、
# assets/ と references/ の読み込みに Read。
#
# **model と effort を書かないこと。** 公開するスキルで、入れた人全員のモデルと effort を固定することになる。
disable-model-invocation: true
# 版はここだけに書き、上げるときは同じ PR で CHANGELOG.md に節を足す (CONTRIBUTING.md の「版」)。
metadata:
  version: "1.0.1"
---

# ローカルの HTTPS 環境の生成

ブラウザで `https://<名前>.localhost/` のように開ける開発環境を、Docker で作る。

```
ブラウザ ──HTTPS──> Caddy（TLS を終える。証明書はホストの mkcert が発行）──HTTP──> 後ろ（要るときだけ）
```

引数が指定されていたら、その回の指示として扱う（配信するもの・ホスト名・置き場所など）。指定が無い項目は各 Step の既定に従う。

`assets/` と `references/` は `${CLAUDE_SKILL_DIR}/` の下を指す。作業ディレクトリからの相対パスではない。
`references/` の文書のコマンドにある `<スキルのディレクトリ>` は `${CLAUDE_SKILL_DIR}` に置き換えて実行する。

## 何を作るか

**要件を先に聞き、それを満たす一番小さな構成を選ぶ。** コンテナが少ないほど、本番との違いとして説明することも、壊れる場所も減る。

| 要件 | 構成（backend） |
| --- | --- |
| 静的なファイルだけ（CDN を真似た配信を含む） | Caddy だけ（`static`） |
| 別のアプリのサーバ（Node.js の開発サーバなど） | Caddy だけ（`proxy`） |
| PHP、`.htaccess` は要らず、Web サーバの振る舞いも真似なくてよい | Caddy ＋ PHP-FPM（`php-caddy`） |
| PHP、`.htaccess` は要らないが、nginx のサーバや、TLS を前段のプロキシで終える形を真似たい | Caddy ＋ nginx ＋ PHP-FPM（`php-nginx`） |
| PHP、`.htaccess` が要る | Caddy ＋ Apache ＋ PHP-FPM（`php-apache`） |

| 成果物 | 中身 |
| --- | --- |
| 環境のフォルダ（既定 `docker/<名前>/`） | `compose.yml`・Caddy の設定・後ろの設定（あれば）・`issue-certs.sh`・`README.md` |
| `certs/`（環境のフォルダの中） | mkcert が発行した証明書と鍵。**git の管理外**（中の `.gitignore` で隠す） |

**生成したファイルは、そのリポジトリのもの。** 資産として入れ替える仕組みは持たない。生成した後は、リポジトリの事情に合わせて直してよい。

生成は `assets/generate.sh` が行う（資産を写し、プレースホルダを埋める）。
別の構成を足すときは、`references/backend-<名前>.md` と `assets/backends/<名前>/` を足し、上の表に行を足す。
証明書の部分（`assets/front/`）と PHP のコンテナ（`assets/php/`）は、backend をまたいで使う。

## 進め方

**このファイルには順番しか書いていない。手順は `references/` にある。その Step に入る前に必ず読むこと。**

| Step | やること | 読むもの |
| --- | --- | --- |
| 1 | 要件を聞いて構成を決め、名前と置き場所を決める | `references/step1-target.md` |
| 2 | マシンの準備（mkcert の認証局を、ブラウザが信頼するまで） | `references/step2-machine.md` |
| 3 | 生成する | `references/step3-generate.md` と、選んだ backend の `references/backend-<名前>.md`（PHP なら `references/backend-php.md` も） |
| 4 | 起こして確かめる | `references/step4-verify.md` |

Step 2 はマシンごとに 1 回でよい。済んでいれば確かめるだけで進む。

## 書かないもの・しないこと

- **マシンの信頼ストアを変える操作（mkcert を入れる・`mkcert -install`・Windows への取り込み）を、代わりに流さない。** 手順を示して利用者に流してもらう（`references/step2-machine.md`）
- **mkcert の認証局の秘密鍵（`rootCA-key.pem`）を、コンテナにもリポジトリにも入れない。** 証明書はホストで発行し、コンテナには証明書と鍵（`certs/`）だけを渡す。
  認証局の秘密鍵があれば、どのサイトの証明書でも作れてしまう
- **証明書と鍵をコミットしない。** `certs/` は中の `.gitignore` で隠す
- **ポートを 0.0.0.0 に出さない。** `127.0.0.1:<port>` に出す。開発環境は認証が無いことが多く、LAN から届くと操作される
- 生成先の固有の値（パス・ホスト名・版）を `assets/` に書かない。テンプレートの置き換えで入れる

## 報告

Step 4 の「報告」のとおりに書く。その後ろに、あれば下の「スキル自身への指摘」を出す。

## スキル自身への指摘

**この実行で詰まったところがあれば、報告の最後に出す (途中で止まったときも)。** 摩擦は使った実行にしか見えず、その場で言わないと次の実行で同じところで詰まる。
スキルのファイル (`assets/` を含む) は自分で直さない (直すかどうかは管理者が決める)。

- この実行で実際に起きたことだけ書く。「こうだったら不便そう」は書かない
- 無ければ何も出さない。書くことを探さない
- 1 件は 3 段落。`直す先:` / `起きたこと:` / `直し方:` で始める。
  段落の間は空行で区切る。起きたことと直し方は、文がいくつになってもよい
- **直す先はスキルの中のパスで書く** (`references/step3-generate.md`・`assets/backends/php-apache/apache/site.conf.template`)。
  生成した環境のフォルダで見つけたものも、写す元の `assets/` の側で書く。生成した後にリポジトリに合わせて直したところは、そのリポジトリの事情なので出さない
- **作業中のリポジトリと利用者を特定できるものを書かない。** 指摘はフォームでスキルの管理者へ送られ、作業中のリポジトリの外へ出る。
  当たるのは、リポジトリ・案件・顧客や取引先・人の名前、作業中のリポジトリのファイル名・ブランチ名、社内の URL・ホスト名・パス、メールアドレス・アカウント ID。
  **環境の名前・ホスト名 (`<名前>.localhost`)・compose のプロジェクト名も当たる** (リポジトリ名から作られていることが多い)。
  エラー文やコマンドを写すときは、その語だけを `<ホスト名>` `<環境の名前>` のように伏せ、残りは原文のまま写す。
  秘密 (パスワード・トークン・秘密鍵) はどこにも写さない。証明書の鍵 (`certs/local-key.pem`) と認証局の鍵の中身も写さない
- 2 件目からは `---` の行を挟んで、同じ枠に続ける

出す前に、枠の中身を `feedback-check.sh` に渡す (作業中のリポジトリで流す)。特定できそうなものを拾い、行番号を付けて出す。

```bash
bash "${CLAUDE_SKILL_DIR}/references/feedback-check.sh" [<語>...] <<'FEEDBACK'
（枠の中身）
FEEDBACK
```

`<語>` には、環境の名前と、環境から取れない固有名 (この作業で目にした案件名など) を渡す。
拾った行は伏せて流し直す。残してよいのは、外の人が読んでも特定できないと判断したもの (`https://localhost/` など) だけ。終了 0 なら何も拾っていない。

見出し・枠・最後の 1 行は下記のとおりに出す。
枠に入れるのは、段落が繋がったり崩れたりせず、そのままフォームに貼れるようにするため。

````markdown
## スキル:setup-local-https自身への指摘

```text
直す先: references/step3-generate.md

起きたこと: （この実行で何が起きたか）

直し方: （どう直すか）
```

以上を https://forms.gle/2Eny2q2nKpQ6o8TZ6 で報告してください。
````
