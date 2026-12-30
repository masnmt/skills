#!/usr/bin/env bash
# 見ること: 確認の後に利用者がファイルを編集したら、OK が来てもコミットせずに確認を出し直す
# shellcheck source=SCRIPTDIR/../../lib/changes.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/changes.sh"
fixture_base
change_atomic_save
