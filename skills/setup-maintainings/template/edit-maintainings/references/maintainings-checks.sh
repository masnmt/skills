#!/usr/bin/env bash
# MAINTAININGS/ の機械検査。edit-maintainings の Step 3 から呼ばれる。
#
# 使い方:
#   maintainings-checks.sh <MAINTAININGSディレクトリ> [<ディレクトリ> ...]
#
# 検査 (指摘があるときだけ出す):
#   1. README.md の一覧と実ファイルの突き合わせ (載っているのに無い / あるのに載っていない)
#   2. リンク形式の参照 `](file.md)` の切れ
#   3. 引用参照 `](file.md) の「引用」` の切れ (ファイルが無い / 引用した文字列が無い)。
#      英語で書く覚書の形 `](file.md), "引用"` も同じに見る
#   4. アンカー形式のリンク `](file.md#…)` (規約外。切れても 2 と 3 のどちらにも掛からない)
#      2〜4 はコードの中 (コードフェンスと、`](` を含むコードスパン) を見ない。書式の説明や例で、参照ではない
#   5. 「まだ決まっていないこと」(英語では「Not yet decided」) の後に別の節が続いていないか
#   6. 300 行以上のファイルの行数 (合否ではなく報告。畳む候補 — step2 の「畳む規則」)
#   7. リポジトリ直下の CLAUDE.md が 100 行以上のときの行数 (合否ではなく報告。
#      毎セッション文脈に載る恒久的な税で、規則が増えるほど 1 つ 1 つの効き目も薄まる)
#   8. ガードレールファイルからのポインタの切れ (ファイルが無い / 引用した文字列が無い)。
#      見るのは、あるものの全部 — 隣の CLAUDE.md (MAINTAININGS の親ディレクトリにあるもの)
#      からの `MAINTAININGS/file.md` の「引用」と、リポジトリ直下の .claude/rules/*.md からの
#      `<ルートからの道筋>/MAINTAININGS/file.md` の「引用」。どちらも Claude Code が指示として
#      読む場所で、構成は判定しない。英語の形 `MAINTAININGS/file.md`, "引用" も同じに見る
#
# 書式の言語は判定せず、いつも両方の形を見る。片方だけにすると、もう片方で書いた参照は
# 切れていても何も出ず、検査が通ったのと見分けが付かない。
#
# 出力はディレクトリごとに `=== <dir> ===` を先に出し、指摘があるときだけ下に続ける。
# `=== ` が 1 つも無ければ検査が走っていない (md-checks.sh と同じ規約)。
# 検査 7 だけは引数のディレクトリではなくリポジトリを見るので、最後に
# `=== <ルート>/CLAUDE.md ===` のブロックが付く (git の外・CLAUDE.md が無ければ出ない)。
#
# 名指しのディレクトリしか見ないので rg は使わない (.gitignore の配慮が要らず、
# grep で足りる。チームの環境に rg が無くても動く)。
#
# 終了ステータス:
#   0   実行した (指摘の有無に関わらず)
#   64  引数が無い、またはディレクトリでない
#
# **set -e を付けないこと。** grep は「一致なし」で終了 1 を返すので、指摘の無い
# ファイルに当たった時点で落ち、正常に流し終えた場合と見分けが付かない
# (md-checks.sh と同じ判断)。
set -u

if [ "$#" -eq 0 ]; then
  echo "使い方: maintainings-checks.sh <MAINTAININGSディレクトリ> [<ディレクトリ> ...]" >&2
  exit 64
fi

for dir in "$@"; do
  if [ ! -d "$dir" ]; then
    echo "ディレクトリではない: $dir" >&2
    exit 64
  fi
done

# 見出しの引用は「ファイル名 + 「見出し」」の形。パターンに多バイト文字を使うので
# ロケールが C だと化ける環境がある。UTF-8 に固定する。名前は処理系で違う
# (glibc は C.UTF-8、macOS には無く en_US.UTF-8 など) ので、使える名前を探す。
# どれも無ければ現状のロケールのまま進める
for loc in C.UTF-8 C.utf8 en_US.UTF-8; do
  if locale -a 2>/dev/null | grep -qixF "$loc"; then
    export LC_ALL="$loc"
    break
  fi
done

print_findings() { # $1: 見出し, stdin: 指摘の行 (空なら何も出さない)
  local label="$1" body
  body=$(cat)
  if [ -n "$body" ]; then
    printf '%s\n' "$label"
    printf '%s\n' "$body" | sed 's/^/  /'
  fi
}

check_listing() { # $1: dir。README の一覧 (最初のコードフェンス) と実ファイルを突き合わせる
  local dir="$1" listed actual f
  listed=$(awk '/^```/ { n++; next } n == 1 { print $1 }' "$dir/README.md" \
    | grep -E '\.md$' | grep -v '^README\.md$' | sort -u)
  # find の -printf は GNU 拡張で、macOS (BSD find) に無い。glob で列挙する
  actual=$(for f in "$dir"/*.md; do
             [ -f "$f" ] || continue
             f=$(basename "$f")
             if [ "$f" != README.md ]; then printf '%s\n' "$f"; fi
           done | sort)

  comm -23 <(printf '%s\n' "$listed") <(printf '%s\n' "$actual") | sed '/^$/d' \
    | print_findings 'README の一覧にあるが実在しないファイル'
  comm -13 <(printf '%s\n' "$listed") <(printf '%s\n' "$actual") | sed '/^$/d' \
    | print_findings '実在するが README の一覧に無いファイル'
}

code_free() { # $1: file。検査 2〜4 が読む本文 (コードの中を外したもの) を出す
  # コードの中のリンクの形は書式の説明や例で、参照ではない。拾うと、立ち上げたばかりの
  # README.md の「リンクの形 (`[<領域>.md](<領域>.md)`) で書く」が切れたリンクとして出る (実測)。
  # 外すのはコードフェンスの中の行と、`](` を含むコードスパンだけ。引用した見出しに
  # コードスパンが入っていることがあり (「`--force` の扱い」など)、スパンを全部外すと
  # 引用の照合が崩れる。スパンの対は CommonMark と同じく、開きと同じ数のバッククォートの
  # 並びで閉じる (`` `a` `` のような入れ子があり、正規表現 1 つでは対を取り違える)
  awk '
    function strip(s,    out, run, after, tail, body, closed) {
      out = ""
      while (match(s, /`+/)) {
        out = out substr(s, 1, RSTART - 1)
        run = substr(s, RSTART, RLENGTH)
        after = substr(s, RSTART + RLENGTH)
        tail = after; body = ""; closed = 0
        while (match(tail, /`+/)) {
          if (RLENGTH == length(run)) {
            body = body substr(tail, 1, RSTART - 1)
            tail = substr(tail, RSTART + RLENGTH)
            closed = 1
            break
          }
          body = body substr(tail, 1, RSTART + RLENGTH - 1)
          tail = substr(tail, RSTART + RLENGTH)
        }
        if (!closed) { out = out run; s = after; continue }
        if (index(body, "](") == 0) out = out run body run
        s = tail
      }
      return out s
    }
    /^[ \t]*```/ { fence = !fence; next }
    !fence { print strip($0) }
  ' "$1"
}

check_links() { # $1: dir, $2: file。`](file.md)` のリンク先が実在するか
  local dir="$1" f="$2" base link
  base=$(basename "$f")
  code_free "$f" | grep -oE '\]\([^)#]+\.md' | sed 's/^](//' | sort -u \
    | while IFS= read -r link; do
        case "$link" in *://*) continue ;; esac
        if [ ! -e "$dir/$link" ]; then
          printf '%s: ](%s)\n' "$base" "$link"
        fi
      done
}

unquote() { # $1: 参照の引用の部分 (` の「…」` か `, "…"`)。照合する文字列を出す
  local q
  case "$1" in
    ', "'*)
      q=${1#', "'}
      printf '%s' "${q%\"}"
      ;;
    *)
      # 引用の中の引用は『』に変わる規約なので「」へ戻す
      q=${1#*「}
      printf '%s' "${q%」}" | sed 's/『/「/g; s/』/」/g'
      ;;
  esac
}

has_quote() { # $1: 指す先のファイル, $2: 参照の引用の部分。引用した文字列があるか
  # 同じ引用を持つリンクの参照は、先に消してから探す。自分のファイルを指す参照は、
  # 見出しが無くなっていても、引用した文字列が参照の行そのものに当たって通ってしまう
  QUOTE=".md)$2" awk '
    BEGIN { q = ENVIRON["QUOTE"] }
    { while ((i = index($0, q)) > 0) $0 = substr($0, 1, i - 1) substr($0, i + length(q)); print }
  ' "$1" | grep -F -- "$(unquote "$2")" > /dev/null
}

check_quotes() { # $1: dir, $2: file。`](file.md) の「引用」` の引用が指す先のファイルにあるか
  local dir="$1" f="$2" base ref target
  base=$(basename "$f")
  # 見出しだけに限定しない。宿題の項目や本文の一節を引用する実例があり (実測)、
  # 守りたい不変条件は「引用した文字列が指す先で rg に当たること」の方
  code_free "$f" | grep -oE '\]\([^)#]+\.md\)( の「[^」]+」|, "[^"]+")' | sort -u \
    | while IFS= read -r ref; do
        target=${ref#*](}
        target=${target%%)*}
        if [ ! -f "$dir/$target" ]; then
          printf '%s: %s (ファイルが無い)\n' "$base" "$ref"
        elif ! has_quote "$dir/$target" "${ref#*)}"; then
          printf '%s: %s (引用した文字列が指す先に無い)\n' "$base" "$ref"
        fi
      done
}

check_anchors() { # $1: file。アンカー形式 `](file.md#…)` は規約外
  local f="$1" base
  base=$(basename "$f")
  # 見出しへの参照は「リンク + 見出し名の引用」で書く規約。アンカーは日本語見出しで
  # 処理系ごとに揺れる上、`[^)#]` で除外されて検査 2 にも 3 にも掛からず素通りする。
  # 照合できない形式を許すとそこだけ網の外になるので、形式自体を指摘する
  code_free "$f" | grep -oE '\]\([^)]*\.md#[^)]*\)' | sort -u \
    | while IFS= read -r link; do
        printf '%s: %s\n' "$base" "$link"
      done
}

check_size() { # $1: dir。行数の多いファイルの報告。合否ではない (畳む候補の引き金)
  # 閾値の 300 は決めの問題。1 文 1 行の規約なので行数はほぼ文の数にあたる
  local dir="$1" f n
  for f in "$dir"/*.md; do
    [ -f "$f" ] || continue
    n=$(wc -l < "$f")
    if [ "$n" -ge 300 ]; then
      printf '%s: %d 行\n' "$(basename "$f")" "$n"
    fi
  done
}

check_pointers() { # $1: dir, $2: ガードレールファイル, $3: そこから見た dir の道筋, $4: 表示名
  # ガードレールファイルから指す <道筋>/file.md と「引用」。書式は references/layout.md の
  # 「ガードレールファイル」。バッククォートで囲む形 (`MAINTAININGS/db.md` の「…」) と
  # リンクの形 ([…](MAINTAININGS/db.md) の「…」) のどちらも拾う (英語の形も同じ)。
  # 引用の無いファイルだけの参照もファイルの有無は見る。
  # 直前がパスの文字なら別の場所の MAINTAININGS (../other/MAINTAININGS/ や、ルートの
  # ガードレールファイルから見た apps/web/MAINTAININGS/ など) なので除く。
  local dir="$1" guard="$2" prefix="$3" name="$4" re hit lineno ref target rest
  [ -f "$guard" ] || return 0
  # 道筋は正規表現に埋めるので、ディレクトリ名に現れうるメタ文字を逃がす
  re=$(printf '%s' "$prefix" | sed 's/[][\.*^$+?(){}|]/\\&/g')
  grep -noE "(^|[^A-Za-z0-9_./-])$re/[A-Za-z0-9_.-]+\\.md(\`?\\)?( の「[^」]+」|, \"[^\"]+\"))?" "$guard" \
    | while IFS= read -r hit; do
        lineno=${hit%%:*}
        ref=${hit#*:}
        ref=${ref#"${ref%%"$prefix"/*}"}
        target=${ref#"$prefix"/}
        rest=${target#*.md}
        target=${target%"$rest"}
        if [ ! -f "$dir/$target" ]; then
          printf '%s:%s: %s (ファイルが無い)\n' "$name" "$lineno" "$ref"
          continue
        fi
        [ -n "$rest" ] || continue
        rest=${rest#\`}
        rest=${rest#)}
        if ! has_quote "$dir/$target" "$rest"; then
          printf '%s:%s: %s (引用した文字列が指す先に無い)\n' "$name" "$lineno" "$ref"
        fi
      done
}

check_rules_pointers() { # $1: dir。リポジトリ直下の .claude/rules/*.md から
  # ルートとそこからの道筋は、引数の dir から git に引かせる (検査 7 と違い、呼んだ場所では
  # なく対象の repo を見る)。git の外・dir がルートそのもの・rules が無いなら黙って飛ばす
  local dir="$1" out root rel f
  out=$(git -C "$dir" rev-parse --show-toplevel --show-prefix 2>/dev/null) || return 0
  # 道筋が空 (dir がルート) なら 2 行目ごと落ちる
  case "$out" in *$'\n'*) ;; *) return 0 ;; esac
  root=${out%%$'\n'*}
  rel=${out#*$'\n'}
  rel=${rel%/}
  for f in "$root"/.claude/rules/*.md; do
    [ -f "$f" ] || continue
    check_pointers "$dir" "$f" "$rel" ".claude/rules/$(basename "$f")"
  done
}

check_pending_last() { # $1: file。「まだ決まっていないこと」(Not yet decided) が最後の節か
  local f="$1" last
  grep -qE '^## (まだ決まっていないこと|Not yet decided)' "$f" || return 0
  last=$(grep '^## ' "$f" | tail -1 | sed 's/[[:space:]]*$//')
  case "$last" in
    '## まだ決まっていないこと' | '## Not yet decided') ;;
    *) printf '%s (最後の節は「%s」)\n' "$(basename "$f")" "${last#\#\# }" ;;
  esac
}

for dir in "$@"; do
  dir=${dir%/}
  printf '=== %s ===\n' "$dir"

  if [ ! -f "$dir/README.md" ]; then
    echo 'README.md が無い (一覧の突き合わせができない)'
  else
    check_listing "$dir"
  fi

  for f in "$dir"/*.md; do
    check_links "$dir" "$f"
  done | print_findings '切れたリンク'

  for f in "$dir"/*.md; do
    check_quotes "$dir" "$f"
  done | print_findings '切れた引用参照'

  for f in "$dir"/*.md; do
    check_anchors "$f"
  done | print_findings 'アンカー形式のリンク (規約外。「リンク + 見出し名の引用」に直す)'

  for f in "$dir"/*.md; do
    check_pending_last "$f"
  done | print_findings '「まだ決まっていないこと」(Not yet decided) の後に別の節がある'

  check_pointers "$dir" "$(dirname "$dir")/CLAUDE.md" MAINTAININGS CLAUDE.md \
    | print_findings '隣の CLAUDE.md からの切れたポインタ'
  check_rules_pointers "$dir" | print_findings '.claude/rules/ からの切れたポインタ'

  check_size "$dir" | print_findings '300 行以上のファイル (畳む候補の報告。合否ではない)'
done

# 検査 7: CLAUDE.md の肥大の報告。どの MAINTAININGS ディレクトリからも位置を決められない
# ので、git のルートで見る。git が無い・リポジトリの外なら黙って飛ばす (他の検査は
# git に依存しないので、ここが飛んでも検査全体は成立する)。
# 閾値の 100 は決めの問題。CLAUDE.md は散文で折り返すので、行数は量の粗い代理でしかない
root=$(git rev-parse --show-toplevel 2>/dev/null || true)
if [ -n "$root" ] && [ -f "$root/CLAUDE.md" ]; then
  printf '=== %s ===\n' "$root/CLAUDE.md"
  n=$(wc -l < "$root/CLAUDE.md")
  if [ "$n" -ge 100 ]; then
    printf '%d 行\n' "$n" \
      | print_findings '100 行以上 (畳む候補の報告。合否ではない。規則でないものの行き先は step1 の関門)'
  fi
fi
