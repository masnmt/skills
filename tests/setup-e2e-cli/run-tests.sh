#!/usr/bin/env bash
# setup-e2e-cli の資産 (assets/common.sh) と references/update-assets.sh の挙動の
# ゴールデンテスト。
#
# 使い方:
#   tests/setup-e2e-cli/run-tests.sh              検証する
#   tests/setup-e2e-cli/run-tests.sh --update     期待値を今の出力で置き換える
#
# 資産は生成先のリポジトリへコピーされて動く実体で、守るべき約束は **終了コード**
# (agent が分岐に使う) と **docker への頼み方** (ラベルの絞り込み・引数の素通し)。
# だから docker をスタブ (stubs/docker) して、その両方を期待値に焼く。
#
# **docker だけをスタブし、git と flock は本物を使う。** check はスナップショットの
# 分離 (git worktree) と排他 (flock) の実挙動に乗っているので、そこをスタブすると
# 手順の要を見ないことになる。ネットワークにも docker daemon にも出ない。
#
# cancelled / skipped の並行の経路は、sleep の秒数ではなくマーカーファイルと
# 出力の監視で同期する。時間で待つと遅いマシンで揺れる。
#
# **ここで見ないもの**: compose.yml の解釈 (実 daemon が要る)、コンテナ内の
# entrypoint.sh の終了コード伝搬 (references/exit-code-traps.md の検証手順で実機確認)。
set -u

cd "$(dirname "$0")" || exit 1
BASE=$(pwd)
ASSETS="$(cd ../../skills/setup-e2e-cli/assets && pwd)"
update=0
[ "${1:-}" = "--update" ] && update=1

pass=0; fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# docker のスタブだけを前置する (隠したい本物は docker だけなので、最小 PATH を組む
# 必要は無い)。置き場は使い捨てのディレクトリの中 (止まってもリポジトリに残さない)。
STUBS="$tmp/stubs-path"
mkdir -p "$STUBS"
ln -sf "$BASE/stubs/docker" "$STUBS/docker"

# $1: テスト名, $2: 期待値ファイル, $3: 実際の出力ファイル (run-tests.sh と同じ約束)
compare() {
  local name=$1 exp=$2 act=$3
  if [ "$update" -eq 1 ]; then
    mkdir -p "$(dirname "$exp")"
    if [ -f "$exp" ] && diff -q "$exp" "$act" >/dev/null 2>&1; then
      printf '  =  %s\n' "$name"
    else
      cp "$act" "$exp"; printf '  U  %s\n' "$name"
    fi
    return
  fi
  if [ ! -f "$exp" ]; then
    printf '  ?  %s (期待値が無い。--update で作る)\n' "$name"; fail=$((fail+1)); return
  fi
  if diff -u "$exp" "$act" > "$tmp/d" 2>&1; then
    pass=$((pass+1))
  else
    printf '  NG %s\n' "$name"; sed 's/^/       /' "$tmp/d"; fail=$((fail+1))
  fi
}

# 実行のたびに変わる値だけを伏せる。**主題 (終了コード・結果の語・ラベル名) は伏せない。**
mask() {
  sed -i -e "s|$tmp|<tmp>|g" \
         -e "s|$ASSETS|<assets>|g" \
         -e 's/e2e-runner:[0-9a-f]\{12\}/e2e-runner:<hash>/g' \
         -e 's/viewer-conf=[0-9a-f]\{12\}/viewer-conf=<hash>/g' \
         -e 's/契約 [0-9][0-9.]*/契約 <ver>/' \
         -e 's/スクリプト想定=[0-9.]*/スクリプト想定=<ver>/' \
         -e 's/[0-9a-f]\{40\}/<sha40>/g' \
         -e 's/\b[0-9a-f]\{7\}\b/<sha7>/g' "$1"
}

wait_for() { # $1: 真になるまで待つ条件式。30 秒で諦める (揺れではなく故障として出す)
  local i
  for (( i = 0; i < 300; i++ )); do
    eval "$1" >/dev/null 2>&1 && return 0
    sleep 0.1
  done
  echo "wait_for が時間切れ: $1" >&2
  return 1
}

# 固定内容のリポジトリと、実測値を埋めた体の e2e-cli.sh を作る。
# 資産は本物 (skills/setup-e2e-cli/assets/) を指す。契約まわりのケースだけ E2E_ASSETS_DIR で
# 改変したコピーへ差し替える。
make_repo() { # $1: 名前 → $tmp/<名前>
  local r="$tmp/$1"
  mkdir -p "$r/app/e2e" "$r/.worktrees"
  git -C "$r" init -q -b main 2>/dev/null
  git -C "$r" config user.email t@example.com
  git -C "$r" config user.name テスト
  printf '*\n!.gitignore\n' > "$r/.worktrees/.gitignore"
  printf '{ "name": "app-e2e", "devDependencies": { "@playwright/test": "1.63.0" } }\n' \
    > "$r/app/e2e/package.json"
  cat > "$r/app/e2e/package-lock.json" <<'LOCK'
{
  "name": "app-e2e",
  "lockfileVersion": 3,
  "packages": {
    "node_modules/@playwright/test": {
      "version": "1.63.0"
    }
  }
}
LOCK
  cat > "$r/e2e-cli.sh" <<CLI
#!/usr/bin/env bash
set -euo pipefail
export E2E_ASSETS="$ASSETS"
export E2E_REPO_ROOT="$r"
export E2E_CLI_CONTRACT="\${E2E_CLI_CONTRACT:-1}"
export E2E_ID=alpha
export E2E_PROJECT=t-alpha
export E2E_NAME_PREFIX=t-alpha
export E2E_NETWORK=t_default
export E2E_NODE_MODULES_VOLUME=t_nm
export E2E_SRC="$r/app"
export E2E_DEPS_DIR="$r/app/e2e"
export E2E_WORKDIR=/work/e2e
export E2E_NODE_IMAGE=node:24-alpine
export E2E_IMAGE_NAME=e2e-runner
export E2E_BUILD_CMD='npm run build'
export E2E_PREVIEW_CMD='npm run preview'
export E2E_DEV_BASE_URL='http://app.test:5173/'
export E2E_BUILD_BASE_URL='https://preview.test/'
export E2E_TEST_DIR=./tests
export E2E_OUTPUT_DIR=./test-results
export E2E_REPORT_DIR=./playwright-report
. "\${E2E_ASSETS_DIR:-\$E2E_ASSETS}/common.sh"
CLI
  chmod +x "$r/e2e-cli.sh"
  export GIT_AUTHOR_DATE='2026-01-01T00:00:00+0900' GIT_COMMITTER_DATE='2026-01-01T00:00:00+0900'
  git -C "$r" add -A
  git -C "$r" commit -qm 'fixture'
  unset GIT_AUTHOR_DATE GIT_COMMITTER_DATE
}

CASE_ENV=()
run_cli() { # $1: ケース名, $2: リポジトリ名, 以降: CLI の引数。追加の環境は CASE_ENV で渡す
  local name=$1 repo=$2; shift 2
  : >"$tmp/stub.log"; rm -f "$tmp/stub.log.fd9"
  (cd "$tmp/$repo" && PATH="$STUBS:$PATH" \
     env E2E_STUB_LOG="$tmp/stub.log" "${CASE_ENV[@]}" ./e2e-cli.sh "$@") >"$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >>"$tmp/out"
  # docker への頼み方が主題のケースだけ、呼び出しの記録を出力に足す
  if [ -n "${SHOW_LOG:-}" ]; then
    { echo '--- docker の呼び出し'; cat "$tmp/stub.log"; } >>"$tmp/out"
  fi
  # ロック (fd 9) を持ったまま呼ばれた docker があれば、どのケースでも出力に足す (期待値には無い)
  if [ -s "$tmp/stub.log.fd9" ]; then
    { echo '--- fd 9 を持ったまま呼ばれた docker'; cat "$tmp/stub.log.fd9"; } >>"$tmp/out"
  fi
  mask "$tmp/out"
  compare "$name" "expected/$name.txt" "$tmp/out"
  CASE_ENV=(); SHOW_LOG=''
}

echo "e2e-cli の資産 (common.sh)"
make_repo main

# --- 入口の契約 (終了コードは agent への約束なので全部焼く) -------------------
run_cli help main help
run_cli unknown-command main nosuch

# 資産の VERSION と common.sh の想定が食い違うと警告 (MAJOR が同じなら動く)
cp -R "$ASSETS" "$tmp/assets-warn"
printf '1.99.0\n' > "$tmp/assets-warn/VERSION"
CASE_ENV=(E2E_ASSETS_DIR="$tmp/assets-warn")
run_cli contract-warn main help

# MAJOR が違えば警告ではなく die (古い e2e-cli.sh は黙って壊れるので走らせない)
cp -R "$ASSETS" "$tmp/assets-major"
printf '9.0.0\n' > "$tmp/assets-major/VERSION"
CASE_ENV=(E2E_ASSETS_DIR="$tmp/assets-major")
run_cli contract-major-die main status

# E2E_BUILD_MODE=0 の入口ガード。終了コードは 2 (1 は「テストが落ちた」と衝突する)
CASE_ENV=(E2E_BUILD_MODE=0); run_cli buildmode-run-build main run --build
CASE_ENV=(E2E_BUILD_MODE=0); run_cli buildmode-check main check
CASE_ENV=(E2E_BUILD_MODE=0); run_cli buildmode-result main result
run_cli vnc-not-ui main run --vnc
# --port の値が無い・数字でない。set -u の unbound variable で落とさず、終了 2 で理由を出す
run_cli port-missing main run --port
run_cli port-not-number main run --port=abc

# --- status (agent の自己診断。E2E_BUILD_MODE=0 で volume の行が消えること) ----
CASE_ENV=(E2E_STUB_VIEWER_PORT=9323)
run_cli status main status
CASE_ENV=(E2E_STUB_VIEWER_PORT=9323 E2E_BUILD_MODE=0)
run_cli status-no-build main status
# 前段のプロキシだけが起きていて 502 を返すときは、応答ありとしない (curl は 0 で終わる)
CASE_ENV=(E2E_STUB_VIEWER_PORT=9323 E2E_STUB_HTTP_CODE=502)
run_cli status-app-502 main status

# --- viewer の公開先 (IP を付けない -p は LAN から届く。認証の無い UI mode まで開く) ----
# 起動するときは 127.0.0.1 にだけ出す
SHOW_LOG=1
run_cli viewer-publish main run
# 動いている viewer が 127.0.0.1 の外にも出ていたら (1.5.2 以前の資産で起動したもの) 知らせる
CASE_ENV=(E2E_STUB_VIEWER_PORT=9323 E2E_STUB_VIEWER_ADDR=0.0.0.0)
run_cli viewer-exposed main run
CASE_ENV=(E2E_STUB_VIEWER_PORT=9323)
run_cli viewer-loopback main run

# --- run: playwright の終了コードの素通し (agent の判定が乗る最重要の約束) -----
run_cli run-pass main run
CASE_ENV=(E2E_STUB_TEST_RC=7)
run_cli run-fail main run

# --- clean: ラベルの絞り込み (取り違えると並走している別の本を巻き込む) --------
CASE_ENV=(E2E_STUB_PS='c1 c2'); SHOW_LOG=1
run_cli clean main clean
CASE_ENV=(E2E_STUB_PS='c1'); SHOW_LOG=1
run_cli clean-all-viewer main clean --all --viewer

# 実行中 (ロックが取られている) なら消さない
LOCKDIR="$tmp/main/.git/e2e-cli/alpha"
mkdir -p "$LOCKDIR"; : >"$LOCKDIR/lock"
flock "$LOCKDIR/lock" bash -c "touch '$tmp/held'; until [ -e '$tmp/release' ]; do sleep 0.1; done" &
HOLDER=$!
wait_for "[ -e '$tmp/held' ]"
run_cli clean-while-running main clean
touch "$tmp/release"; wait "$HOLDER"; rm -f "$tmp/held" "$tmp/release"

# --- check: 引数と前提の検査 ---------------------------------------------------
run_cli check-with-flag main check --build
run_cli check-two-args main check HEAD HEAD~
run_cli check-bad-commit main check no-such-commit
CASE_ENV=(E2E_CHECK_COPY='../outside')
run_cli check-copy-escape main check HEAD

make_repo noignore
rm "$tmp/noignore/.worktrees/.gitignore"
run_cli check-not-ignored noignore check HEAD

# --- check: pass / fail と result ---------------------------------------------
make_repo chk-pass
run_cli check-pass chk-pass check HEAD
run_cli result-pass chk-pass result HEAD

make_repo chk-fail
CASE_ENV=(E2E_STUB_TEST_RC=1)
run_cli check-fail chk-fail check HEAD
run_cli result-fail chk-fail result HEAD

make_repo no-result
run_cli result-none no-result result HEAD

# --- check: run に中断される (cancelled) ---------------------------------------
# 同期はマーカーで取る: スタブのテスト実行が <hold>.running を置いて止まり、
# そこへ run をぶつける。run は holder を見て check に TERM を送り、check は
# cancelled (exit 4) で降りる。run 側の「待っています...」の行は、check が
# 1 秒以内に降りるかどうかで出たり出なかったりするので、この行だけ落として比べる。
run_cancel() { # $1: ケース名, $2: リポジトリ名
  local name=$1 repo=$2
  local hold="$tmp/hold-$name"
  rm -f "$hold" "$hold.running"
  (cd "$tmp/$repo" && PATH="$STUBS:$PATH" \
     env E2E_STUB_TEST_HOLD="$hold" ./e2e-cli.sh check HEAD) >"$tmp/outC" 2>&1 &
  local cpid=$!
  wait_for "[ -e '$hold.running' ]"
  (cd "$tmp/$repo" && PATH="$STUBS:$PATH" env ./e2e-cli.sh run) >"$tmp/outR" 2>&1
  printf 'run exit=%d\n' "$?" >>"$tmp/outR"
  wait "$cpid"
  printf 'check exit=%d\n' "$?" >>"$tmp/outC"
  (cd "$tmp/$repo" && PATH="$STUBS:$PATH" env ./e2e-cli.sh result HEAD) >"$tmp/outRes" 2>&1
  printf 'result exit=%d\n' "$?" >>"$tmp/outRes"
  { echo '--- check'; cat "$tmp/outC"; echo '--- run'; cat "$tmp/outR"
    echo '--- result'; cat "$tmp/outRes"; } >"$tmp/out"
  sed -i '/が終わるのを待っています/d' "$tmp/out"
  mask "$tmp/out"
  compare "$name" "expected/$name.txt" "$tmp/out"
}

make_repo cancel
run_cancel cancelled cancel

# pass 済みのコミットは cancelled で上書きされない (record_result の約束)
make_repo cancel-keep
sha=$(git -C "$tmp/cancel-keep" rev-parse HEAD)
mkdir -p "$tmp/cancel-keep/.git/e2e-cli/alpha/results/$sha"
printf 'pass\n' >"$tmp/cancel-keep/.git/e2e-cli/alpha/results/$sha/status"
run_cancel cancelled-keeps-pass cancel-keep

# --- check: より新しい check に譲る (skipped) -----------------------------------
# ロックを外から握って check を待たせ、待っている間に pending を別のコミットで
# 上書きしてから放す。ロックを取った check は pending が自分でないので exit 3。
make_repo skip
SKDIR="$tmp/skip/.git/e2e-cli/alpha"
mkdir -p "$SKDIR"; : >"$SKDIR/lock"
printf '1 run - -\n' >"$SKDIR/holder"   # 待ちの表示用 (kill されない体の相手)
flock "$SKDIR/lock" bash -c "touch '$tmp/sk-held'; until [ -e '$tmp/sk-go' ]; do sleep 0.1; done" &
HOLDER=$!
wait_for "[ -e '$tmp/sk-held' ]"
(cd "$tmp/skip" && PATH="$STUBS:$PATH" env ./e2e-cli.sh check HEAD) >"$tmp/outS" 2>&1 &
SPID=$!
wait_for "grep -q 'が終わるのを待っています' '$tmp/outS'"
printf 'c0ffee00c0ffee00c0ffee00c0ffee00c0ffee00\n' >"$SKDIR/pending"
touch "$tmp/sk-go"; wait "$HOLDER"
wait "$SPID"
printf 'exit=%d\n' "$?" >>"$tmp/outS"
cp "$tmp/outS" "$tmp/out"
mask "$tmp/out"
compare "skipped" "expected/skipped.txt" "$tmp/out"

# --- references/asset-hashes.txt ------------------------------------------------
# 今の資産の行が表に揃っているか。資産を変えて行を足し忘れると、その中身で生成した
# リポジトリの次の更新が「原本と違う」で止まる。足りなければ、足す行をそのまま出す
echo "references/asset-hashes.txt"
TABLE="$BASE/../../skills/setup-e2e-cli/references/asset-hashes.txt"
real_ver="$(cat "$ASSETS/VERSION")"
missing="$(for f in "$ASSETS"/*; do
  b="$(basename "$f")"
  case "$b" in *.template) continue ;; esac
  printf '%s  %s  %s\n' "$real_ver" "$(sha256sum "$f" | cut -d' ' -f1)" "$b"
done | grep -vxF -f "$TABLE" || true)"
if [ -z "$missing" ]; then
  pass=$((pass+1))
else
  printf '  NG asset-hashes (次の行を references/asset-hashes.txt に足すこと)\n'
  printf '%s\n' "$missing" | sed 's/^/       /'
  fail=$((fail+1))
fi

# --- 契約の版の 3 か所 --------------------------------------------------------
# 同じ数字を 3 か所が指している。1 つ直して他を忘れると、完全一致の照合が警告を出し続ける
# (VERSION と common.sh) か、生成した CLI が起動時に die する (VERSION の MAJOR と
# template の E2E_CLI_CONTRACT)。後者は新規生成が全部死ぬ
echo "契約の版 (VERSION / common.sh / e2e-cli.sh.template)"
cv_fail=$fail
cv_ng() { printf '  NG contract-version (%s)\n' "$1"; fail=$((fail+1)); }
req="$(sed -n 's/^CONTRACT_VERSION_REQUIRED=//p' "$ASSETS/common.sh")"
[ "$real_ver" = "$req" ] ||
  cv_ng "VERSION ($real_ver) と common.sh の CONTRACT_VERSION_REQUIRED ($req) が違う"
major="${real_ver%%.*}"
cli="$(sed -n 's/^export E2E_CLI_CONTRACT=//p' "$ASSETS/e2e-cli.sh.template")"
[ "$cli" = "$major" ] ||
  cv_ng "VERSION の MAJOR ($major) と template の E2E_CLI_CONTRACT ($cli) が違う (生成した CLI が起動時に止まる)"
# MAJOR を上げたら移行の節が要る。無いと作り直しの手順が「読み替える」先を失う。
# 見出しは「### 移行（N.x → M.x）」(全角の括弧) で、新しい MAJOR は矢印の後ろにある。
# CONTRACT.md には書き方の例 (コードフェンスの中の「### 移行（1.x → 2.x）」) があるので、フェンスの外だけを見る
if [ "$major" -gt 1 ] &&
   ! awk '/^```/ { fence = !fence; next } !fence' "$ASSETS/CONTRACT.md" |
     grep -Eq "^### 移行[（(].*→ *$major\.x"; then
  cv_ng "CONTRACT.md に「### 移行（… → $major.x）」の節が無い (MAJOR を上げたら旧→新の対応を書く)"
fi
[ "$fail" -eq "$cv_fail" ] && pass=$((pass+1))

# --- references/update-assets.sh ------------------------------------------------
# 実物の資産ではなく、使い捨ての「スキル」を組んで流す。手入れの検出はスクリプトの隣の
# asset-hashes.txt を引くので、実物に向けると期待値が資産の中身に縛られ、資産を直すたびに動く。
# スキルは git の外に置く (npx skills で入ったスキルと同じく、履歴に頼れないことを確かめる)。
echo "references/update-assets.sh"

SK="$tmp/skill"
mkdir -p "$SK/assets" "$SK/references"
cp "$BASE/../../skills/setup-e2e-cli/references/update-assets.sh" "$SK/references/"
add_hashes() { # 今の $SK/assets の版の行を、使い捨てのスキルの asset-hashes.txt に足す
  local v f b
  v="$(cat "$SK/assets/VERSION")"
  for f in "$SK/assets"/*; do
    b="$(basename "$f")"
    case "$b" in *.template) continue ;; esac
    printf '%s  %s  %s\n' "$v" "$(sha256sum "$f" | cut -d' ' -f1)" "$b"
  done >> "$SK/references/asset-hashes.txt"
}
# v1.0.0: dropme.txt は次の版で消えるファイル、*.template は配られないファイル
printf '1.0.0\n' > "$SK/assets/VERSION"
printf 'v1 の common\n' > "$SK/assets/common.sh"
printf 'viewer v1\n' > "$SK/assets/Caddyfile.viewer"
printf '消える予定\n' > "$SK/assets/dropme.txt"
printf '雛形\n' > "$SK/assets/x.sh.template"
cat > "$SK/assets/CONTRACT.md" <<'DOC'
# 契約

## 必須

| 変数 | 意味 |
|---|---|
| `E2E_ID` | 識別子 |

## 任意
DOC
add_hashes
cp -R "$SK/assets" "$tmp/assets-v1"
# 版を上げずに直した 1.0.0 の common.sh (同じ版で中身が 2 通り)。どちらで生成していても手入れではない
printf 'v1 の common (版を上げずに直した)\n' > "$tmp/common-v1b.sh"
printf '1.0.0  %s  common.sh\n' "$(sha256sum "$tmp/common-v1b.sh" | cut -d' ' -f1)" >> "$SK/references/asset-hashes.txt"
# v1.1.0: common.sh が変わり、newfile.js が増え、dropme.txt が消え、必須に E2E_NEWVAR が増える
printf '1.1.0\n' > "$SK/assets/VERSION"
printf 'v2 の common\n' > "$SK/assets/common.sh"
printf '新しいファイル\n' > "$SK/assets/newfile.js"
rm "$SK/assets/dropme.txt"
# shellcheck disable=SC2016  # バッククォートは markdown の表記で、展開の意図ではない
sed -i 's/^## 任意$/| `E2E_NEWVAR` | 1.1.0 で追加 |\n\n## 任意/' "$SK/assets/CONTRACT.md"
add_hashes

make_target() { # $1: 名前, $2: cli に書く export 行, $3: git init するか (既定 1)
  local r="$tmp/$1" f b
  mkdir -p "$r/e2e/lib"
  for f in "$tmp/assets-v1"/*; do
    b="$(basename "$f")"
    case "$b" in *.template) continue ;; esac
    cp "$f" "$r/e2e/lib/$b"
  done
  printf '#!/usr/bin/env bash\n%s\n. lib/common.sh\n' "$2" > "$r/e2e/e2e-cli.sh"
  if [ "${3:-1}" = 1 ]; then
    git -C "$r" init -q -b main 2>/dev/null
    git -C "$r" config user.email t@example.com
    git -C "$r" config user.name テスト
    git -C "$r" add -A && git -C "$r" commit -qm 'fixture'
  fi
}

run_ua() { # $1: ケース名, 以降: update-assets.sh の引数
  local name=$1; shift
  "$SK/references/update-assets.sh" "$@" >"$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >>"$tmp/out"
  mask "$tmp/out"
  compare "$name" "expected/$name.txt" "$tmp/out"
}

run_ua ua-usage
mkdir -p "$tmp/ua-empty"
run_ua ua-not-generated "$tmp/ua-empty"

# 更新できる形。取り残し (dropme.txt) の報告と、置換後の lib の姿まで焼く
make_target ua-ok 'export E2E_ID=a
export E2E_NEWVAR=b'
"$SK/references/update-assets.sh" "$tmp/ua-ok" >"$tmp/out" 2>&1
printf 'exit=%d\n' "$?" >>"$tmp/out"
# ls の並びはロケールで変わる (macOS の en_US.UTF-8 では大文字小文字を区別しない)。C の並びに揃える
{ echo '--- 置換後の lib'; LC_ALL=C ls "$tmp/ua-ok/e2e/lib"; cat "$tmp/ua-ok/e2e/lib/VERSION"; } >>"$tmp/out"
mask "$tmp/out"
compare "ua-update-ok" "expected/ua-update-ok.txt" "$tmp/out"

# 同版ならなにもしない。同版で中身が違えば手入れとして止まる
run_ua ua-same-clean "$tmp/ua-ok"
printf '手入れ\n' >> "$tmp/ua-ok/e2e/lib/common.sh"
run_ua ua-same-edited "$tmp/ua-ok"

# 必須が増えたのに export が無ければ、置換した上で exit 2
make_target ua-mv 'export E2E_ID=a'
run_ua ua-missing-var "$tmp/ua-mv"

# 手入れ (コミット済み) は表のハッシュとの突き合わせで捕まえ、--force で初めて通る
make_target ua-he 'export E2E_ID=a
export E2E_NEWVAR=b'
printf '手入れ\n' >> "$tmp/ua-he/e2e/lib/common.sh"
printf '自前のファイル\n' > "$tmp/ua-he/e2e/lib/mine.txt"
git -C "$tmp/ua-he" add -A && git -C "$tmp/ua-he" commit -qm '手入れ'
run_ua ua-hand-edit "$tmp/ua-he"
run_ua ua-force --force "$tmp/ua-he"

# 同じ版のもう 1 通りの中身で生成していても、手入れとはみなさずに更新する
make_target ua-va 'export E2E_ID=a
export E2E_NEWVAR=b'
cp "$tmp/common-v1b.sh" "$tmp/ua-va/e2e/lib/common.sh"
git -C "$tmp/ua-va" commit -qam '版を上げずに直した資産で生成した体'
run_ua ua-variant "$tmp/ua-va"

# 表に生成先の版が無ければ、手入れを検査できないので exit 2 (--force を勧める)
cp -R "$SK" "$tmp/skill-nohash"
grep '^#' "$SK/references/asset-hashes.txt" > "$tmp/skill-nohash/references/asset-hashes.txt" || true
make_target ua-nh 'export E2E_ID=a
export E2E_NEWVAR=b'
"$tmp/skill-nohash/references/update-assets.sh" "$tmp/ua-nh" >"$tmp/out" 2>&1
printf 'exit=%d\n' "$?" >>"$tmp/out"
mask "$tmp/out"
compare "ua-no-hashes" "expected/ua-no-hashes.txt" "$tmp/out"

# 未コミットの差分は (手入れの検査より先に) 止める
make_target ua-uc 'export E2E_ID=a
export E2E_NEWVAR=b'
printf '未コミット\n' >> "$tmp/ua-uc/e2e/lib/common.sh"
run_ua ua-uncommitted "$tmp/ua-uc"

# 実行中 (run / ui / check がロックを握っている) なら止める
make_target ua-lk 'export E2E_ID=a
export E2E_NEWVAR=b'
UALK="$tmp/ua-lk/.git/e2e-cli/alpha"
mkdir -p "$UALK"; : >"$UALK/lock"
flock "$UALK/lock" bash -c "touch '$tmp/ua-held'; until [ -e '$tmp/ua-go' ]; do sleep 0.1; done" &
HOLDER=$!
wait_for "[ -e '$tmp/ua-held' ]"
run_ua ua-locked "$tmp/ua-lk"
touch "$tmp/ua-go"; wait "$HOLDER"

# 生成先の方が新しければ、このスキル側が古い
make_target ua-nw 'export E2E_ID=a'
printf '9.9.9\n' > "$tmp/ua-nw/e2e/lib/VERSION"
git -C "$tmp/ua-nw" commit -qam '版を上げた体'
run_ua ua-newer "$tmp/ua-nw"

# git リポジトリの外でも動く (実行中・未コミットの検査だけ飛ぶ)
make_target ua-ng 'export E2E_ID=a
export E2E_NEWVAR=b' 0
run_ua ua-no-git "$tmp/ua-ng/e2e/lib"

# MAJOR が動いたら、置換した上で作り直しの指示を出して exit 2。
# スキルの版を進めるので最後に流す
printf '2.0.0\n' > "$SK/assets/VERSION"
add_hashes
make_target ua-mj 'export E2E_ID=a
export E2E_NEWVAR=b'
run_ua ua-major "$tmp/ua-mj"

# ---------------------------------------------------------------------------
printf '\n'
if [ "$update" -eq 1 ]; then
  echo "期待値を更新した。**差分を git diff で確認すること。**"
  exit 0
fi
printf '一致 %d / 不一致 %d\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
