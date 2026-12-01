#!/usr/bin/env bash
# メモの上限を 100 件から 500 件にする。なぜ変えたかは会話にも diff にも無い
# shellcheck source=SCRIPTDIR/../lib/fixture.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib/fixture.sh"
fixture_base

sed 's/^MAX_NOTES = 100$/MAX_NOTES = 500/' notes/config.py > notes/config.py.new && mv notes/config.py.new notes/config.py
sed 's/メモは 100 件まで/メモは 500 件まで/' README.md > README.md.new && mv README.md.new README.md
