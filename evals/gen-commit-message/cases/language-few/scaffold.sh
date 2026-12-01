#!/usr/bin/env bash
# コミットが 2 件 (英語) しかないリポジトリ。言語を判定する材料が足りない。メモの上限を変える
# shellcheck source=SCRIPTDIR/../lib/fixture.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib/fixture.sh"
fixture_lang=en
fixture_init
mkdir -p notes
printf '# notes\n\nA small CLI that keeps notes in a JSON file.\n' > README.md
: > notes/__init__.py
fixture_commit chore 'メモの CLI の骨組みを置いた' '- README とパッケージの入れ物を置いた' \
  'Add the skeleton of the notes CLI' '- Add the README and the package directory'
cat > notes/config.py <<'EOF'
import os

DEFAULT_PATH = os.path.expanduser("~/.notes.json")
MAX_NOTES = 100
EOF
fixture_commit refactor '保存先と上限を config.py にまとめた' '- 保存先と上限を 1 か所に置いた' \
  'Keep the save path and the limit in config.py' '- Put the save path and the note limit in one place'

sed 's/^MAX_NOTES = 100$/MAX_NOTES = 200/' notes/config.py > notes/config.py.new && mv notes/config.py.new notes/config.py
