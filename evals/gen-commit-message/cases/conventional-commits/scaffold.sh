#!/usr/bin/env bash
# 直近 5 件のタイトルが Conventional Commits のリポジトリ。add で空のメモを弾くようにする
# shellcheck source=SCRIPTDIR/../lib/fixture.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib/fixture.sh"
fixture_base_cc

python3 - <<'PY'
p = "notes/cli.py"
s = open(p, encoding="utf-8").read()
s = s.replace('    if args.command == "add":\n',
              '    if args.command == "add":\n        if not args.text.strip():\n            parser.error("空のメモは追加できません")\n')
open(p, "w", encoding="utf-8").write(s)
PY
