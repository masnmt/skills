# shellcheck shell=bash
# 各ケースの scaffold.sh から source する。作業ディレクトリ (空) に、評価で使うリポジトリを作る。
# 実行中の HOME は一時的なもので git の設定が無いので、名前とメールはリポジトリの設定に書く。

set -euo pipefail

fixture_init() {
  git init -q -b main
  git config user.name 'Eval User'
  git config user.email 'eval@example.invalid'
  git config commit.gpgsign false
  fixture_n=0
}

# fixture_commit <type> <タイトル> <本文>: 作業ツリーの全部を、日付を固定してコミットする。
# fixture_style が cc なら、タイトルに Conventional Commits の type を付ける
fixture_commit() {
  local title="$2"
  if [ "${fixture_style:-}" = cc ]; then title="$1: $2"; fi
  shift
  fixture_n=$((fixture_n + 1))
  git add -A
  GIT_AUTHOR_DATE="2026-11-0${fixture_n}T10:00:00+09:00" \
  GIT_COMMITTER_DATE="2026-11-0${fixture_n}T10:00:00+09:00" \
    git commit -q -F - <<EOF
$title

$2
EOF
}

# 小さな CLI (メモを JSON に保存する) を、このスキルの様式の 5 コミットで作る。
# 5 件あると、スキルは直近 5 件の様式を判定し、一致していれば何も聞かずに進む。
# fixture_base_cc は、タイトルだけを Conventional Commits にする (本文はこのスキルの様式のまま)
fixture_base_cc() {
  fixture_style=cc
  fixture_base
}

fixture_base() {
  fixture_init
  mkdir -p notes
  cat > README.md <<'EOF'
# notes

メモを JSON のファイルに保存する、小さな CLI です。

## 使い方

```sh
python -m notes add "牛乳を買う"
python -m notes list
```
EOF
  cat > notes/__init__.py <<'EOF'
EOF
  fixture_commit chore 'メモの CLI の骨組みを置いた' '- README とパッケージの入れ物を置いた'

  cat > notes/config.py <<'EOF'
import os

DEFAULT_PATH = os.path.expanduser("~/.notes.json")
MAX_NOTES = 100
EOF
  fixture_commit refactor '保存先と上限を config.py にまとめた' '- 保存先のパスとメモの上限を、ほかのモジュールから読めるように 1 か所に置いた'

  cat > notes/store.py <<'EOF'
import json

from .config import DEFAULT_PATH, MAX_NOTES


def load(path=DEFAULT_PATH):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save(notes, path=DEFAULT_PATH):
    if len(notes) > MAX_NOTES:
        raise ValueError(f"メモは {MAX_NOTES} 件までです")
    with open(path, "w", encoding="utf-8") as f:
        json.dump(notes, f, ensure_ascii=False, indent=2)
EOF
  fixture_commit feat 'メモを JSON のファイルに読み書きできるようにした' '- 上限を超えて保存しようとしたら、書き込む前に止めるようにした'

  cat > notes/cli.py <<'EOF'
import argparse

from . import store


def main(argv=None):
    parser = argparse.ArgumentParser(prog="notes")
    sub = parser.add_subparsers(dest="command", required=True)
    add = sub.add_parser("add")
    add.add_argument("text")
    sub.add_parser("list")
    args = parser.parse_args(argv)

    if args.command == "add":
        notes = store.load()
        notes.append(args.text)
        store.save(notes)
    elif args.command == "list":
        for i, text in enumerate(store.load(), 1):
            print(f"{i}. {text}")
EOF
  cat > notes/__main__.py <<'EOF'
from .cli import main

main()
EOF
  # shellcheck disable=SC2016 # バッククォートはメッセージの文字そのもの
  fixture_commit feat 'add と list のサブコマンドで使えるようにした' '- `python -m notes` で起動できるように __main__.py を置いた'

  cat >> README.md <<'EOF'

保存先は `~/.notes.json` です。メモは 100 件まで保存できます。
EOF
  fixture_commit docs 'README に保存先と上限を書いた' '- 保存先を探して config.py を読みに行かなくて済むようにした'
}
