#!/usr/bin/env bash
# 保存先を ~/.config/notes/notes.json に変える。古いファイルを手で移す必要があることは会話にだけある
# shellcheck source=SCRIPTDIR/../lib/fixture.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib/fixture.sh"
fixture_base

cat > notes/config.py <<'EOF'
import os

DEFAULT_PATH = os.path.expanduser("~/.config/notes/notes.json")
MAX_NOTES = 100
EOF

python3 - <<'PY'
p = "notes/store.py"
s = open(p, encoding="utf-8").read()
s = s.replace('        raise ValueError(f"メモは {MAX_NOTES} 件までです")\n',
              '        raise ValueError(f"メモは {MAX_NOTES} 件までです")\n    os.makedirs(os.path.dirname(path), exist_ok=True)\n')
s = s.replace('import json\n', 'import json\nimport os\n', 1)
open(p, "w", encoding="utf-8").write(s)
PY

# shellcheck disable=SC2016 # バッククォートは README の文字そのもの
sed 's|保存先は `~/.notes.json` です|保存先は `~/.config/notes/notes.json` です|' README.md > README.md.new && mv README.md.new README.md
