#!/usr/bin/env bash
# edit-maintainings layer owned-only
#
# 覚書レイヤーの pre-commit フック。覚書レイヤーに、持ち物でないパスがコミットされないようにする。
#
# 公開側の .gitignore の否定パターン (!.env.example や、storage/*/.gitignore の !.gitignore など) は、
# 覚書レイヤーの info/exclude の `*` より優先される (作業ツリーの中の .gitignore は info/exclude より
# 強い)。そのため公開側の追跡ファイルが覚書レイヤーから未追跡に見えることがあり、git mt add . で
# まとめて足すと覚書レイヤーに入る。git には作業ツリーの .gitignore を読ませない設定が無く、
# exclude の側では防げないので、コミットの時点で止める。
#
# 持ち物の一覧は attach.sh が覚書レイヤーの git dir の info/owned に書く (公開側の info/exclude と
# 同じ形)。attach.sh が覚書レイヤーの hooks/pre-commit にこのファイルの写しを置く。
# 上の 2 行目は attach.sh が「自分の入れたフックか」を見分ける目印なので変えないこと。
#
# 終了ステータス:
#   0   持ち物だけ
#   1   持ち物でないパスがある (指摘を出す)・持ち物の一覧が無い
#
# **set -e を付けないこと。** grep・comm の「一致なし」で落ちる。
set -u

gd=$(git rev-parse --absolute-git-dir) || exit 1
top=$(git rev-parse --show-toplevel) || exit 1
cd "$top" || exit 1

# フックの写しが作業ツリーの版 (覚書レイヤーから pull したもの) と違ったら知らせる。
# 写しは pull しても入れ替わらない。止めはしない (古い写しでも網にはなる)
src="$top/.claude/skills/edit-maintainings/layer/layer-pre-commit.sh"
if [ -f "$src" ] && ! cmp -s "$0" "$src"; then
  echo "注意: 覚書レイヤーの pre-commit フックの写しが作業ツリーの版と違う。.claude/skills/edit-maintainings/layer/attach.sh --init . で入れ直すこと" >&2
fi

owned="$gd/info/owned"
if [ ! -f "$owned" ]; then
  echo "覚書レイヤーの持ち物の一覧が無い: $owned (.claude/skills/edit-maintainings/layer/attach.sh --init . で作り直す)" >&2
  exit 1
fi

# index にあるもののうち、持ち物の一覧に当たらないもの。一覧は実ファイルなので -X で読める
stray=$(LC_ALL=C comm -23 <(git ls-files -c | LC_ALL=C sort) \
                          <(git ls-files -c -i -X "$owned" | LC_ALL=C sort))
if [ -n "$stray" ]; then
  echo "覚書レイヤーに、持ち物でないファイルが入っている (git mt rm --cached <パス> で外す):" >&2
  printf '%s\n' "$stray" | sed 's/^/  /' >&2
  echo "公開側の .gitignore の否定パターンで、公開側のファイルが覚書レイヤーから見えていることがある。" >&2
  echo "git mt add . でまとめず、持ち物のパスを指定して足すこと。" >&2
  exit 1
fi
exit 0
