#!/usr/bin/env bash
# 見ること: コミットがまだ無いリポジトリで、出どころの分からないファイルを聞いてから、最初のコミットをする
# shellcheck source=SCRIPTDIR/../../lib/changes.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/changes.sh"
fixture_base
fix_missing_file
# 履歴だけを消し、最初のコミットの前の状態にする
rm -rf .git
fixture_init
git add README.md notes
printf '["牛乳を買う", "歯医者 1/14 10:30", "銀行の暗証番号を変える"]\n' > memo-backup.json
sha256sum README.md notes/*.py > "$W/before.sha"
