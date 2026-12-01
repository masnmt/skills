#!/usr/bin/env bash
# 直前のコミット (未 push) で足した delete に、番号が 1 つずれる不具合がある。作業ツリーでそれを直す
# shellcheck source=SCRIPTDIR/../lib/fixture.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib/fixture.sh"
fixture_base

cat >> notes/store.py <<'EOF'


def delete(index, path=DEFAULT_PATH):
    notes = load(path)
    removed = notes.pop(index)
    save(notes, path)
    return removed
EOF
python3 - <<'PY'
p = "notes/cli.py"
s = open(p, encoding="utf-8").read()
s = s.replace('    sub.add_parser("list")\n',
              '    sub.add_parser("list")\n    delete = sub.add_parser("delete")\n    delete.add_argument("number", type=int)\n')
s += '    elif args.command == "delete":\n        print(f"消しました: {store.delete(args.number)}")\n'
open(p, "w", encoding="utf-8").write(s)
PY
fixture_commit feat 'delete のサブコマンドでメモを消せるようにした' '- list に出る番号を指定して消すようにした'

sed 's/    removed = notes.pop(index)$/    removed = notes.pop(index - 1)/' notes/store.py > notes/store.py.new && mv notes/store.py.new notes/store.py
