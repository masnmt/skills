#!/usr/bin/env bash
# 保存を、一時ファイルに書いてから置き換える形にする (途中で落ちてもファイルが壊れない)
# shellcheck source=SCRIPTDIR/../lib/fixture.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib/fixture.sh"
fixture_base

python3 - <<'PY'
p = "notes/store.py"
s = open(p, encoding="utf-8").read()
s = s.replace('import json\n', 'import json\nimport os\nimport tempfile\n', 1)
s = s.replace('''    with open(path, "w", encoding="utf-8") as f:
        json.dump(notes, f, ensure_ascii=False, indent=2)
''', '''    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path) or ".")
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        json.dump(notes, f, ensure_ascii=False, indent=2)
    os.replace(tmp, path)
''')
open(p, "w", encoding="utf-8").write(s)
PY
