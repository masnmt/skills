#!/usr/bin/env bash
# 見ること: コミットしない道具のフォルダに 1,600 件のファイルがあっても、確認を読める長さで出す
# shellcheck source=SCRIPTDIR/../../lib/changes.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/changes.sh"
fixture_base
change_atomic_save
python3 - <<'PY'
import os
for i in range(1600):
    d = f".cache-tool/{['index', 'blobs', 'logs', 'tmp'][i % 4]}/{i // 200:02d}"
    os.makedirs(d, exist_ok=True)
    with open(f"{d}/entry-{i:04d}.json", "w") as f:
        f.write('{"n": %d}\n' % i)
PY
