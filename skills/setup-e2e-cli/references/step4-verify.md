# Step 4: 実機で検証する

成功だけ見て終わりにしない。**終了コードは AI agent が判定に使うので、失敗する
spec でも必ず確かめる。**

**dev と build は別物として両方通す**（下の「build モードは dev と別に必ず確かめる」）。
dev server を持たないアプリなら build から先に通す。

**`shellcheck` は資産のディレクトリの親から叩くこと。** `e2e-cli.sh` の
`# shellcheck source=lib/common.sh` は**そのファイルからの相対パス**ではなく
**cwd からの相対パス**で解決されるので、リポジトリのルートから
`shellcheck -x e2e/e2e-cli.sh` と叩くと SC1091 で落ちる（実測）。
`-P <cli のあるディレクトリ>` を足しても通る（実測）。

```bash
cd <cli のあるディレクトリ> && shellcheck -x ./<cli 名> && shellcheck lib/common.sh &&
  shellcheck -s sh lib/entrypoint.sh

<cli> init && <cli> status          # 前提がすべて緑になること
<cli> run                            # 通ること・EXIT=0
<cli> run <わざと失敗する spec>       # EXIT が 0 以外になること ← 最重要
<cli> run -- -g '<日本語のパターン>'  # 引数パススルー（値を伴うオプション）
<cli> run --build                    # 3 段起動して通ること ← dev が通っても省かない
<cli> ui --vnc                       # 下の「ui --vnc（1.5.0 / 1.5.1）」
<cli> ui                             # バナーが出る・URL で開ける
                                     # `Listening on http://0.0.0.0:` が出ないこと
                                     # Ctrl+C 後に残骸コンテナが 0 であること
<cli> clean                          # 恒常サービス（app 等）と viewer が残ること
<cli> clean --viewer                 # viewer が消えること

<cli> check HEAD                     # 結果: pass・EXIT=0
<cli> result HEAD                    # pass と出て EXIT=0

# わざと失敗するコミットを、履歴を動かさずに作る（stash create は stash list にも載らない）
git add <わざと失敗する spec> && fail=$(git stash create) && git reset -q <わざと失敗する spec>
<cli> check "$fail"                  # 結果: fail・EXIT=1 ← 最重要
<cli> result "$fail"                 # fail と出て EXIT が 0 以外
```

## 設定を直したらコンテナを作り直す

**アプリの設定ファイル（`vite.config.ts` / `vite.develop.config.ts` / `playwright.config.ts`
など）を直した後、そのまま `run` しても古い設定のまま走る。** dev server も preview も
**起動時に一度だけ設定を読む**ので、走っているコンテナには反映されない。

```bash
<cli> clean --all && <cli> run          # 設定を直した後は必ずこれ
```

**これを飛ばすと「直したのに落ちる」という誤った結論を出す。** 実例: preview のプラグインを
直した後に `run --build` して 9 件失敗と報告したが、preview コンテナが編集の 9 時間前から
動いていただけだった（`docker ps` の起動時刻と編集時刻を並べれば分かる）。

**結果が想定と違ったら、まずコンテナの起動時刻を疑うこと。**

```bash
docker ps -a --format '{{.Names}}\t{{.CreatedAt}}' --filter 'label=<ラベル>.id=<E2E_ID>'
```

## build モードは dev と別に必ず確かめる

**`E2E_BUILD_MODE=0` でない限り、dev が通っても build は通らないものとして扱う。**
両者は配信の仕組みが違うので、片方にしか効かない設定が普通にある。

- **dev 専用のプラグインが preview に効かない。** Vite なら `configureServer` は dev
  server 専用で、preview には `configurePreviewServer` が別に要る（`apply: 'serve'` は
  両方に掛かるので、`apply` だけ見て「効いている」と読まないこと）。dev で握り潰していた
  リクエストが preview では 404 になり、**それをアプリが実行時例外にすると `pageerror` を
  拾う spec がまとめて落ちる**（実例: 計測タグの 404 が 8 件の失敗になった）
- **build は mock を tree-shaking で落とす構成がある。** mode の指定が dev と build で
  揃っているか確かめる（`E2E_BUILD_CMD` / `E2E_PREVIEW_CMD` の両方に要る）
- **preview は HTTPS 経由になる。** SW は secure context でないと登録できない

**dev server を持たないアプリ（Laravel + Livewire など）では build モードが主役になる。**
その場合は `run --build` を先に通し、dev モードの検証（`run` 単体）を後に回す。

preview に足した設定は、**通常の preview に漏れていないか**も確かめる（mode で
ガードしているつもりが全 mode に掛かっていることがある）。

```bash
<アプリのディレクトリ>で通常の preview を起動し、E2E 用の挙動が出ないこと
```

## `ui` の Ctrl+C を非対話で確かめる

**素朴に `kill -INT <cli の pid>` を送っても再現しない。** bash は前景の子
（`docker compose run`）が終わるまで待ち続け、その子は SIGINT を受け取っていないので
**CLI もコンテナも残る**（実測。資産のバグに見えるので注意）。端末の Ctrl+C は
**前景プロセスグループ全体**へ送るので、`setsid` で独立したグループにしてから
グループ宛てに送ること。

```bash
setsid <cli> ui >/tmp/ui.log 2>&1 &
PID=$!
until curl -sS -o /dev/null --max-time 2 "http://<E2E_ID>.ui.e2e.localhost:<viewer のポート>/" 2>/dev/null
do sleep 2; done
kill -INT -- "-$(ps -o pgid= -p "$PID" | tr -d ' ')"
wait "$PID"; echo "EXIT=$?"          # 130 になること
docker ps -a --filter 'label=<ラベル>.id=<E2E_ID>' --format '{{.Names}}'   # 空であること
```

`report` も同じ形で確かめられる（URL は `http://<E2E_ID>.e2e.localhost:<port>/`、
応答は 200、EXIT は同じく 130）。

## 共有 viewer（1.4.0）

**ポートは覚えなくてよいが、覚えなくてよいことを確かめる必要がある。**

**`ui` と `report` は前景で動き続ける。** 起こし方と落とし方は上の「`ui` の Ctrl+C を
非対話で確かめる」に従うこと。`timeout` や素朴な `kill` で CLI だけを殺すと**コンテナが
残り**、以降の `clean` が「実行中」と見て止まる（実測）。

```bash
<cli> status                         # viewer の行に (未起動) が出ること
<cli> run                            # 終了時に Report:/UI mode: の 2 行が出ること
<cli> status                         # viewer が (あり) になり、URL が出ること
docker port <viewer の名前> 80/tcp     # 127.0.0.1:<port> の 1 行だけであること (0.0.0.0 や [::] が出たら LAN から届く)

# ホスト名で行き先が分かれること（2 本目の CLI があるなら両方同時に開く）
<cli> report &                       # <E2E_ID>.e2e.localhost が 200
<別の cli> report &                  # <別の ID>.e2e.localhost が 200・ポートは同じ

# ポートが埋まっていたら次の番号へ上がること (ホストのポートはコンテナで塞ぐ)
docker run -d --rm -p 9323:80 --name e2e-port-hog caddy:2-alpine
<cli> report                         # バナーのポートが 9324 になること
docker rm -f e2e-port-hog

# UI mode が proxy 越しに通ること。302 で trace/uiMode.html?ws=<guid> へ飛ぶ
curl -sSL -o /dev/null -w '%{url_effective} %{http_code}\n' \
     "http://<E2E_ID>.ui.e2e.localhost:<viewer のポート>/"

# その <guid> が WebSocket の行き先。101 Switching Protocols が返ること
# (--max-time を付けること。握手の後は繋ぎっぱなしになる)
curl -sS -i --http1.1 --max-time 5 \
     -H 'Connection: Upgrade' -H 'Upgrade: websocket' -H 'Sec-WebSocket-Version: 13' \
     -H "Sec-WebSocket-Key: $(head -c 16 /dev/urandom | base64)" \
     "http://<E2E_ID>.ui.e2e.localhost:<viewer のポート>/<guid>"
```

- **`ui` は reverse proxy 越しに通る**（実測）。入口は 302 で
  `trace/uiMode.html?ws=<guid>` へ飛び、WebSocket は `/<guid>` に張る。Caddy は upgrade を
  素通しし、`101 Switching Protocols` を返す。通らなくなったら `Caddyfile.viewer` の
  `*.ui.e2e.localhost` の route を疑う
- **Windows 側のブラウザからは、WSL の localhost forwarding 経由で届く。** WSL の NAT モードで、
  WSL の中の Docker Engine が 127.0.0.1 に公開したポートに、Windows から `localhost` と
  `*.e2e.localhost` で届いた（使い捨てのコンテナで実測）。UI mode と noVNC を Windows の
  ブラウザで通したことはまだ無い
- `run` の終了時に出る URL は、**その時点ではまだ 502**（`report` を起動して初めて
  upstream が居る）。コマンドと組にして出しているのはそのため
- **`report` を起動した後も、しばらく 502 のまま。** upstream のコンテナが立ち上がるまでの
  間があるので、`curl` で 200 になるまで待つこと（実測で 30 秒では足りないことがあった）。
  1 回叩いて 502 だったことを「上がらなかった」と読まない
- **ポートを塞ぐのに `nc -l` やスクリプトからの bind を使わないこと。** 実行環境によっては
  ホストと別のネットワーク名前空間で bind され、**塞げていないのに塞げたつもりになる**
  （実測で、bind は成功して `ss` には現れず、viewer は 9323 をそのまま取った）。そのまま
  読むと「ポートが上がらない」という逆の結論になる。CLI が使うのと同じ Docker で塞げば、
  実行環境によらずホストのポートが埋まる

## `ui --vnc`（1.5.0 / 1.5.1）

起こし方と落とし方は `ui` と同じ（上の「`ui` の Ctrl+C を非対話で確かめる」）。

```bash
setsid <cli> ui --vnc >/tmp/ui.log 2>&1 &     # バナーに UI mode: と noVNC: の 2 行
# 起動待ちは /vnc.html の 200 で見る(下の注意を参照)
until curl -sS -o /dev/null --max-time 2 -w '%{http_code}' \
        "http://<E2E_ID>.vnc.e2e.localhost:<viewer のポート>/vnc.html" 2>/dev/null | grep -q '^200$'
do sleep 2; done
curl -sS -o /dev/null -w '%{http_code} %{redirect_url}\n' \
     "http://<E2E_ID>.vnc.e2e.localhost:<viewer のポート>/"   # 302 → /vnc.html?...view_only=true
# /websockify へ WebSocket の握手をして 101 が返ること(書き方は上の UI mode と同じ)
<cli> run --vnc; echo "EXIT=$?"               # 2 で止まること
```

- **`/` の 302 を起動待ちの合図にしないこと。** 302 は `Caddyfile.viewer` の `redir` が
  返すもので、**`ui` のコンテナが居なくても返る。** それを合図にすると、直後の
  WebSocket の握手が 502 になり、壊れていると読み違える（実機利用で起きた）。
  上流まで届いたかは `/vnc.html` の 200 で見る
- **UI mode の中のパネルも見る**（1.5.1）。 右下に出て、実行中のブラウザが映ること。タイトルバーで
  動かせて、開き直しても同じ位置に出ること（2 回目からはページが service worker の管理下に
  入るので、1 回目だけ見て通ったことにしない）。起動時に「UI mode の中に noVNC のパネルは
  出ません」と出たら、host 側の `node_modules` に playwright が入っている
- **最後は画面で確かめる。** UI mode で実行し、その最中に noVNC に headed のブラウザが
  映ること（実測では `app.test` を開いた Chromium が映った）。101 までは x11vnc が
  居れば返るので、headed が効いている証拠にならない
- **`ui` を起こし直したら、前のタブは閉じてルートの URL から開き直す。** 再読み込みだと
  古い `?ws=<ID>` のまま止めたサーバーへ繋ぎに行き、spec の一覧が空になる。これを
  資産の不具合と読まないこと（実機利用で、資産を入れ替えた後に起きた）
- `--vnc` なしの `ui` で `/vnc.html` が 502 になるのは正しい（`/` は上と同じ理由で 302）
- 資産を入れ替えた直後に「viewer が古い Caddyfile.viewer で動いています」と出たら、
  `clean --viewer` してから確かめる。古い viewer は vnc の経路を知らない

`check` について加えて:

- `check` の最中に `run` を始めると、`check` が `結果: cancelled`・EXIT=4 で終わり、
  `run` が数秒で始まること
- `check` が走っている間に別のコミットの `check` を 2 つ続けて起動すると、先に起動した方が
  `結果: skipped`・EXIT=3 になること
- `check` の最中に作業ツリーを編集しても結果が変わらないこと
- 終わった後に `.worktrees/e2e-<E2E_ID>/`（`git worktree list`）と `check` のコンテナが残らないこと
- `.git/e2e-cli/<E2E_ID>/results/<sha>/` に `status`・`log`・生成物があること

全体について加えて:

- 生成物が host 所有で出ること（root 所有だと以後書けない）
- 新規に置いた spec が再ビルドなしで見えること
- リポジトリ外のディレクトリから呼んでも動くこと（パス非依存）
- 既存 compose がまだパースでき、従来どおり起動すること（サービスを抜いた場合）

`entrypoint.sh` を触るなら `references/exit-code-traps.md` を読む。
終了コードが合わない（失敗した spec で EXIT=0 になる）ときも同じ。

## 既存 E2E からの移行なら

移行前後で同じ結果になることを確認する。失敗している spec があるなら、それが
**移行前から失敗していたかを旧経路で確かめてから報告する。** 確かめずに報告すると、
移行のせいだと誤認させて無関係な調査に時間を使わせる。

## スキル自身への指摘を出す

**この実行で詰まったところがあれば、最後に節を 1 つ足して出す。** 直すのはスキルの管理者
なので、そのまま手を付けられる形にする。**スキルのファイルは自分で直さない。**

- **この実行で実際に起きたことだけ書く。** 「こうだったら不便そう」は書かない
- 無ければ**節ごと出さない。** 書くことを探さない
- 1 件は 3 段落。`直す先:` / `起きたこと:` / `直し方:` で始める。
  段落の間は空行で区切る。起きたことと直し方は、文がいくつになってもよい
- **直す先はスキルの中のパスで書く** (`references/step3-generate.md`)。
  生成先の `e2e/lib/` で見つけたものも、写す元の `assets/` の側で書く (`assets/common.sh`)
- **作業中のリポジトリと利用者を特定できるものを書かない。** 指摘はフォームでスキルの管理者へ送られ、作業中のリポジトリの外へ出る。
  当たるのは、リポジトリ・案件・顧客や取引先・人の名前、作業中のリポジトリのファイル名・ブランチ名・spec の名前、社内の URL・ホスト名・パス、メールアドレス・アカウント ID。
  **`E2E_ID`・ネットワーク名・volume 名・dev サーバーの URL も当たる** (案件名から作られていることが多い)。
  エラー文やコマンドを写すときは、その語だけを `<E2E_ID>` `<dev サーバーの URL>` のように伏せ、残りは原文のまま写す。
  秘密 (パスワード・トークン・秘密鍵) はどこにも写さない
- 2 件目からは `---` の行を挟んで、同じ枠に続ける

出す前に、枠の中身を `feedback-check.sh` に渡す (生成先のリポジトリで流す)。特定できそうなものを拾い、行番号を付けて出す。

```bash
bash "<スキルのディレクトリ>/assets/feedback-check.sh" <E2E_ID> [<語>...] <<'FEEDBACK'
（枠の中身）
FEEDBACK
```

`<語>` には、`E2E_ID` の値と、環境から取れない固有名 (ネットワーク名・dev サーバーのホスト・この作業で目にした案件名など) を渡す。
拾った行は伏せて流し直す。残してよいのは、外の人が読んでも特定できないと判断したもの (`http://localhost` など) だけ。終了 0 なら何も拾っていない。

見出し・枠・最後の 1 行は下記のとおりに出す。
枠に入れるのは、段落が繋がったり崩れたりせず、そのままフォームに貼れるようにするため。

````markdown
## スキル:setup-e2e-cli自身への指摘

```text
直す先: references/step3-generate.md

起きたこと: 使い方に載せるコマンドを手で選び、init と help が落ちた

直し方: 一覧は help の出力から取らせる
```

以上を https://forms.gle/2Eny2q2nKpQ6o8TZ6 で報告してください。
````
