#!/usr/bin/env bash
# コミットに入る中身の指紋を出す。read-status.sh が確認のときに出し、commit.sh が
# コミットの直前に取り直して比べる (--expect)。確認を出してから OK が入るまでに作業ツリーが
# 変わったら、確認に出したものと違うものがコミットされるのを止めるため。
#
# 使い方:
#   fingerprint.sh [--base <コミット>]              # 変更を全部入れるとき (git commit -a 相当)
#   fingerprint.sh [--base <コミット>] <パス>...    # 束のパスを渡すとき (git commit -- <パス> 相当)
#   fingerprint.sh [--base <コミット>] --index      # hunk の束のとき (パスを渡さない git commit 相当)
#
# stdout (1 行):
#   <基準のコミット>:<ハッシュ 12 桁>
#
# 指紋は、対象のファイルごとの作業ツリーの中身のハッシュを並べたもののハッシュ。
# 対象はコミットと同じ範囲に絞る。範囲の外のファイルを触っても変わらない。
#   パスを渡したとき  基準のコミットから変わったファイルと、未追跡のファイル (そのパスの下)
#   --index           今の HEAD と比べて index に載っているファイル
#   どちらも無いとき  基準のコミットから変わった追跡下のファイル (-a は未追跡を入れない)
#
# diff ではなく中身で見るのは、未追跡のファイルを確認の後に git add する経路があるため
# (hunk の束の 2 つ目以降)。diff は追跡されると表し方が変わり、何も触っていないのに止まる。
#
# 基準をコミットに固定するのは、束を順にコミットして HEAD が動いても、残りの束の対象が
# 変わらないようにするため。commit.sh は指紋の前半から基準を取る。
# まだコミットが無い repo では、基準は空の tree になる。--base はそれも受け付けること。
# 受け付けないと、最初のコミットでは commit.sh が取り直せずに必ず 66 で止まり、確認の
# 出し直しを繰り返す。
#
# --index でも作業ツリーの中身で見る。index だけを比べると、hunk の束を組むたびに変わるうえ、
# 利用者がファイルを編集しても変わらない (後の束の hunk に混ざる)。
#
# 終了ステータス:
#   0         出せた
#   2         使い方の誤り
#   それ以外  git の失敗 (リポジトリの外・基準のコミットが無いなど)
set -eu

base=""
if [[ "${1:-}" == --base ]]; then
  if (($# < 2)); then
    echo "fingerprint.sh: --base にコミットを渡す" >&2
    exit 2
  fi
  empty=$(git hash-object -t tree /dev/null)
  if [[ "$2" == "$empty" ]]; then
    base=$empty
  else
    base=$(git rev-parse --verify -q "$2^{commit}") || {
      echo "fingerprint.sh: 基準のコミットが無い: $2" >&2
      exit 1
    }
  fi
  shift 2
fi
if [[ -z "$base" ]]; then
  # まだコミットが無ければ空の tree と比べる
  base=$(git rev-parse --verify -q 'HEAD^{commit}' || git hash-object -t tree /dev/null)
fi

paths=()
mode=all
if [[ "${1:-}" == --index ]]; then
  if (($# > 1)); then
    echo "fingerprint.sh: --index にパスは渡せない" >&2
    exit 2
  fi
  mode=index
elif (($# > 0)); then
  mode=paths
  paths=("$@")
fi

# 対象のパスを NUL 区切りで、リポジトリのルートからのパスで出す。
# git diff --name-only はルートから、ls-files は --full-name でルートから出す
list_files() {
  case "$mode" in
    index)
      local head
      head=$(git rev-parse --verify -q 'HEAD^{commit}' || git hash-object -t tree /dev/null)
      git diff --cached --name-only --no-renames -z "$head"
      ;;
    all)
      git diff --name-only --no-renames -z "$base"
      ;;
    paths)
      git diff --name-only --no-renames -z "$base" -- "${paths[@]}"
      git ls-files --others --exclude-standard --full-name -z -- "${paths[@]}"
      ;;
  esac
}

files=()
while IFS= read -r -d '' f; do files+=("$f"); done < <(list_files | LC_ALL=C sort -z -u)

cd "$(git rev-parse --show-toplevel)"
hash=$(
  for f in ${files[@]+"${files[@]}"}; do
    if [[ -d "$f" && ! -L "$f" ]]; then
      printf '%s\tdir\n' "$f" # サブモジュール。中身は見ない
    elif [[ -e "$f" || -L "$f" ]]; then
      printf '%s\t%s\n' "$f" "$(git hash-object -- "$f")"
    else
      printf '%s\tdeleted\n' "$f"
    fi
  done | git hash-object --stdin
)

printf '%s:%s\n' "$base" "${hash:0:12}"
