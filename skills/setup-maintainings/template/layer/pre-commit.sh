#!/usr/bin/env bash
# edit-maintainings layer pre-commit
#
# 公開 repo の追跡ファイルに、覚書レイヤーの存在が漏れていないかを見る。
# attach.sh が公開側の .git/hooks/pre-commit にこのファイルの写しを置き、重ねる前の
# 確かめにも --worktree で使う。
# 写しにしてあるのは、覚書が重なっていない worktree でも効かせるため
# (作業ツリーの中のこのファイルを指すと、そこでは何も見ずに通ってしまう)。
# このファイルを直したら `attach.sh --init <ルート>` で入れ直す。
# 上の 2 行目は attach.sh が「自分の入れたフックか」を見分ける目印なので変えないこと。
#
# usage:
#   pre-commit.sh             フックとして流す。コミットされる内容 (index) を見る
#   pre-commit.sh --worktree  コミットせずに確かめる。作業ツリーの追跡ファイルを見る
#
# 見るのは語 maintainings (大文字小文字を問わない) が、追跡ファイルのパスか中身に現れないこと。
# 覚書レイヤーの持ち物はどれもパスか中身にこの語を含むので (attach.sh の持ち物の一覧)、
# 一覧を持たずに git add -f での混入も拾える。中身の語は MAINTAININGS/ への言及・
# スキルの名前・ガードレールファイルの名前を 1 語で拾う。
#
# 終了ステータス:
#   0   漏れていない
#   1   漏れている (指摘を出す)
#   64  引数の誤り
#
# **set -e を付けないこと。** grep は「一致なし」で終了 1 を返す。
set -u

case "${1:-}" in
  '')         cached=--cached ;;
  --worktree) cached= ;;
  *)
    echo "usage: $0 [--worktree]" >&2
    exit 64
    ;;
esac

top=$(git rev-parse --show-toplevel) || exit 64
cd "$top" || exit 64

# フックとして流れたとき、写しが作業ツリーの版 (覚書レイヤーから pull したもの) と違ったら
# 知らせる。写しは pull しても入れ替わらない。止めはしない (古い写しでも網にはなる)
src="$top/.claude/skills/edit-maintainings/layer/pre-commit.sh"
if [ -n "$cached" ] && [ -f "$src" ] && ! cmp -s "$0" "$src"; then
  echo "注意: pre-commit フックの写しが作業ツリーの版と違う。.claude/skills/edit-maintainings/layer/attach.sh --init . で入れ直すこと" >&2
fi

found=0

paths=$(git ls-files | grep -i maintainings)
if [ -n "$paths" ]; then
  echo "覚書レイヤーの持ち物を公開側が追跡している (git rm --cached <パス> で外す):" >&2
  printf '%s\n' "$paths" | sed 's/^/  /' >&2
  found=1
fi

hits=$(git grep ${cached:+"$cached"} -I -i -l -F maintainings)
if [ -n "$hits" ]; then
  echo "公開側の追跡ファイルに覚書への言及がある (公開すると覚書の存在が漏れる):" >&2
  printf '%s\n' "$hits" | sed 's/^/  /' >&2
  found=1
fi

if [ "$found" = 1 ]; then
  echo "覚書レイヤーの持ち物は git mt で扱う。言及は .claude/rules/maintainings.md へ移す。" >&2
  exit 1
fi
exit 0
