#!/usr/bin/env bash
#
# 公開 repo の作業ツリーに、覚書レイヤー (覚書だけを持つ別の git リポジトリ) を重ねる。
# edit-maintainings の「レイヤー構成」の土台を作る。
#
# usage:
#   attach.sh --init <公開 repo の作業ツリーのルート>
#       覚書レイヤーが無ければ空で作る (最初の 1 人。展開スクリプトが --layer のときに呼ぶ)。
#       別の作業ツリー (worktree) に覚書レイヤーがある repo では作らずに止める
#       (そこで空のものを作ると、チームの覚書と別のものになる)
#   attach.sh <公開 repo の作業ツリーのルート>
#       覚書 repo の clone の中にあるこのスクリプトを流す (チームメンバー・worktree)。
#       その clone の origin から覚書レイヤーを作り、作業ツリーに展開する。
#       clone は取り出し元に使うだけなので、終わったら消してよい
#   attach.sh --layer-dir <公開 repo の作業ツリーのルート>
#       この作業ツリーの覚書レイヤーの git dir の場所を出すだけ
#   attach.sh --repo-layered <公開 repo の作業ツリーのルート>
#       repo のどこかの作業ツリーに覚書レイヤーがあれば 0、無ければ 1 で終わるだけ
#   (この 2 つは展開スクリプトが構成の判定に使う。場所を知っているのは
#    このスクリプトだけにしておく)
#   --init と無印は、覚書レイヤーが既にあれば作り直さず、作業ツリーの位置・exclude・alias・
#   フックだけを揃え直す (このスクリプトやフックを更新した後と、git worktree move の後は
#   --init で流す)。
#
# 重ね方:
#   - 覚書レイヤーの git dir は <共通の git dir>/layers/maintainings.git (worktree では
#     <共通の git dir>/layers/worktrees/<worktree の名前>.git)。core.worktree で公開 repo と同じ
#     作業ツリーを指す。worktree の分を .git/worktrees/ の下に置かないのは、git worktree remove が
#     そこを消すため (公開側からは覚書が ignore されて見えるので、--force 無しで黙って消える)
#   - 持ち物の振り分けは互いの info/exclude。公開側は覚書レイヤーの持ち物を外し、
#     覚書レイヤーは自分の持ち物以外を外す (新しく書いた覚書だけが未追跡として出る)
#   - 公開側の .git/config に alias.mt を置く (git mt <コマンド> で覚書レイヤーを操作する)
#   - 公開側の pre-commit フックに隣の pre-commit.sh の写しを、覚書レイヤーの pre-commit フックに
#     隣の layer-pre-commit.sh の写しを入れる
#   公開側で追跡されるものには一切書かない。
#
# 終了ステータス:
#   0   重ねた / 揃え直した / 場所を出した / --repo-layered で覚書レイヤーがある
#       (警告が出ることはある)
#   1   公開側に持ち物や言及があるなどで中止した (作りかけの覚書レイヤーは消してから終わる) /
#       --repo-layered で覚書レイヤーが無い
#   64  引数の誤り
set -eu

usage() {
  echo "usage: $0 [--init | --layer-dir | --repo-layered] <公開 repo の作業ツリーのルート>" >&2
}

warn() {
  echo "注意: $*" >&2
}

mode=member
case "${1:-}" in
  --init)         mode=init; shift ;;
  --layer-dir)    mode=layer_dir; shift ;;
  --repo-layered) mode=repo_layered; shift ;;
esac
if [ $# -ne 1 ]; then
  usage
  exit 64
fi

here=$(cd "$(dirname "$0")" && pwd -P)
target=$1
if [ ! -d "$target" ]; then
  echo "ディレクトリではない: $target" >&2
  exit 64
fi
target=$(cd "$target" && pwd -P)
# ルート・git dir・共通の git dir を 1 回で取る。linked worktree では git dir
# (.git/worktrees/<名前>) と共通の git dir (.git) が分かれる。
# --path-format=absolute (git 2.31 以上) は使わない — 展開スクリプトが通常構成でも
# --layer-dir を呼ぶので、古い git で通常構成の展開まで止まる。
# --git-common-dir は相対で返ることがあるので、作業ツリーから解決して実体のパスに揃える
paths=$(git -C "$target" rev-parse --show-toplevel --absolute-git-dir --git-common-dir 2>/dev/null) || paths=""
if [ -z "$paths" ]; then
  echo "git の作業ツリーではない: $target" >&2
  exit 64
fi
toplevel=$(cd "$(printf '%s\n' "$paths" | sed -n 1p)" && pwd -P)
gitdir=$(cd "$(printf '%s\n' "$paths" | sed -n 2p)" && pwd -P)
common=$(cd "$target" && cd "$(printf '%s\n' "$paths" | sed -n 3p)" && pwd -P)
if [ "$toplevel" != "$target" ]; then
  echo "作業ツリーのルートではない: $target (ルートは $toplevel)" >&2
  exit 64
fi

# 覚書レイヤーの git dir の場所。alias.mt も同じ規則で引く (下の alias_val)
main_rel=layers/maintainings.git
wt_rel=layers/worktrees
if [ "$gitdir" = "$common" ]; then
  layer="$common/$main_rel"
else
  layer="$common/$wt_rel/${gitdir##*/}.git"
fi

repo_layered() { # repo のどこかの作業ツリーに覚書レイヤーがあるか
  local d
  [ -d "$common/$main_rel" ] && return 0
  for d in "$common/$wt_rel"/*.git; do
    [ -d "$d" ] && return 0
  done
  return 1
}

case "$mode" in
  layer_dir)
    printf '%s\n' "$layer"
    exit 0
    ;;
  repo_layered)
    if repo_layered; then exit 0; else exit 1; fi
    ;;
esac

lgit() {
  git -C "$target" --git-dir="$layer" "$@"
}

# ---- 持ち物 ------------------------------------------------------------------

# 覚書レイヤーの持ち物。公開側の info/exclude に書く形で持ち、覚書レイヤー側の exclude と
# 覚書レイヤーのフックが読む一覧 (info/owned) はここから作る。持ち物を変えるならここだけを直す。
# pre-commit.sh は一覧を持たない — どの持ち物もパスか中身に語 maintainings を含むので、
# 語だけで見られる (.rgignore と設計記録の README.md は中身に含む)。この性質は保つこと
owned='MAINTAININGS/
/.rgignore
/.claude/rules/maintainings.md
/.claude/skills/edit-maintainings/
/.claude/skills/MAINTAINING/edit-maintainings.md'
# 設計記録の置き場の README は、公開側が自分のスキル用に持っていることがある。
# 公開側が追跡していなければ覚書レイヤーの持ち物にする (同じパスを両方で持たない)
readme=.claude/skills/MAINTAINING/README.md
if ! git -C "$target" ls-files --error-unmatch "$readme" >/dev/null 2>&1; then
  owned="$owned
/$readme"
fi

# 公開側が持ち物を追跡していたら止める。同じパスを両方で持つことになり、公開の履歴にも
# 残っているので移しても隠せない (通常構成からこの構成への移行は扱わない)。
# 語 maintainings を含まない持ち物 (.rgignore) もあるので、pre-commit.sh の語の検査とは別に、
# 持ち物の一覧そのもので git に照合させる。
# パターンは -x で 1 つずつ渡す。-X <(…) は使えない — git は exclude ファイルをサイズの分だけ
# 読むので、パイプ (サイズ 0) だと空として扱い、黙って何も照合しない (実測)
x_args=()
while IFS= read -r p; do
  x_args+=(-x "$p")
done <<EOF
$owned
EOF
tracked=$(git -C "$target" ls-files -c -i "${x_args[@]}")
if [ -n "$tracked" ]; then
  echo "公開 repo が覚書レイヤーの持ち物を追跡しているので、重ねずに止める:" >&2
  printf '%s\n' "$tracked" | head -n 20 | sed 's/^/  /' >&2
  exit 1
fi
# 公開側の追跡ファイルに言及があれば、重ねても pre-commit が毎回止める
if ! (cd "$target" && "$here/pre-commit.sh" --worktree); then
  echo "公開 repo の追跡ファイルに覚書レイヤーの持ち物か言及があるので、重ねずに止める" >&2
  exit 1
fi

# ---- 覚書レイヤーを作る --------------------------------------------------------

if [ -d "$layer" ]; then
  fresh=0
  echo "覚書レイヤーは既にある: $layer (作業ツリーの位置・exclude・alias・フックだけ揃え直す)"
else
  fresh=1
  if [ "$mode" = init ] && repo_layered; then
    echo "この repo には、別の作業ツリーに覚書レイヤーが既にある。ここで空のものを作ると" >&2
    echo "チームの覚書と別のものになるので作らない。この作業ツリーには、覚書 repo の clone の中の" >&2
    echo "attach.sh を (--init 無しで) 流して重ねること" >&2
    exit 1
  fi
  if [ "$mode" = member ]; then
    src=$(git -C "$here" rev-parse --show-toplevel 2>/dev/null) || src=""
    # 覚書 repo の clone はこのスクリプト自身を追跡している。公開側の作業ツリーにある
    # 写し (公開側は追跡していない) から流されたら、取り出し元が無いので止める
    if [ -z "$src" ] ||
       ! git -C "$src" ls-files --error-unmatch .claude/skills/edit-maintainings/layer/attach.sh >/dev/null 2>&1; then
      echo "覚書 repo の clone の中にあるこのスクリプトを流すこと (覚書レイヤーを新しく作るなら --init)" >&2
      exit 64
    fi
    url=$(git -C "$src" remote get-url origin 2>/dev/null) || url=""
    if [ -z "$url" ]; then
      echo "覚書 repo の clone に origin が無い: $src" >&2
      exit 1
    fi
    case "$url" in
      /*|*:*) ;;
      # 手元のパスで clone したときは相対で入っている。取り出し元からの相対なので解決しておく
      *) url=$(cd "$src" && cd "$url" && pwd -P) ;;
    esac
    branch=$(git -C "$src" symbolic-ref -q --short HEAD) || branch=""
    if [ -z "$branch" ]; then
      echo "覚書 repo の clone が detached HEAD になっている: $src" >&2
      echo "取り込むブランチを checkout してから流すこと" >&2
      exit 1
    fi
  fi

  mkdir -p "$(dirname "$layer")"
  # 途中で止まったら作りかけを消す。最後まで進んだら外す。
  # checkout まで進んでいたら、展開した覚書のファイルも消す (衝突の検査で、元は無かったと
  # 確かめてある)。残すと、再実行が「同じパスが既にある」で止まる。
  # 空になった layers/ も消す (残ると --repo-layered の判定には効かないが、紛らわしい)
  rollback() {
    lgit ls-files -z 2>/dev/null | (cd "$target" && xargs -0 rm -f --) || true
    rm -rf "$layer" || true
    rmdir "$common/$wt_rel" "$common/layers" 2>/dev/null || true
    echo "作りかけの覚書レイヤーを消した: $layer" >&2
  }
  trap rollback EXIT
  git --git-dir="$layer" init -q
  lgit config core.bare false
fi

# 作業ツリーの位置は、既にある覚書レイヤーでも毎回入れ直す (git worktree move の後に
# --init で流せば直る。同じ名前で作り直した worktree が古い覚書レイヤーを引き継いだときも)
if [ "$gitdir" = "$target/.git" ]; then
  # <ルート>/.git/layers/maintainings.git から見た作業ツリー。相対なら clone ごと動かせる
  lgit config core.worktree ../../..
else
  # git dir が <ルート>/.git でない (linked worktree・submodule・--separate-git-dir) と、
  # 作業ツリーとの位置関係は決まらない。git 自身もこの場合は位置を絶対パスで持つので、それに倣う
  lgit config core.worktree "$target"
fi

# ---- 振り分け ------------------------------------------------------------------

# 覚書レイヤーからは自分の持ち物だけが見えるようにする。`!*/` で全ディレクトリを辿らせて
# おくと、どの深さに MAINTAININGS/ を新設しても未追跡として出る。
# ただし公開側の .gitignore の否定パターンはこれより強く、公開側のファイルが見えることがある
# (下の「確かめる」で知らせ、覚書レイヤーのフックがコミットを止める)
mkdir -p "$layer/info"
{
  echo '# 覚書レイヤーの持ち物以外を外す (attach.sh が持ち物の一覧から書く)'
  echo '*'
  echo '!*/'
  printf '%s\n' "$owned" | while IFS= read -r p; do
    case "$p" in
      /*/) printf '!%s**\n' "$p" ;;    # ルートからのディレクトリ: 中身を全部
      */)  printf '!**/%s**\n' "$p" ;; # 名前だけのディレクトリ: どの深さでも
      *)   printf '!%s\n' "$p" ;;
    esac
  done
} > "$layer/info/exclude"
# 覚書レイヤーのフックが読む持ち物の一覧 (公開側の info/exclude と同じ形)
printf '%s\n' "$owned" > "$layer/info/owned"

if [ "$fresh" = 1 ] && [ "$mode" = member ]; then
  lgit remote add origin "$url"
  lgit fetch -q origin
  if ! lgit rev-parse -q --verify "origin/$branch" >/dev/null; then
    echo "覚書 repo に $branch ブランチが無い: $url" >&2
    exit 1
  fi
  # 公開側の作業ツリーに同じパスがあると、どちらの持ち物か決められないので止める。
  # checkout は覚書レイヤーが ignore するパスを黙って上書きするので、ここが唯一の網になる。
  # -z で読むのは、非 ASCII のパスが引用符付きで出て、照合から漏れるのを防ぐため
  collide=$(lgit ls-tree -r -z --name-only "origin/$branch" |
    while IFS= read -r -d '' f; do
      if [ -e "$target/$f" ] || [ -L "$target/$f" ]; then
        printf '%s\n' "$f"
      fi
    done)
  if [ -n "$collide" ]; then
    echo "公開側の作業ツリーに、覚書レイヤーと同じパスが既にある (何も変えずに止める):" >&2
    printf '%s\n' "$collide" | head -n 20 | sed 's/^/  /' >&2
    exit 1
  fi
  lgit checkout -q -b "$branch" "origin/$branch"
fi

ensure_line() { # $1: ファイル, $2: 行。無ければ足す
  touch "$1"
  # 末尾に改行が無いと、足した行が既存の最終行とつながる
  if [ -s "$1" ] && [ -n "$(tail -c 1 "$1")" ]; then
    echo >> "$1"
  fi
  grep -qxF -- "$2" "$1" || printf '%s\n' "$2" >> "$1"
}

pub_ex="$common/info/exclude"
mkdir -p "$common/info"
ensure_line "$pub_ex" '# edit-maintainings: 覚書レイヤーの持ち物 (attach.sh が書く)'
printf '%s\n' "$owned" | while IFS= read -r p; do
  ensure_line "$pub_ex" "$p"
done

# info/exclude で外した覚書は rg にも検索されなくなる。agent は rg で当たった節を読むので、
# rg にだけ戻す (.ignore でなく .rgignore なのは、公開側が .ignore を持っていることがあるため)。
# 覚書レイヤーの持ち物なので、新しく作るときだけ書く (メンバーは覚書レイヤーから受け取る)
if [ "$mode" = init ]; then
  ensure_line "$target/.rgignore" '!MAINTAININGS/'
  ensure_line "$target/.rgignore" '!/.claude/rules/maintainings.md'
fi

# ---- alias -------------------------------------------------------------------

# 実行時に git dir を引き、上の layer と同じ規則で覚書レイヤーの場所を決める
# (worktree ではその worktree の覚書レイヤーを指す)。`!` の alias はルートで実行されるので、
# 呼んだサブディレクトリ (GIT_PREFIX) へ戻ってから渡す — 戻らないと
# `git mt add <相対パス>` がルートからのパスとして解決される。alias は sh で動くので POSIX の範囲で書く
# shellcheck disable=SC2016 # $(…) と $@ は alias の実行時に展開させるので、ここでは展開しない
alias_val='!f() { g=$(cd "$(git rev-parse --absolute-git-dir)" && pwd -P) && c=$(cd "$(git rev-parse --git-common-dir)" && pwd -P) && if [ "$g" = "$c" ]; then d="$c/'"$main_rel"'"; else d="$c/'"$wt_rel"'/${g##*/}.git"; fi && cd "${GIT_PREFIX:-.}" && git --git-dir="$d" "$@"; }; f'
cur=$(git -C "$target" config --get alias.mt || true)
case "$cur" in
  "$alias_val") ;;
  # 空か、このスクリプトが前に入れたもの (覚書レイヤーの場所を指す) なら入れ直す
  ''|*"$main_rel"*) git -C "$target" config alias.mt "$alias_val" ;;
  *) warn "alias.mt が別の値で設定済みなので触らなかった ($cur)。覚書レイヤーは git --git-dir=$layer で操作する" ;;
esac

# ---- フック --------------------------------------------------------------------

install_hook() { # $1: 写すもの, $2: 置き先, $3: 目印 (写すものの 2 行目), $4: その repo の core.hooksPath
  if [ -n "$4" ]; then
    warn "core.hooksPath ($4) が設定されているので $2 を入れなかった。そこのフックから $(basename "$1") を呼ぶこと"
  elif [ -e "$2" ] && ! sed -n 2p "$2" | grep -qxF "$3"; then
    warn "別のフックがあるので入れなかった ($2)。そこから $(basename "$1") を呼ぶこと"
  else
    mkdir -p "$(dirname "$2")"
    cp "$1" "$2"
    chmod +x "$2"
  fi
}
install_hook "$here/pre-commit.sh" "$common/hooks/pre-commit" \
  '# edit-maintainings layer pre-commit' "$(git -C "$target" config --get core.hooksPath || true)"
install_hook "$here/layer-pre-commit.sh" "$layer/hooks/pre-commit" \
  '# edit-maintainings layer owned-only' "$(lgit config --get core.hooksPath || true)"

# ---- 確かめる ------------------------------------------------------------------

# 公開側の .gitignore は覚書レイヤーにも効く。持ち物まで外していると git mt add が黙って足さない
ignored=$(lgit check-ignore --no-index MAINTAININGS/README.md .rgignore \
            .claude/rules/maintainings.md .claude/skills/edit-maintainings/SKILL.md || true)
if [ -n "$ignored" ]; then
  warn "公開側の .gitignore が覚書レイヤーの持ち物を外している。足すときは git mt add -f が要る:"
  printf '%s\n' "$ignored" | sed 's/^/  /' >&2
fi
# 公開側の .gitignore の否定パターンで、公開側の追跡ファイルが覚書レイヤーから未追跡に見えている
visible=$(LC_ALL=C comm -12 <(git -C "$target" ls-files -c | LC_ALL=C sort) \
                            <(lgit ls-files -o --exclude-standard | LC_ALL=C sort))
if [ -n "$visible" ]; then
  warn "公開側の .gitignore の否定パターンで、公開側のファイルが覚書レイヤーから未追跡に見えている"
  warn "(git mt status に出る)。git mt add . でまとめて足さないこと (覚書レイヤーのフックが止める):"
  printf '%s\n' "$visible" | head -n 20 | sed 's/^/  /' >&2
  # 覚書レイヤーの info/exclude では消せない (作業ツリーの .gitignore の方が強い)。
  # 追跡済みのファイルは ignore されないので、公開側で否定の行を消しても追跡は続く (実測)
  warn "覚書レイヤーの側では消せない。否定パターンがこの追跡済みのファイルを戻すためだけにあるなら、"
  warn "公開側でその行を消すと出なくなる (追跡は続く)。公開側のコミットになり、取り込んだ資産の文書が"
  warn "その行を求めていることもあるので、消すかは利用者に聞くこと"
fi
# 覚書レイヤーの持ち物が公開側から未追跡として見えていたら、公開側の exclude が効いていない
leak=$(LC_ALL=C comm -12 <(git -C "$target" ls-files -o --exclude-standard | LC_ALL=C sort) \
                         <(lgit ls-files -c -o --exclude-standard | LC_ALL=C sort))
if [ -n "$leak" ]; then
  warn "公開側の git status に覚書レイヤーの持ち物が出ている:"
  printf '%s\n' "$leak" | head -n 20 | sed 's/^/  /' >&2
fi
# 覚書レイヤーにあって作業ツリーに無いもの (同じ名前で作り直した worktree が古い覚書レイヤーを
# 引き継いだときなど)。消したのか戻すべきなのかはこのスクリプトには決められないので、知らせるだけ
if [ "$fresh" = 0 ]; then
  missing=$(lgit ls-files -d)
  if [ -n "$missing" ]; then
    warn "覚書レイヤーにあって作業ツリーに無いファイルがある。戻すなら git mt checkout -- <パス>:"
    printf '%s\n' "$missing" | head -n 20 | sed 's/^/  /' >&2
  fi
fi

trap - EXIT
if [ "$fresh" = 1 ] && [ "$mode" = init ]; then
  echo "覚書レイヤーを作った: $layer"
elif [ "$fresh" = 1 ]; then
  echo "覚書レイヤーを重ねた: $layer (origin: $url / ブランチ: $branch)"
  echo "取り出し元の clone ($src) は消してよい"
fi
echo "覚書レイヤーは git mt <コマンド> で操作する (例: git mt status)"
