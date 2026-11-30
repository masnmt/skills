# 変更記録

setup-e2e-cli の版ごとの変更です。新しい版を上に足します。
版は `SKILL.md` の `metadata.version` で、版ごとにタグ `setup-e2e-cli-v<版>` と GitHub の Release が作られます。
生成先に置く資産の版 (`assets/VERSION`) は別に持ち、各版の節に書き添えます。

1.1.0 以前は公開前の版で、タグはありません。当時の履歴から 1 行にまとめたもので、細部は正確ではありません。

## 1.2.1 (2026-11-30)

macOS 標準の bash 3.2 と BSD のコマンドで動くようにした。資産の版は 1.5.4 (PATCH) です。生成済みのリポジトリへは、資産の更新で届きます。

- 生成した `e2e-cli.sh` の `run`・`check`・`ui`・`report` が、bash 3.2 で `unbound variable` で落ちていたのを直した (資産の `common.sh`)
- 資産の `common.sh` が、macOS に無い `sha256sum` と、GNU にしか無い `xargs -r` を使っていたのを直した
- 資産を更新する `references/update-assets.sh` が、bash 3.2 で `mapfile: command not found` で落ちていたのを直した。macOS の古い版に無い `realpath` も使わないようにした

## 1.2.0 (2026-11-30)

masnmt/skills で公開した最初の版です。資産の版は 1.5.3 です。

- 対象のリポジトリの既存の構成 (compose・ネットワーク名・volume 名など) を実測してから、Playwright の E2E を Docker で動かす資産と、それを回す `e2e-cli.sh` を置く
- E2E は `run` / `ui` / `report` で回す。Vite の SPA なら、本番のバンドルで回す `--build` と、コミットの後に裏で回す `check` も使える
- `report` と `ui` の画面は、リポジトリに 1 つ立つ共有 viewer がホストの 127.0.0.1 にだけ出す
- 資産を置いたリポジトリで呼ぶと、資産を新しい版に置き換える。資産に手を入れていれば止まり、捨ててよいかを聞く
- 実行で詰まったところがあれば、報告の最後に「スキル:setup-e2e-cli自身への指摘」を出す。生成した仕組みも同じ指摘を出す

## 1.1.0 (2026-11-28)

名前を gen-e2e-cli から setup-e2e-cli に変えて `npx skills add` で入れられるようにし、資産の手入れを、配った版ごとのハッシュの表で見つけるようにした。資産の版は 1.5.2 (docker のラベルを `e2e-cli.*` に変えた)。

## 1.0.0 (2026-09-28)

gen-e2e-cli の名前で版を付けた最初の版。資産の版は 1.5.1。
