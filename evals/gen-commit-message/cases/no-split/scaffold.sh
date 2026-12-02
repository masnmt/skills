#!/usr/bin/env bash
# 1 つの機能 (delete サブコマンド) の変更を、3 つのファイルにまたがって置く
# shellcheck source=SCRIPTDIR/../lib/fixture.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib/fixture.sh"
fixture_base

cat >> notes/store.py <<'EOF'


def delete(index, path=DEFAULT_PATH):
    notes = load(path)
    removed = notes.pop(index - 1)
    save(notes, path)
    return removed
EOF

python3 - <<'PY'
import re
p = "notes/cli.py"
s = open(p, encoding="utf-8").read()
s = s.replace('    sub.add_parser("list")\n',
              '    sub.add_parser("list")\n    delete = sub.add_parser("delete")\n    delete.add_argument("number", type=int)\n')
s += '    elif args.command == "delete":\n        print(f"消しました: {store.delete(args.number)}")\n'
open(p, "w", encoding="utf-8").write(s)
PY

python3 - <<'PY'
p = "README.md"
s = open(p, encoding="utf-8").read()
s = s.replace('python -m notes list\n', 'python -m notes list\npython -m notes delete 2   # 2 番目のメモを消す\n')
open(p, "w", encoding="utf-8").write(s)
PY
