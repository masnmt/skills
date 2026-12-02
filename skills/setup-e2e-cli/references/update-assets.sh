#!/usr/bin/env bash
# 生成先の資産 (lib/) を、このスキルの assets/ の版へ丸ごと更新する。
# update-assets.md の手順のうち決定的な部分 (版の突き合わせ・手入れの検出・
# 実行中でないかの確認・atomic な置換・取りこぼしの検出) を畳んだもの。
# 呼ぶのは update-assets.md を読んだ Claude だが、利用者が直接叩いてもよい。
#
# usage: update-assets.sh [--force] <生成先の lib ディレクトリ | リポジトリのルート>
#
# 生成はしない (実測と判断が本体なので、スキルの Step 1〜4 で行う)。
# e2e-cli.sh の作り直し (MAJOR) と検証もしない。要るときは止まって指示を出す。
#
# 手入れの検出: 突き合わせる旧版の資産は生成先に無い (丸ごと置換なので前の版が
# 残らない)。隣の asset-hashes.txt (配った版ごとの資産の sha256) の、生成先と
# 同じ版の行と比べる。差が出たら手入れで、消してよいかを決められるのは利用者だけ。
# --force はその検査と未コミットの検査を飛ばす。**利用者が「捨ててよい」と
# 言ったときだけ使うこと。**
#
# 終了ステータス:
#   0   更新した / 同版で何も要らなかった
#   1   中止した (手入れ・未コミットの差分・実行中・資産の方が古い など)
#   2   置換だけでは済まない。出力の指示に従うこと
#       (MAJOR 違い / 必須変数の不足 / 表に版が無く手入れを検査できない)
#   64  引数の誤り
set -euo pipefail

msg()  { printf '  → %s\n' "$*"; }
warn() { printf '  ! %s\n' "$*" >&2; }
die()  { printf '  ✗ %s\n' "$*" >&2; exit 1; }

usage() {
  echo "usage: $0 [--force] <生成先の lib ディレクトリ | リポジトリのルート>" >&2
}

force=''
if [ "${1:-}" = --force ]; then force=1; shift; fi
if [ $# -ne 1 ] || [ ! -e "$1" ]; then
  usage
  exit 64
fi

# pwd -P で symlink (~/.claude/skills/ → ~/.agents/skills/ など) を越えて実体に立つ。
# realpath は macOS の古い版に無いので使わない。
# bash 3.2 (macOS 標準) で動くように書く: mapfile を使わず、空かもしれない配列は
# ${a[@]+"${a[@]}"} で展開する (3.2 は set -u の下で空の配列の展開を unbound variable で止める)
skill_root="$(cd "$(dirname "$0")/.." && pwd -P)"
assets="$skill_root/assets"
[ -f "$assets/VERSION" ] || die "資産が見つかりません: $assets/VERSION"
new_ver="$(cat "$assets/VERSION")"

# --- 生成先の lib を特定する --------------------------------------------------
if [ -f "$1/VERSION" ] && [ -f "$1/common.sh" ]; then
  dst="$(cd "$1" && pwd -P)"
else
  libs=()
  while IFS= read -r l; do libs+=("$l"); done < <(find "$1" -name VERSION -path '*/lib/*' \
                        -not -path '*/node_modules/*' -not -path '*/.git/*' 2>/dev/null | sort)
  if [ "${#libs[@]}" -eq 0 ]; then
    die "生成済みの資産 (lib/VERSION) が見つかりません: $1
     未生成なら更新ではなく生成。setup-e2e-cli スキルの Step 1 から入ること"
  fi
  if [ "${#libs[@]}" -gt 1 ]; then
    printf '  ✗ lib が複数あります。どれかを直接指定してください:\n' >&2
    printf '      %s\n' "${libs[@]%/VERSION}" >&2
    exit 64
  fi
  dst="$(cd "$(dirname "${libs[0]}")" && pwd -P)"
fi
cur_ver="$(cat "$dst/VERSION")"
repo="$(git -C "$dst" rev-parse --show-toplevel 2>/dev/null)" || repo=''

# --- 同版なら、手が入っていないことだけ見て終わる ------------------------------
if [ "$cur_ver" = "$new_ver" ]; then
  bad=()
  for f in "$assets"/*; do
    b="$(basename "$f")"
    case "$b" in *.template) continue ;; esac
    if [ ! -f "$dst/$b" ]; then
      bad+=("$b (無い。部分コピーの事故)")
    elif ! cmp -s "$f" "$dst/$b"; then
      bad+=("$b (同版なのに中身が違う。手入れされている)")
    fi
  done
  if [ "${#bad[@]}" -gt 0 ]; then
    printf '  ✗ 同版 (%s) なのに資産と一致しません:\n' "$cur_ver" >&2
    printf '      %s\n' "${bad[@]}" >&2
    echo '     次の更新で消える変更が入っています。利用者に報告して指示を仰ぐこと' >&2
    exit 1
  fi
  msg "同版 ($cur_ver) なので何もしない"
  exit 0
fi

newest="$(printf '%s\n%s\n' "$cur_ver" "$new_ver" | sort -V | tail -n 1)"
if [ "$newest" = "$cur_ver" ]; then
  die "生成先 ($cur_ver) の方が資産 ($new_ver) より新しい。このスキルが古いので、npx skills update setup-e2e-cli -g で更新してから来ること"
fi

# --- 実行中・未コミットの検査 --------------------------------------------------
# bash はスクリプトを逐次読むが、mv の rename なら走行中のプロセスは古い inode を
# 読み続けられる。それでも実行中に入れ替えないのは、image のタグと viewer の設定が
# 実行の途中で食い違うため。run / ui / check はロックを取るので、そこで見る。
if [ -n "$repo" ]; then
  gcd="$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir)"
  for l in "$gcd"/e2e-cli/*/lock; do
    [ -e "$l" ] || continue
    if command -v flock >/dev/null 2>&1 && ! flock -n "$l" true; then
      die "実行中の run / ui / check があります (ID: $(basename "$(dirname "$l")"))。終わってから来ること"
    fi
  done
  if [ -z "$force" ] && [ -n "$(git -C "$repo" status --porcelain -- "$dst" 2>/dev/null)" ]; then
    die "lib/ に未コミットの差分があります。上書きすると黙って消えるので、コミットするか捨ててから来ること
     (利用者が捨ててよいと言ったなら --force)"
  fi
else
  warn "$dst は git リポジトリの外にある。実行中・未コミット・手入れの検査は飛ばす"
fi

# --- 手入れの検出 (references/asset-hashes.txt の、生成先と同じ版の行と突き合わせる) ---
# 表は配った版ごとの資産の sha256。npx skills で入ったスキルはただのコピーで git の履歴が
# 無いので、旧版の中身ではなくハッシュを持つ。同じ版で中身が何通りかあれば (版を上げずに
# 資産を直した)、どれに一致しても手入れではない。
hashes="$skill_root/references/asset-hashes.txt"
sha256() { # $1: ファイル。16 進の sha256 だけを出す (macOS には sha256sum が無いので shasum)
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1"
  else
    shasum -a 256 "$1"
  fi | cut -d' ' -f1
}
in_table() { # $1: 版, $2: ファイル名, $3: sha256 (省くとファイル名だけで引く)
  awk -v v="$1" -v b="$2" -v h="${3:-}" \
    '$1 == v && $3 == b && (h == "" || $2 == h) { found = 1 } END { exit !found }' "$hashes"
}
if [ -z "$force" ]; then
  if ! awk -v v="$cur_ver" '$1 == v { found = 1 } END { exit !found }' "$hashes" 2>/dev/null; then
    warn "版 $cur_ver の資産のハッシュが $hashes に無く、手入れの有無を突き合わせられない"
    echo '     生成先の履歴を目で確かめること (資産を作った/更新したコミット以外が混じっていないか):' >&2
    printf '       git -C %s log --oneline -- %s\n' "${repo:-<生成先>}" "$dst" >&2
    echo '     混じっていなければ --force で進める。混じっていたら利用者に報告する' >&2
    exit 2
  fi
  edited=()
  for f in "$dst"/*; do
    b="$(basename "$f")"
    if ! in_table "$cur_ver" "$b"; then
      edited+=("$b (版 $cur_ver の資産に無いファイル)")
    elif ! in_table "$cur_ver" "$b" "$(sha256 "$f")"; then
      edited+=("$b (版 $cur_ver の原本と違う)")
    fi
  done
  if [ "${#edited[@]}" -gt 0 ]; then
    printf '  ✗ 生成先に手入れがあります:\n' >&2
    printf '      %s\n' "${edited[@]}" >&2
    echo '     丸ごと置換で消える。捨ててよいかを利用者に確認し、よければ --force で進めること' >&2
    exit 1
  fi
fi

# --- 丸ごと置き換える -----------------------------------------------------------
# ファイルを数えない (数えると取りこぼす)。cp で直接上書きせず .new → mv (rename は
# atomic なので、読みかけのプロセスに書きかけを見せない)。
for f in "$assets"/*; do
  b="$(basename "$f")"
  case "$b" in *.template) continue ;; esac   # 雛形は生成のときだけ使う。lib/ へは入れない
  cp "$f" "$dst/$b.new" && mv "$dst/$b.new" "$dst/$b"
done
msg "更新した: $cur_ver → $new_ver ($dst)"

# 資産から消えたファイルは置換では消えずに残る。消してよいかは利用者に確かめる
leftover=()
for f in "$dst"/*; do
  b="$(basename "$f")"
  [ -f "$assets/$b" ] || leftover+=("$b")
done
if [ "${#leftover[@]}" -gt 0 ]; then
  warn "資産に無いファイルが残っています (上流で消えたもの。利用者に確かめてから消すこと):"
  printf '      %s\n' "${leftover[@]}" >&2
fi

need_work=''

# --- MAJOR が動いていたら、e2e-cli.sh の作り直しが要る --------------------------
if [ "${cur_ver%%.*}" != "${new_ver%%.*}" ]; then
  printf '  ! MAJOR が動いた (%s → %s)。資産のコピーでは済まず、e2e-cli.sh の作り直しが要ります。\n' \
    "$cur_ver" "$new_ver" >&2
  printf '     手順は %s の「作り直しが要るとき」(測り直しではなく値の移し替え)。\n' "$dst/CONTRACT.md" >&2
  echo '     作り直すまで、古い e2e-cli.sh は起動時に止まります (これは安全装置)' >&2
  need_work=1
fi

# --- 必須変数の不足 (増えた必須は export しないと compose の読み込みで落ちる) ---
# CONTRACT.md の「## 必須」の表の変数が、e2e-cli.sh か common.sh のどちらかで
# 代入されているかを見る (E2E_IMAGE / E2E_BASE_URL は common.sh が実行時に立てる)。
req=()
while IFS= read -r v; do req+=("$v"); done < <(
  awk '/^## 必須/{s=1;next} /^## /{s=0} s && /^\| `E2E_[A-Z_]+`/ { gsub(/[`|]/," "); print $1 }' \
    "$assets/CONTRACT.md")
clis=()
while IFS= read -r cli; do clis+=("$cli"); done < <(grep -l 'common\.sh' "$dst/.."/*.sh 2>/dev/null || true)
if [ "${#clis[@]}" -eq 0 ]; then
  warn "$dst/../ に e2e-cli.sh が見当たらない。必須変数の突き合わせは飛ばす"
fi
for cli in ${clis[@]+"${clis[@]}"}; do
  missing=()
  for v in ${req[@]+"${req[@]}"}; do
    if ! grep -Eq "(^|[^A-Z_])${v}=" "$cli" && ! grep -Eq "(^|[^A-Z_])${v}=" "$assets/common.sh"; then
      missing+=("$v")
    fi
  done
  if [ "${#missing[@]}" -gt 0 ]; then
    printf '  ! %s に必須の export が足りません (無いと compose の読み込みで落ちる):\n' "$cli" >&2
    printf '      export %s=...\n' "${missing[@]}" >&2
    printf '     意味は %s の「必須」の表。\n' "$dst/CONTRACT.md" >&2
    need_work=1
  fi
done

# --- 仕上げの案内 ---------------------------------------------------------------
warn "viewer が動いていれば古い設定のまま。次の起動の警告に従って clean --viewer で起こし直すこと"
echo '  検証と報告は update-assets.md の「スクリプトの後にやること」に従うこと'
if [ -n "$need_work" ]; then
  exit 2
fi
