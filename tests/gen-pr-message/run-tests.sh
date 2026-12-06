#!/usr/bin/env bash
# gen-pr-message の実行物のゴールデンテスト。
#
# 使い方:
#   tests/gen-pr-message/run-tests.sh              検証する
#   tests/gen-pr-message/run-tests.sh --update     期待値を今の出力で置き換える
#
# どこから呼んでもよい (スクリプトの位置を基準にする)。
#
# 終了ステータス:
#   0   全部一致
#   1   差分あり
#
# **--update は差分を確認してから使うこと。** 検査の劣化をそのまま期待値に
# 焼き付けてしまう。
#
# 対象は references/ の実行物 (pr.sh・base-branch.sh・create-pr.sh・push-branch.sh・
# git-remote-lib.sh・read-changes.sh・pr-template.sh・title-bytes.sh)。
# 最後に、文書と frontmatter の静的検査 (隣の static-checks.sh) も流す。
#
# base-branch.sh・create-pr.sh・push-branch.sh・pr.sh は外部に触れるが、**ネットワークには出ない**。
# 使い捨ての bare リポジトリを相対パスで参照し、gh と ssh だけを stubs/ のダミーに差し替える。
#
# **git はスタブしない。** 本物を使い捨てのリポジトリに向ける。スタブした git では
# 「どんな引数で呼ばれたか」しか見られないが、本物なら ref がどう動いたかまで見える
# (origin/HEAD の解決、upstream のずれ、fetch 後の状態)。
#
# **ssh は必ずスタブする。** is_github_host が `ssh -G` を呼び、本物は
# ~/.ssh/config を読むので判定がマシンごとに変わる。
#
# **利用者の git の設定を読まない** (GIT_CONFIG_GLOBAL を使い捨ての設定に向け、GIT_CONFIG_NOSYSTEM=1)。
# CI には利用者の設定が無い。user.name などは、各リポジトリに書いたものだけを使う。
set -u

cd "$(dirname "$0")" || exit 1
BASE=$(pwd)
PRREF=$(cd ../../skills/gen-pr-message/references && pwd)
update=0
[ "${1:-}" = "--update" ] && update=1

pass=0; fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$tmp/gitconfig"
# bare リポジトリの HEAD も main にする。master のままだと、main だけを push した remote の
# HEAD が無いブランチを指し、`remote set-head origin --auto` が origin/HEAD を作れない
git config --file "$GIT_CONFIG_GLOBAL" init.defaultBranch main

# $1: テスト名, $2: 期待値ファイル, $3: 実際の出力ファイル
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

# --- title-bytes.sh --------------------------------------------------------
echo "title-bytes.sh"
for f in title-bytes/input/*.txt; do
  name=$(basename "$f" .txt)
  "$PRREF/title-bytes.sh" < "$f" > "$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >> "$tmp/out"
  compare "title-bytes/$name" "title-bytes/expected/$name.txt" "$tmp/out"
done

# --- pr-template.sh --------------------------------------------------------
# 使い捨ての git リポジトリを作って流す。**実リポジトリを対象にしないこと。**
echo "pr-template.sh"
run_pr_template() { # $1: ケース名, $2...: 作るテンプレートのパス
  local name=$1; shift
  local r="$tmp/repo-$name"
  mkdir -p "$r" && git -C "$r" init -q 2>/dev/null
  for p in "$@"; do mkdir -p "$r/$(dirname "$p")"; echo "テンプレート" > "$r/$p"; done
  (cd "$r" && "$PRREF/pr-template.sh") > "$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >> "$tmp/out"
  compare "pr-template/$name" "pr-template/expected/$name.txt" "$tmp/out"
}
run_pr_template none
run_pr_template root         "pull_request_template.md"
run_pr_template dot-github   ".github/pull_request_template.md"
run_pr_template docs         "docs/pull_request_template.md"
run_pr_template uppercase    ".github/PULL_REQUEST_TEMPLATE.md"
run_pr_template choices      ".github/PULL_REQUEST_TEMPLATE/bug.md" ".github/PULL_REQUEST_TEMPLATE/feature.md"

# --- read-changes.sh -------------------------------------------------------
# base から 2 コミット進んだブランチを作る。日付と author を固定して
# 出力が実行のたびに変わらないようにする
echo "read-changes.sh"
setup_repo() {
  local r=$1
  mkdir -p "$r" && git -C "$r" init -q -b main 2>/dev/null
  git -C "$r" config user.email t@example.com
  git -C "$r" config user.name テスト
  export GIT_AUTHOR_DATE='2026-01-01T00:00:00+0900' GIT_COMMITTER_DATE='2026-01-01T00:00:00+0900'
  echo a > "$r/a.txt"; git -C "$r" add -A; git -C "$r" commit -qm '最初のコミット'
  git -C "$r" checkout -qb feature
  echo b > "$r/b.txt"; git -C "$r" add -A; git -C "$r" commit -qm '1 つめの変更'
  echo c >> "$r/a.txt"; git -C "$r" add -A; git -C "$r" commit -qm '2 つめの変更'
  unset GIT_AUTHOR_DATE GIT_COMMITTER_DATE
}
r="$tmp/repo-changes"; setup_repo "$r"
for mode in plain diff; do
  if [ "$mode" = diff ]; then
    (cd "$r" && "$PRREF/read-changes.sh" --diff main) > "$tmp/out" 2>&1
  else
    (cd "$r" && "$PRREF/read-changes.sh" main) > "$tmp/out" 2>&1
  fi
  printf 'exit=%d\n' "$?" >> "$tmp/out"
  # ハッシュを伏せる。**fixture の中身を変えると値が動くので固定しない。**
  # commit 行・index 行の両方に出る
  sed -i -e 's/^commit [0-9a-f]\{40\}$/commit <sha>/' \
         -e 's/^index [0-9a-f]\{7,\}\.\.[0-9a-f]\{7,\}/index <hash>..<hash>/' "$tmp/out"
  compare "read-changes/$mode" "read-changes/expected/$mode.txt" "$tmp/out"
done
# 今いるブランチ (main) と違う PR 元を --head で渡す。plain と同じ 2 コミットが出ること
git -C "$r" checkout -q main
(cd "$r" && "$PRREF/read-changes.sh" --head refs/heads/feature main) > "$tmp/out" 2>&1
printf 'exit=%d\n' "$?" >> "$tmp/out"
sed -i -e 's/^commit [0-9a-f]\{40\}$/commit <sha>/' "$tmp/out"
compare "read-changes/head" "read-changes/expected/head.txt" "$tmp/out"
git -C "$r" checkout -q feature

# --- 外に触れる 4 本と pr.sh の共通 -----------------------------------------
# `gh` と `ssh` だけをスタブし、**git は本物を使う**。使い捨ての bare リポジトリを
# 相対パスで参照すれば fetch も push も本当に動くので、git をスタブする必要が無い。

# 使い捨ての remote つきリポジトリを作る。$1: 名前 → $tmp/<名前>/work が作業ツリー。
# 日付と author を固定するのは上の setup_repo と同じ理由。
make_remote_repo() {
  local r="$tmp/$1"
  mkdir -p "$r"
  git -C "$r" init -q --bare remote.git
  git -C "$r" init -q -b main work
  git -C "$r/work" config user.email t@example.com
  git -C "$r/work" config user.name テスト
  export GIT_AUTHOR_DATE='2026-01-01T00:00:00+0900' GIT_COMMITTER_DATE='2026-01-01T00:00:00+0900'
  echo a > "$r/work/a.txt"
  git -C "$r/work" add -A
  git -C "$r/work" commit -qm '最初のコミット'
  unset GIT_AUTHOR_DATE GIT_COMMITTER_DATE
  git -C "$r/work" remote add origin ../remote.git
  git -C "$r/work" push -q -u origin main
  git -C "$r/work" remote set-head origin --auto >/dev/null
}

# PATH を絞るときに張る実体は、PATH から GNU のディレクトリ (*/gnubin) を外して探す。
# macOS の CI はテスト本体のために GNU のコマンドを PATH に入れているが、テストされる側は
# macOS 標準の BSD のコマンドで動かしたい (CONTRIBUTING.md の「配るスクリプトは macOS で動くように書く」)。
# Linux では何も変わらない
sys_path=$(printf '%s\n' "$PATH" | tr ':' '\n' | grep -v '/gnubin$' | paste -s -d : -)
sys_cmd() { (PATH=$sys_path; command -v "$1"); }

# macOS の CI では、PATH で見つかる bash が差し替え (tests/macos/bash) になる。
# 差し替えは PATH を組み直すのに tr・grep・paste を使うので、それも張る。
# Linux では張らない (create-pr.sh が grep などに頼らないことを、絞った PATH で見ているため)
wrapper_deps=
case "$(sys_cmd bash)" in */tests/macos/bash) wrapper_deps="tr grep paste" ;; esac

# 実体を張った PATH を作る。$1: 出力先, $2 以降: 張る stub (`gh` は名前を gh にして張る)
#
# **`bash` を必ず張ること。** shebang が `#!/usr/bin/env bash` なので、`env` が
# PATH から bash を探せないと終了 127 になる (実測で踏んだ)。
#
# **`gh` を隠すのに PATH から /usr/bin を外す手は使えない。** gh・bash・git が
# 同じ /usr/bin にある環境では、外すと interpreter ごと消える。
# だから「要るものだけ張る」向きにしてある。
stub_path() {
  local d=$1; shift
  rm -rf "$d"; mkdir -p "$d"
  local c p
  # stat は create-pr.sh の退避名で、date -r がファイルを受けない BSD の date のときに使う
  for c in bash sh git sed cat date stat mv wc printf env dirname awk $wrapper_deps; do
    p=$(sys_cmd "$c") && ln -sf "$p" "$d/$c"
  done
  # ssh は常にスタブを張る (本物は ~/.ssh/config を読み、判定がマシン依存になる)
  ln -sf "$BASE/stubs/ssh" "$d/ssh"
  for c in "$@"; do ln -sf "$BASE/stubs/$c" "$d/gh"; done
}

# 張った PATH に足す。$1: 出力先, $2 以降: 足すコマンド
stub_add() {
  local d=$1; shift
  local c p
  for c in "$@"; do
    p=$(sys_cmd "$c") && ln -sf "$p" "$d/$c"
  done
}

# 出力の可変部分を伏せる。**主題は伏せないこと** (base=・source=・confirm=・prefix=・
# 終了コード)。伏せるのは実行のたびに変わる値だけ
mask() {
  sed -i -e "s|$tmp|<tmp>|g" \
         -e 's/PR_MESSAGE\.[0-9]\{6\}-[0-9]\{6\}\.txt/PR_MESSAGE.<stamp>.txt/g' \
         -e 's/^commit [0-9a-f]\{40\}$/commit <sha>/' "$1"
}

# --- git-remote-lib.sh -----------------------------------------------------
# source して関数を直接叩く。1 ファイルにまとめて diff する
echo "git-remote-lib.sh"
STUBS_LIB="$tmp/stubs-lib"
stub_path "$STUBS_LIB"
(
  # PATH の変更が部分シェル内に閉じることが狙い (SC2030/SC2031 はそれを指摘する)
  # shellcheck disable=SC2030
  PATH="$STUBS_LIB"; export PATH
  # shellcheck source=../../skills/gen-pr-message/references/git-remote-lib.sh
  . "$PRREF/git-remote-lib.sh"
  echo "=== https_prefix ==="
  for u in 'git@github.com:o/r.git' 'github-host:o/r.git' \
           'ssh://git@github.com/o/r.git' 'https://github.com/o/r.git' 'notaurl'; do
    printf '%-32s -> ' "$u"; https_prefix "$u" || echo '(return 1)'
  done
  echo "=== remote_host ==="
  for u in 'git@github.com:o/r.git' 'github-host:o/r.git' \
           'ssh://git@github.com/o/r.git' 'https://github.com/o/r.git'; do
    printf '%-32s -> ' "$u"; remote_host "$u" || echo '(return 1)'
  done
  echo "=== is_github_host ==="
  for h in github.com github-host gitlab.com; do
    printf '%-16s -> ' "$h"; if is_github_host "$h"; then echo yes; else echo no; fi
  done
  echo "=== is_auth_error ==="
  # 4 つめは認証失敗でも「リポジトリが無い」でも出るので、拾ってはいけない
  for m in 'Permission denied (publickey).' 'fatal: Authentication failed' \
           'could not read Username' 'fatal: Could not read from remote repository.' \
           'terminal prompts disabled' 'Host key verification failed'; do
    printf '%-46s -> ' "$m"; if is_auth_error "$m"; then echo AUTH; else echo other; fi
  done
) > "$tmp/out" 2>&1
mask "$tmp/out"
compare "git-remote-lib/functions" "git-remote-lib/expected/functions.txt" "$tmp/out"

# --- base-branch.sh --------------------------------------------------------
echo "base-branch.sh"
make_remote_repo bb
W="$tmp/bb/work"
STUBS_BB="$tmp/stubs-bb"
stub_path "$STUBS_BB"

run_bb() { # $1: ケース名, $2 以降: base-branch.sh の引数
  local name=$1; shift
  (cd "$W" && PATH="$STUBS_BB" "$PRREF/base-branch.sh" "$@") > "$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >> "$tmp/out"
  mask "$tmp/out"
  compare "base-branch/$name" "base-branch/expected/$name.txt" "$tmp/out"
}

run_bb origin-head
run_bb argument main
run_bb argument-strips-origin origin/main
run_bb missing nosuch
run_bb fetch --fetch

# gh-merge-base 由来
git -C "$W" checkout -qb feature
git -C "$W" config branch.feature.gh-merge-base main
run_bb gh-merge-base
git -C "$W" checkout -q main
# 今いるブランチ (main) と違う PR 元の gh-merge-base を --head で読む
run_bb head-gh-merge-base --head feature
git -C "$W" config --unset branch.feature.gh-merge-base

# base がローカルにだけある (重ねた PR の下のブランチをまだ push していない) → exit 1 と local=
run_bb local-only feature
git -C "$W" branch -q -D feature

# origin/HEAD が実在しない ref を指す → exit 2 (broken-head.md への分岐)
git -C "$W" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/gone
run_bb dangling-head
git -C "$W" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main

# fork 構成。ローカル main が origin 以外を追跡 → confirm=1
git -C "$tmp/bb" init -q --bare upstream.git
git -C "$W" remote add upstream ../upstream.git
git -C "$W" push -q upstream main
git -C "$W" branch --set-upstream-to=upstream/main main >/dev/null
run_bb upstream-differs main
git -C "$W" branch --set-upstream-to=origin/main main >/dev/null

# --- create-pr.sh ----------------------------------------------------------
echo "create-pr.sh"
make_remote_repo cp
CW="$tmp/cp/work"

run_cp() { # $1: ケース名, $2: PATH に張る gh (空なら gh 無し), stdin: メッセージ
  local name=$1 gh=$2 d="$tmp/stubs-cp"
  if [ -n "$gh" ]; then stub_path "$d" "$gh"; else stub_path "$d"; fi
  (cd "$CW" && PATH="$d" "$PRREF/create-pr.sh") > "$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >> "$tmp/out"
  mask "$tmp/out"
  compare "create-pr/$name" "create-pr/expected/$name.txt" "$tmp/out"
}

run_cp no-arrow gh-ok <<'EOF'
矢印がない

タイトル

本文
EOF

run_cp base-has-origin gh-ok <<'EOF'
origin/main <- feature

タイトル

本文
EOF

run_cp line2-not-blank gh-ok <<'EOF'
main <- feature
空行でない
タイトル

本文
EOF

run_cp line4-not-blank gh-ok <<'EOF'
main <- feature

タイトル
空行でない
本文
EOF

# **3 行目が空でも 4 行目が空行でないと、先に「4 行目」の検査に当たる。**
# タイトル空の分岐へ届かせるには 4 行目を空行のまま 5 行目に本文を置く
run_cp empty-title gh-ok <<'EOF'
main <- feature



本文
EOF

run_cp ok gh-ok <<'EOF'
main <- feature

タイトル

本文
EOF

run_cp url-unknown gh-urlless <<'EOF'
main <- feature

タイトル

本文
EOF

# ここから先はファイルへ落とす経路。1 回目で PR_MESSAGE.txt ができ、
# 2 回目で退避 (rotated=) が起きる。**順序を入れ替えないこと**
rm -f "$CW/.git/PR_MESSAGE.txt"
run_cp gh-fails gh-fail <<'EOF'
main <- feature

タイトル

本文
EOF

# mtime を固定して退避名を安定させる。伏せてはいるが、桁が変わると差分になる
touch -d '2026-01-01 00:00:00' "$CW/.git/PR_MESSAGE.txt"
run_cp rotated gh-fail <<'EOF'
main <- feature

2 回目

本文
EOF

rm -f "$CW"/.git/PR_MESSAGE*.txt
run_cp gh-absent '' <<'EOF'
main <- feature

タイトル

本文
EOF

rm -f "$CW"/.git/PR_MESSAGE*.txt
run_cp long-title gh-ok <<'EOF'
main <- feature

これは非常に長いタイトルでありバイト数が七十二バイトを超えることを意図しています

本文
EOF

# --- push-branch.sh --------------------------------------------------------
echo "push-branch.sh"
make_remote_repo pb
PW="$tmp/pb/work"
STUBS_PB="$tmp/stubs-pb"
stub_path "$STUBS_PB" gh-ok

run_pb() { # $1: ケース名, $2: GIT_SSH_COMMAND (空なら既定), $3 以降: 引数
  local name=$1 sshcmd=$2; shift 2
  # **`${x:+VAR=...}` で環境変数を前置しないこと。** 展開後の語は代入ではなく
  # コマンド名として扱われ、終了 127 になる (実測)。export して部分シェルに閉じ込める
  (
    cd "$PW" || exit 1
    # 上と同じく、閉じ込めるのが狙い
    # shellcheck disable=SC2030,SC2031
    export PATH="$STUBS_PB"
    # 部分シェルに閉じるのが狙い (SC2030/SC2031 はそれを指摘する)
    # shellcheck disable=SC2030,SC2031
    [ -n "$sshcmd" ] && export GIT_SSH_COMMAND="$sshcmd"
    "$PRREF/push-branch.sh" "$@"
  ) > "$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >> "$tmp/out"
  mask "$tmp/out"
  compare "push-branch/$name" "push-branch/expected/$name.txt" "$tmp/out"
}

git -C "$PW" checkout -qb topic
run_pb ok '' topic
run_pb no-branch ''
run_pb bad-flag '' --nosuch

# 認証で落ちる。remote を ssh 形式にしてからスタブの ssh を使わせる。
# gh が在り github.com 宛てなので prefix= が出て 3 (読み替えの余地あり)
git -C "$PW" remote set-url origin 'git@github.com:o/r.git'
run_pb auth-fail "$BASE/stubs/ssh-authfail" topic
# gh が無ければ読み替えられないので 4
stub_path "$STUBS_PB"
run_pb auth-fail-no-gh "$BASE/stubs/ssh-authfail" topic
stub_path "$STUBS_PB" gh-ok
git -C "$PW" remote set-url origin ../remote.git

# --- pr.sh -------------------------------------------------------------------
# prepare / create の合成を通しで見る。個々の判断 (base の決定・push・PR 作成) は
# 上の各節が細かく見ているので、ここは「1 回で全部そろうこと」と終了コードの写像だけ
echo "pr.sh"
make_remote_repo pr
PW2="$tmp/pr/work"
STUBS_PR="$tmp/stubs-pr"
stub_path "$STUBS_PR" gh-ok
# pr-template.sh が find と sort、title の検査経路は head を使う
stub_add "$STUBS_PR" find sort head

export GIT_AUTHOR_DATE='2026-01-01T00:00:00+0900' GIT_COMMITTER_DATE='2026-01-01T00:00:00+0900'
git -C "$PW2" checkout -qb feature
mkdir -p "$PW2/.github"
printf '## 目的\n' > "$PW2/.github/pull_request_template.md"
echo b > "$PW2/b.txt"
git -C "$PW2" add -A
git -C "$PW2" commit -qm 'feature の変更'
unset GIT_AUTHOR_DATE GIT_COMMITTER_DATE

run_pr() { # $1: ケース名, $2: 空か GIT_SSH_COMMAND, $3 以降: pr.sh の引数。stdin は素通し
  local name=$1 sshcmd=$2; shift 2
  (
    cd "$PW2" || exit 1
    # PATH の変更を部分シェルに閉じ込める
    # shellcheck disable=SC2031
    export PATH="$STUBS_PR"
    # 同上。閉じ込めるのが狙い
    # shellcheck disable=SC2030,SC2031
    [ -n "$sshcmd" ] && export GIT_SSH_COMMAND="$sshcmd"
    "$PRREF/pr.sh" "$@"
  ) > "$tmp/out" 2>&1
  printf 'exit=%d\n' "$?" >> "$tmp/out"
  mask "$tmp/out"
  sed -i -e 's/^index [0-9a-f].*/index <hash>/' "$tmp/out"
  compare "pr/$name" "pr/expected/$name.txt" "$tmp/out"
}

# 1 回で base・gh/push・テンプレート・log/diff まで全部そろう
run_pr prepare-ok '' prepare --fetch

# コミットが無いときは 6 (base-branch.sh の 1 と衝突させない)
git -C "$PW2" checkout -q main
run_pr prepare-no-commits '' prepare
# 今いるブランチ (main) と違う PR 元を --head で渡す。branch= と commits= が PR 元のもの
run_pr prepare-head '' prepare --head feature
# --head のブランチがローカルに無ければ 64 (fetch もしない)
run_pr prepare-head-missing '' prepare --fetch --head nosuch
git -C "$PW2" checkout -q feature

# FILE の口。push も PR も起きない
run_pr create-save '' create --save <<'EOF'
main <- feature

feat: テスト用のタイトル

本文の 1 行目
EOF

# 書式が不正なら 64。push もファイル出力も起きない (rotated= が出ないことが傍証)
run_pr create-format '' create <<'EOF'
向きの行が無い
EOF

# 認証で push できない → 3。メッセージは退避される (上の save の分が rotated に)
git -C "$PW2" remote set-url origin 'git@github.com:o/r.git'
run_pr create-auth "$BASE/stubs/ssh-authfail" create <<'EOF'
main <- feature

feat: テスト用のタイトル

本文の 1 行目
EOF
git -C "$PW2" remote set-url origin ../remote.git

# push (相対パスの bare リポジトリへ本物) → PR 作成まで 1 回で通る
run_pr create-ok '' create <<'EOF'
main <- feature

feat: テスト用のタイトル

本文の 1 行目
EOF

# origin が最新になった後は push を飛ばして作成だけ。gh が無ければ 4 でファイルに落ちる
STUBS_PR_NOGH="$tmp/stubs-pr-nogh"
stub_path "$STUBS_PR_NOGH"
stub_add "$STUBS_PR_NOGH" find sort head
SAVE_STUBS="$STUBS_PR"; STUBS_PR="$STUBS_PR_NOGH"
run_pr create-no-gh '' create <<'EOF'
main <- feature

feat: テスト用のタイトル

本文の 1 行目
EOF
STUBS_PR="$SAVE_STUBS"

# ローカルに無い head (リモートだけに在るブランチ) は push を飛ばして作成する
git -C "$PW2" push -q origin feature:remote-only
run_pr create-remote-head '' create <<'EOF'
main <- remote-only

feat: テスト用のタイトル

本文の 1 行目
EOF

# push 済みブランチにコミットを足したら、upstream があっても push が要る
export GIT_AUTHOR_DATE='2026-01-02T00:00:00+0900' GIT_COMMITTER_DATE='2026-01-02T00:00:00+0900'
echo c > "$PW2/c.txt"
git -C "$PW2" add -A
git -C "$PW2" commit -qm '追いコミット'
unset GIT_AUTHOR_DATE GIT_COMMITTER_DATE
run_pr create-stale-remote '' create <<'EOF'
main <- feature

feat: テスト用のタイトル

本文の 1 行目
EOF

# どこにも無いブランチは 64。push もファイルも起きない
run_pr create-unknown-branch '' create <<'EOF'
main <- nosuch

feat: テスト用のタイトル

本文の 1 行目
EOF

# --- 静的検査 -----------------------------------------------------------------
# 文書と frontmatter の規約は static-checks.sh が見る。期待値は持たないので、
# --update のときも流すだけ
echo "static-checks.sh"
if "$BASE/static-checks.sh" > "$tmp/static" 2>&1; then
  pass=$((pass+1))
else
  printf '  NG static-checks.sh\n'; sed 's/^/       /' "$tmp/static"; fail=$((fail+1))
fi

# ---------------------------------------------------------------------------
printf '\n'
if [ "$update" -eq 1 ]; then
  echo "期待値を更新した。**差分を git diff で確認すること。**"
  exit 0
fi
printf '一致 %d / 不一致 %d\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
