# 終了コードの罠（コンテナ内 PID 1）

**どちらも実機で踏んだ。テスト失敗が 0 として返る＝ CI と AI agent が「緑」と誤認する**ので、
`entrypoint.sh` を触るときは必ずこの 2 点を確認すること。

## 1. 出力フィルタを素直なパイプで書かない

```sh
"$@" | grep -v '^Listening on ...'     # ← これは駄目
```

`wait` できるのはパイプライン末尾（`grep`）の終了コードになり、**playwright がテスト失敗で 1 を
返しても grep が 0 を返して成功扱いになる**。POSIX sh に `PIPESTATUS` は無い。

FIFO を挟んで「フィルタは別プロセス／`wait` するのは本体」に分離する:

```sh
FIFO="$(mktemp -u /tmp/e2e-filter.XXXXXX)"; mkfifo "$FIFO"
grep --line-buffered -v '^Listening on ...' <"$FIFO" &
FILTER_PID=$!
"$@" >"$FIFO" 2>&1 &
CHILD_PID=$!
# …子と grep を wait した後で
rm -f "$FIFO"
```

`--line-buffered` は進捗表示を遅らせないため。
**FIFO は 2 つを起動した直後に消さない。** 裏の 2 つが開くのは fork の後なので、開く前に
消えることがある（まれだが実測）。片方が開けないと、もう片方の open が相手を待ち続けて止まる。

## 2. `wait` を `while kill -0` で囲まない

```sh
while kill -0 "$CHILD_PID"; do wait "$CHILD_PID"; EXIT_CODE=$?; done   # ← これも駄目
```

**子が先に終了していると条件が偽になりループ本体が一度も走らず、`EXIT_CODE` 未設定＝0 扱い**に
なる（実測: 子が exit 1/7 でもラッパーが 0 を返した）。

`wait` は無条件に 1 回実行し、シグナルで中断された場合（>128）だけ待ち直す:

```sh
wait "$CHILD_PID" && EXIT_CODE=0 || EXIT_CODE=$?
while [ "$EXIT_CODE" -gt 128 ] && kill -0 "$CHILD_PID" 2>/dev/null; do
  wait "$CHILD_PID" && EXIT_CODE=0 || EXIT_CODE=$?
done
```

## 3. signal 中継のため `exec` しない

playwright/npx は SIGINT を親に返さないため、素の entrypoint だと `Ctrl+C` で
compose CLI だけが抜けて**コンテナが Up のまま残る**。PID 1 が `trap` して子へ中継する必要があり、
**`exec` すると trap する主体が消える**ので、background 起動 + `wait` にする。

## 検証の仕方

必ず**わざと失敗する spec** を置いて確認する（成功時だけ見ても罠は表面化しない）:

```bash
<cli> run _scratch >/dev/null 2>&1; echo "EXIT=$?"   # 0 以外になること
<cli> run <通る spec> >/dev/null 2>&1; echo "EXIT=$?" # 0 になること
```
