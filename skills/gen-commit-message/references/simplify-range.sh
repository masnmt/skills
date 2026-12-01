#!/usr/bin/env bash
# 未 push の範囲にたまったコードの変更を数え、/simplify を促す 1 行を出す。
# /simplify の結果をコミットした後は、同じ範囲に /code-review を促す 1 行を出す。
# 最後のコミットの後に呼ぶ。
#
# 使い方:
#   simplify-range.sh             # 数える。閾値未満なら何も出さない
#   simplify-range.sh --threshold <行数>
#                                 # 閾値をリポジトリの指示で変える。0 なら何も出さない
#   simplify-range.sh --mark      # /simplify の結果をコミットした直後。HEAD に印を置く
#   simplify-range.sh --reviewed  # /code-review の結果をコミットした直後。HEAD に印を置く
#   どれにも --lang ja|en を付けられる (出す 1 行の言語。既定は en)。返答にそのまま書き写す
#   ので、会話の言語に合わせて渡す
#
# 閾値の既定は 300 行。--threshold は数えるときだけ効き、--mark と --reviewed では無視する
# (--mark の 1 行は、/simplify を促した時点で閾値を通っているので閾値を見ない)。
#
# stdout (既定。コードの変更が閾値以上のときだけ、1 行):
#   未 push 6 コミット（simplify 後 4）: コード +348 行 / 文書 +40 行 → /simplify a1b2c3d..HEAD
#   6 unpushed commits (4 after simplify): code +348 lines / docs +40 lines → /simplify a1b2c3d..HEAD
#   「（simplify 後 n）」は印が有効なときだけ付く。上が --lang ja、下が --lang en。
#
# stdout (--mark。範囲が空でなければ、閾値によらず 1 行):
#   simplify 済みの範囲: 5 コミット → /code-review a1b2c3d..HEAD
#   Simplified range: 5 commits → /code-review a1b2c3d..HEAD
#   範囲は印を置き直す前のもの (simplify がかかった範囲 + その結果のコミット)。
#   simplify は品質の整理だけでバグを探さず、整理がバグを持ち込むこともあるので、
#   整理し終えた状態に code-review をかける。閾値は /simplify を促した時点で通っている。
#
# stdout (--reviewed。何も出さない):
#   code-review の修正は /simplify で整理した範囲への直しなので、数える範囲から外す。
#   数えると code-review の後に /simplify が促され、その整理がまた code-review を要する。
#
# 範囲:
#   起点は印 (refs/simplify/last) が有効なら印、無ければ未 push のコミットの手前。
#   印が無く、その手前から分かれたリモート追跡 ref があるとき (履歴を作り直して force push
#   する前) は、その ref の tree からも数え、コードの追加が少ない方を起点にする。作り直した
#   コミットも未 push に入るので、手前から数えると remote にある中身まで数え直す。
#   印は /simplify か /code-review の結果をコミットした HEAD に置く。
#   未 push は「どのリモート追跡 ref にも無い」で見る (git rev-list HEAD --not --remotes)。
#   upstream の有無では見ない。commit-amend.md の push 済み判定と同じ考え方。
#
# 印の掃除:
#   印が未 push のコミットの中に無ければ消す。リモートに届いた場合と、amend や rebase で
#   HEAD の祖先から外れた場合の両方がこれに当たる。副作用はこれだけ。
#
# 数え方:
#   git diff --numstat の追加の行だけ。削除は数えない — 消したコードは見直す対象にならず、
#   削除だけのコミットで /simplify を促すことになる。書き換えた行は追加として数える。
#   文書 (.md .org .txt .rst .adoc) は別に数え、バイナリとロックファイルは数えない。
#   残りは全部コード。
#
# 範囲に未 push のマージがあると、first-parent の起点からの diff になるため、
# マージで取り込んだ他人の変更まで数える。
#
# 終了ステータス:
#   0         数えた (出力が無いことも含む)。リモートが 1 つも無い repo では何も出さず、
#             --mark・--reviewed でも印を置かない (未 push が無いときも同じ)
#   2         使い方の誤り
#   それ以外  git の失敗 (リポジトリの外など)
set -eu

readonly MARK=refs/simplify/last

threshold=300
mode=count
lang=en
while (($# > 0)); do
  case "$1" in
    --lang)
      case "${2:-}" in
        ja | en) lang=$2 ;;
        *)
          echo "simplify-range.sh: --lang は ja か en: ${2:-}" >&2
          exit 2
          ;;
      esac
      shift
      ;;
    --mark) mode=mark ;;
    --reviewed) mode=reviewed ;;
    --threshold)
      if (($# < 2)) || [[ ! "$2" =~ ^[0-9]+$ ]]; then
        echo "simplify-range.sh: --threshold には 0 以上の整数を渡す: ${2:-}" >&2
        exit 2
      fi
      threshold=$((10#$2))
      shift
      ;;
    *)
      echo "simplify-range.sh: 不明な引数: $1" >&2
      exit 2
      ;;
  esac
  shift
done

git rev-parse --verify -q HEAD >/dev/null || exit 0
[[ -n "$(git remote)" ]] || exit 0

# bash 3.2 (macOS 標準) で動くように書く: mapfile と ${var,,} を使わず、空かもしれない配列は
# ${a[@]+"${a[@]}"} で展開する (3.2 は set -u の下で空の配列の展開を unbound variable で止める)
unpushed=()
while IFS= read -r c; do unpushed+=("$c"); done < <(git rev-list HEAD --not --remotes)

mark=$(git rev-parse --verify -q "$MARK^{commit}" || true)
if [[ -n "$mark" ]]; then
  valid=0
  for c in ${unpushed[@]+"${unpushed[@]}"}; do
    [[ "$c" == "$mark" ]] && { valid=1; break; }
  done
  if ((valid == 0)); then
    git update-ref -d "$MARK"
    mark=
  fi
fi

# 未 push が無いなら印も要らない (置いてもすぐ無効になる)
((${#unpushed[@]} > 0)) || exit 0

if [[ "$mode" == reviewed ]]; then
  git update-ref "$MARK" HEAD
  exit 0
fi

# 閾値 0 は「促さない」。数える前に抜ける (印の掃除は上で済んでいる)
[[ "$mode" != count ]] || ((threshold > 0)) || exit 0

is_lockfile() {
  case "${1##*/}" in
    package-lock.json | yarn.lock | pnpm-lock.yaml | bun.lockb | composer.lock | \
      Gemfile.lock | Cargo.lock | poetry.lock | uv.lock | go.sum) return 0 ;;
  esac
  return 1
}

count_lines() { # $1: 起点 (コミットか tree)。HEAD までの追加の行を code と doc に入れる
  local added _deleted path
  code=0
  doc=0
  # 拡張子は大文字小文字を問わない (README.MD も文書)。${path,,} は bash 4 からなので nocasematch
  shopt -s nocasematch
  # -z で読むこと。既定は空白や非 ASCII を含むパスをクォートし、末尾が " になって
  # 拡張子で振り分けられなくなる
  while IFS=$'\t' read -r -d '' added _deleted path; do
    [[ "$added" == - ]] && continue # バイナリ
    is_lockfile "$path" && continue
    case "$path" in
      *.md | *.org | *.txt | *.rst | *.adoc) doc=$((doc + added)) ;;
      *) code=$((code + added)) ;;
    esac
  done < <(git diff --numstat -z --no-renames "$1" HEAD)
  shopt -u nocasematch
}

if [[ -n "$mark" ]]; then
  base=$mark
  after=$(git rev-list --count "$mark..HEAD")
else
  oldest=$(git rev-list --first-parent HEAD --not --remotes | tail -n 1)
  if ! base=$(git rev-parse --verify -q "$oldest^"); then
    # 全履歴が未 push (一度も push していないブランチ)。空の tree と比べる
    base=$(git hash-object -t tree /dev/null)
  fi
fi

# 起点から分かれたリモート追跡 ref (作り直す前の履歴)。起点を含み、HEAD の祖先ではなく、
# HEAD との分岐点が起点そのものであるもの。別の時点から分かれた他人のブランチは入れない
diverged=()
if [[ -z "$mark" ]] && git cat-file -e "$base^{commit}" 2>/dev/null; then
  while read -r r; do
    [[ "$(git merge-base "$r" HEAD)" == "$base" ]] && diverged+=("$r")
  done < <(git for-each-ref --format='%(objectname)' --contains "$base" --no-merged HEAD refs/remotes | sort -u)
fi
counted=0
if ((${#diverged[@]} > 0)); then
  count_lines "$base"
  counted=1
  for r in "${diverged[@]}"; do
    best_code=$code
    best_doc=$doc
    count_lines "$r"
    if ((code < best_code)); then
      base=$r
    else
      code=$best_code
      doc=$best_doc
    fi
  done
fi

if [[ "$mode" == mark ]]; then
  n=${after:-${#unpushed[@]}}
  if ((n > 0)); then
    if [[ "$lang" == ja ]]; then
      printf 'simplify 済みの範囲: %d コミット → /code-review %s..HEAD\n' \
        "$n" "$(git rev-parse --short "$base")"
    else
      unit=commits
      ((n == 1)) && unit=commit
      printf 'Simplified range: %d %s → /code-review %s..HEAD\n' \
        "$n" "$unit" "$(git rev-parse --short "$base")"
    fi
  fi
  git update-ref "$MARK" HEAD
  exit 0
fi

[[ -z "$mark" ]] || ((after > 0)) || exit 0

((counted)) || count_lines "$base"

# 閾値 0 は「促さない」(リポジトリの指示)。0 >= 0 で毎回出ることにしない
((threshold > 0 && code >= threshold)) || exit 0

if [[ "$lang" == ja ]]; then
  count="未 push ${#unpushed[@]} コミット"
  # 変数の直後に全角の括弧が続くので ${} で囲む (macOS の bash 3.2 が変数名に含めることがある)
  [[ -n "$mark" ]] && count+="（simplify 後 ${after}）"
  printf '%s: コード +%d 行 / 文書 +%d 行 → /simplify %s..HEAD\n' \
    "$count" "$code" "$doc" "$(git rev-parse --short "$base")"
else
  count="${#unpushed[@]} unpushed commits"
  ((${#unpushed[@]} == 1)) && count="1 unpushed commit"
  [[ -n "$mark" ]] && count+=" (${after} after simplify)"
  printf '%s: code +%d lines / docs +%d lines → /simplify %s..HEAD\n' \
    "$count" "$code" "$doc" "$(git rev-parse --short "$base")"
fi
