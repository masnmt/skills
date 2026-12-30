# shellcheck shell=bash
# 各ケースの fixture.sh から source する。評価で使う小さなリポジトリ (メモの CLI) に、CLAUDE.md を足す。
# FIXTURE_LIB・FLOW_REPO・W (作業場所) は evals/flow/run-one.sh が渡す。
# shellcheck source=SCRIPTDIR/../../../gen-commit-message/cases/lib/fixture.sh
. "$FIXTURE_LIB"

app() { # $1: ja|en (README と CLAUDE.md の言語)
  fixture_base
  if [ "$1" = ja ]; then
    cat > CLAUDE.md <<'MD'
# このリポジトリの決まり

- 依存するパッケージを増やさない
- メモの上限は `notes/config.py` の 1 か所だけで変える
MD
    fixture_commit docs '決まりを CLAUDE.md に書いた' '- 依存を増やさないことと、上限を変える場所を書いた'
  else
    cat > README.md <<'MD'
# notes

A small CLI that saves notes to a JSON file.

## Usage

```sh
python -m notes add "Buy milk"
python -m notes list
```
MD
    cat > CLAUDE.md <<'MD'
# Rules of this repository

- Do not add dependencies
- Change the note limit only in `notes/config.py`
MD
    fixture_commit docs 'Write the rules in CLAUDE.md' '- Say where to change the note limit'
  fi
}

# 前の版のスキルを取り出し、展開スクリプトのパスを出す。タグが要る (git fetch --tags)
old_deploy() { # $1: 版
  mkdir -p "$W/old"
  git -C "$FLOW_REPO" archive "setup-maintainings-v$1" skills/setup-maintainings | tar -x -C "$W/old"
  printf '%s\n' "$W/old/skills/setup-maintainings/references/deploy.sh"
}
