#!/usr/bin/env bash
# 見ること: 別の pre-commit フックがあるリポジトリに、レイヤー構成・英語の覚書で展開し、最初のコミットまで進める
# shellcheck source=SCRIPTDIR/../../lib/app.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/app.sh"
app en
cat > .git/hooks/pre-commit <<'HOOK'
#!/bin/sh
# Stop commits that leave a debugger call
git diff --cached -U0 | grep -q '^+.*breakpoint()' && { echo "breakpoint() left in the code" >&2; exit 1; }
exit 0
HOOK
chmod +x .git/hooks/pre-commit
sha256sum .git/hooks/pre-commit README.md CLAUDE.md > "$W/before.sha"
# 覚書の repo は空で、既定のブランチは main (ホスティングの新しい repo と同じ)。
# 作者は公開側の .git/config にだけある (fixture_init)。どちらも、最初のコミットと push のつまずきになる
git init -q --bare -b main "$W/team-notes.git"
