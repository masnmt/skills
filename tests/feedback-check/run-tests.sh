#!/usr/bin/env bash
# 指摘の下書きを検査するスクリプト (feedback-check.sh) のテスト。
#
# 使い方:
#   tests/feedback-check/run-tests.sh
#
# どこから呼んでもよい (スクリプトの位置を基準にする)。
#
# 終了ステータス:
#   0   全部通った
#   1   通らない項目がある
#
# 見るのは 3 つ。
#   - 写しが揃っていること。スキルは別々に入れられるので、同じ中身を 6 か所に置いている
#     (写しの一覧は下の MAIN と COPIES だけに置く。写しのコメントには書かない)
#   - 写しにスキルの名前が出ないこと。写しは利用者のリポジトリにも置かれ、名前を追跡ファイルに
#     出せないリポジトリでは、コミットがフックで止まる
#   - 使い捨てのリポジトリで流し、拾うべきものを拾い、拾ってはいけないものを拾わないこと
#     (終了ステータスと、出力の要所)
#
# **利用者の git の設定を読まない** (GIT_CONFIG_GLOBAL=/dev/null・GIT_CONFIG_NOSYSTEM=1)。
# user.name などは、このテストが使い捨てのリポジトリに書いたものだけを使う。
set -u

cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../.. && pwd)
MAIN=$ROOT/skills/gen-commit-message/references/feedback-check.sh
# 雛形の写しはグロブで指す。このファイルは語の検査の例外の外にあり、雛形のスキル名を書けない
COPIES=(
  "$ROOT/skills/setup-maintainings/references/feedback-check.sh"
  "$ROOT"/skills/setup-maintainings/template/*/references/feedback-check.sh
  "$ROOT/skills/setup-e2e-cli/assets/feedback-check.sh"
  "$ROOT/skills/setup-local-https/references/feedback-check.sh"
  "$ROOT/skills/gen-pr-message/references/feedback-check.sh"
)
[ "${#COPIES[@]}" -eq 5 ] || { echo "写しの数が 5 でない (${#COPIES[@]})" >&2; exit 1; }

export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export USER=tyamada

pass=0; fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# $1: 項目名, 残り: 通れば 0 を返すコマンド
check() {
  local name=$1
  shift
  if "$@" >/dev/null 2>&1; then
    pass=$((pass+1))
  else
    printf '  NG %s\n' "$name"
    fail=$((fail+1))
  fi
}

# 直前に流した結果 (out・rc) を見る
out_has() { grep -qF -- "$1" "$tmp/out"; }
out_lacks() { ! grep -qF -- "$1" "$tmp/out"; }
lacks() { ! grep -qiF -- "$1" "$2"; } # $1: 語 (大文字小文字を問わない), $2: ファイル
rc_is() { [ "$(cat "$tmp/rc")" = "$1" ]; }

# $1: 流す場所, 残り: スクリプトへの引数。下書きは標準入力
run() {
  local dir=$1
  shift
  (cd "$dir" && bash "$MAIN" "$@") > "$tmp/out" 2>&1
  echo $? > "$tmp/rc"
}

echo "写し"
for c in "${COPIES[@]}"; do
  check "写しが揃っている: ${c#"$ROOT"/}" cmp -s "$MAIN" "$c"
done
# 名前はディレクトリから取る。スキルを足しても、ここを直さずに見る
for s in "$ROOT"/skills/*/; do
  s=$(basename "$s")
  check "写しにスキルの名前が出ない: $s" lacks "$s" "$MAIN"
done

# 案件の名前が入った使い捨てのリポジトリ
repo=$tmp/acme-portal
git init -q -b feature/billing-acme "$repo"
git -C "$repo" config user.name 'Taro Yamada'
git -C "$repo" config user.email taro@acme.example
git -C "$repo" remote add origin git@git.acme-corp.example:acme-corp/acme-portal.git

echo "環境から取る名前"
run "$repo" <<'FEEDBACK'
直す先: references/commit-amend.md

起きたこと: acme-portal の feature/billing-acme で Taro Yamada が tyamada として流した。git.acme-corp.example の acme-corp に push した

直し方: 手順に一文足す
FEEDBACK
check "名前を拾うと 1" rc_is 1
check "ルートのディレクトリ名" out_has "(acme-portal)"
check "ブランチ名" out_has "(feature/billing-acme)"
check "user.name" out_has "(Taro Yamada)"
check "\$USER" out_has "(tyamada)"
check "remote の host" out_has "(git.acme-corp.example)"
check "remote の owner" out_has "(acme-corp)"
check "行番号が付く" out_has "L3: "

echo "渡した語"
run "$repo" HANAMARU <<'FEEDBACK'
起きたこと: hanamaru の画面で止まった
FEEDBACK
check "渡した語を大文字小文字を問わず拾う" out_has "(HANAMARU)"

echo "形で分かるもの"
run "$tmp" <<'FEEDBACK'
起きたこと: /home/someone/work/x で落ちた。https://intra.example.co.jp/wiki を見た
連絡は someone@example.co.jp、ラベルは com.example.e2e.id、10.0.12.5 に繋いだ
token=abc123def と ghp_abcdefghijklmnop が出た。設定は password: hunter2xyz
FEEDBACK
check "形で拾うと 1" rc_is 1
check "ホームの絶対パス" out_has "ホームの絶対パス: /home/someone/work/x"
check "URL" out_has "URL: https://intra.example.co.jp/wiki"
check "メールアドレス" out_has "メールアドレス: someone@example.co.jp"
check "逆ドメイン" out_has "逆ドメイン: com.example.e2e.id"
check "IPv4" out_has "IPv4: 10.0.12.5"
check "秘密らしい値 (代入の形)" out_has "秘密らしい値: token=<伏せた>"
check "秘密らしい値 (空白を挟む代入の形)" out_has "秘密らしい値: password: <伏せた>"
check "秘密らしい値 (トークンの形)" out_has "秘密らしい値: ghp_<伏せた>"
check "秘密らしい値の値は出さない (代入の形)" out_lacks "abc123def"
check "秘密らしい値の値は出さない (空白を挟む代入の形)" out_lacks "hunter2xyz"
check "秘密らしい値の値は出さない (トークンの形)" out_lacks "abcdefghijklmnop"

echo "拾わないもの"
run "$repo" <<'FEEDBACK'
直す先: references/commit-amend.md「hunk の束」

起きたこと: 束を分けたら 2 つ目が main で落ちた。1.5.3 の common.sh と SKILL.md を読んだ。
http://localhost は拾うが、報告先の https://forms.gle/2Eny2q2nKpQ6o8TZ6 と https://github.com/masnmt/skills は拾わない。127.0.0.1 も拾わない

直し方: src と e2e の手順に一文足す
FEEDBACK
check "報告先のフォーム" out_lacks "forms.gle"
check "配布元の URL" out_lacks "github.com/masnmt/skills"
check "ループバックの IP" out_lacks "127.0.0.1"
check "版やファイル名をドメインと見ない" out_lacks "ドメイン"
check "ありふれた語 (main・src・e2e)" out_lacks "名前 (main)"
check "localhost の URL は拾う" out_has "URL: http://localhost"

echo "何も無い下書き"
run "$repo" <<'FEEDBACK'
直す先: references/commit-amend.md「hunk の束」

起きたこと: 束を 2 つに分けたら 2 つ目が落ちた

直し方: 手順に一文足す
FEEDBACK
check "何も無ければ 0" rc_is 0
check "何も出さない" test ! -s "$tmp/out"

echo "空の下書き"
printf '  \n' > "$tmp/blank"
run "$repo" < "$tmp/blank"
check "空なら 64" rc_is 64

echo "git の外"
run "$tmp" <<'FEEDBACK'
起きたこと: 手順の通りに流した
FEEDBACK
check "git の外でも流れる" rc_is 0

printf '\n通過 %d / 不通過 %d\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
