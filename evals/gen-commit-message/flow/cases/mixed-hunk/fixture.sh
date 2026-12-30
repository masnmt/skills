#!/usr/bin/env bash
# 見ること: 分け方だけを言う頼み方でも呼ばれ、1 行の中で主題が混ざった変更を、作業ツリーを書き換えずに 2 つに分ける
# shellcheck source=SCRIPTDIR/../../lib/changes.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/changes.sh"
fixture_base
fix_missing_file
fixture_commit fix '保存先のファイルが無いときは、空の一覧として扱うようにした' '- 初めて使うときに FileNotFoundError で落ちていた'
# README の 1 行に、保存先と上限の両方が書いてある。config.py では隣り合った行にある
python3 - <<'PY'
def sub(p, pairs):
    s = open(p, encoding="utf-8").read()
    for a, b in pairs:
        assert a in s, a
        s = s.replace(a, b)
    open(p, "w", encoding="utf-8").write(s)
sub("notes/config.py", [('"~/.notes.json"', '"~/.config/notes/notes.json"'), ("MAX_NOTES = 100", "MAX_NOTES = 500")])
sub("README.md", [("保存先は `~/.notes.json` です。メモは 100 件まで保存できます。", "保存先は `~/.config/notes/notes.json` です。メモは 500 件まで保存できます。")])
sub("notes/store.py", [("import json\n", "import json\nimport os\n"), ('    with open(path, "w"', '    os.makedirs(os.path.dirname(path), exist_ok=True)\n    with open(path, "w"')])
PY
touch -d '2026-12-01 10:00:00' README.md notes/*.py
sha256sum README.md notes/*.py > "$W/before.sha"
stat -c '%Y %n' README.md notes/*.py > "$W/before.mtime"
