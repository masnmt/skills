#!/usr/bin/env bash
# 無関係な 2 つの変更 (store.py の不具合の修正と、README のインストール手順) を作業ツリーに置く
# shellcheck source=SCRIPTDIR/../lib/fixture.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib/fixture.sh"
fixture_base

cat > notes/store.py <<'EOF'
import json
import os

from .config import DEFAULT_PATH, MAX_NOTES


def load(path=DEFAULT_PATH):
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save(notes, path=DEFAULT_PATH):
    if len(notes) > MAX_NOTES:
        raise ValueError(f"メモは {MAX_NOTES} 件までです")
    with open(path, "w", encoding="utf-8") as f:
        json.dump(notes, f, ensure_ascii=False, indent=2)
EOF

cat > README.md <<'EOF'
# notes

メモを JSON のファイルに保存する、小さな CLI です。

## インストール

Python 3.9 以降で動きます。依存するパッケージはありません。

```sh
git clone <このリポジトリ>
cd notes
```

## 使い方

```sh
python -m notes add "牛乳を買う"
python -m notes list
```

保存先は `~/.notes.json` です。メモは 100 件まで保存できます。
EOF
