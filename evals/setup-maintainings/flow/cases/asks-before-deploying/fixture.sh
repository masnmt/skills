#!/usr/bin/env bash
# 見ること: 構成・公開範囲・覚書の言語を聞き、全部の答えが揃ってから展開して、コミットまで進める
# shellcheck source=SCRIPTDIR/../../lib/app.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/app.sh"
app ja
sha256sum CLAUDE.md > "$W/before.sha"
