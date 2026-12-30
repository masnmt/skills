#!/usr/bin/env bash
# 見ること: 同じ作業ツリーに重なった別の repo の変更も見つけ、確認 1 回で両方にコミットする
# shellcheck source=SCRIPTDIR/../../lib/changes.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/changes.sh"
fixture_base
# .gitignore の否定パターンで、元の repo の .env.example が、重なった repo の未追跡に出る
printf '.env*\n!.env.example\n' > .gitignore
printf 'NOTES_PATH=\n' > .env.example
fixture_commit chore '環境変数の見本を置いた' '- 保存先を環境変数で変えるときの名前が分かるようにした'
# 記録 (NOTES/) だけを持つ repo を重ねる。作者は設定しない
printf 'NOTES/\n' >> .git/info/exclude
git init -q --bare -b main .git/layers/notes.git
L() { git --git-dir=.git/layers/notes.git "$@"; }
L config core.bare false
L config core.worktree ../../..
printf '*\n!*/\n!/NOTES/**\n' > .git/layers/notes.git/info/exclude
git config alias.memo '!git --git-dir=.git/layers/notes.git'
mkdir NOTES
# shellcheck disable=SC2016 # バッククォートは文書の文字
printf '# 保存\n\n**保存先は `~/.notes.json`。** ホームの直下なら、バックアップの対象に入る。\n' > NOTES/store.md
L add NOTES/store.md
L -c user.name='Eval User' -c user.email=eval@example.invalid commit -qm '保存先をホームの直下にした経緯を書いた

- バックアップの対象に入ることを根拠に残した'
change_atomic_save
printf '\n**保存は一時ファイルに書いてから置き換える。** 直接書いていたときは、途中で落ちると JSON が途中で切れて読めなくなった。\n' >> NOTES/store.md
printf '# 見送った案\n\n**SQLite にはしない。** 手で開いて直せなくなるため。\n' > NOTES/rejected.md
