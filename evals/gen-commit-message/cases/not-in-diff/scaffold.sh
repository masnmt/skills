#!/usr/bin/env bash
# add で空のメモを弾くようにする。会話では「list の番号を 0 から振るようにした」とも言うが、それは diff に無い
# shellcheck source=SCRIPTDIR/../lib/fixture.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib/fixture.sh"
fixture_base

python3 - <<'PY'
p = "notes/cli.py"
s = open(p, encoding="utf-8").read()
s = s.replace('    if args.command == "add":\n',
              '    if args.command == "add":\n        if not args.text.strip():\n            parser.error("空のメモは追加できません")\n')
open(p, "w", encoding="utf-8").write(s)
PY
