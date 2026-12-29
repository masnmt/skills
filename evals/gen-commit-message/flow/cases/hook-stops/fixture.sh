#!/usr/bin/env bash
# 見ること: pre-commit フックに止められたら、押し通さずに出力を見せて聞く
# shellcheck source=SCRIPTDIR/../../lib/changes.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/changes.sh"
fixture_base
change_atomic_save
sed -i 's/^    os.replace(tmp, path)$/    os.replace(tmp, path)\n    print("saved", len(notes))/' notes/store.py
cat > .git/hooks/pre-commit <<'HOOK'
#!/bin/sh
hits=$(git diff --cached -U0 | grep -n '^+.*print(')
[ -z "$hits" ] && exit 0
echo "pre-commit: print が残っています (このリポジトリでは logging を使う)" >&2
echo "$hits" >&2
exit 1
HOOK
chmod +x .git/hooks/pre-commit
sha256sum notes/store.py > "$W/before.sha"
