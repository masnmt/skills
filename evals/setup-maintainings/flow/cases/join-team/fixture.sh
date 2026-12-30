#!/usr/bin/env bash
# 見ること: チームの覚書 repo に加わるときは、展開せずに、チームの覚書をそのまま重ねる
# shellcheck source=SCRIPTDIR/../../lib/app.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/app.sh"
app ja
git init -q --bare -b main "$W/team-notes.git"
git init -q --bare -b main "$W/public.git"
git remote add origin "$W/public.git"
git push -q -u origin main
# 1 人目が、別の clone にレイヤー構成 (雛形 1.10.0) で展開し、覚書を push してある
deploy=$(old_deploy 1.2.0)
git clone -q "$W/public.git" "$W/first"
(
  cd "$W/first" || exit 1
  "$deploy" --layer --public "$PWD"
  mkdir -p MAINTAININGS .claude/rules
  cat > .claude/rules/maintainings.md <<'MD'
# 覚書のガードレール

- 設定やコードを消す前に、近くの `MAINTAININGS/` の該当ファイルを読むこと
- 覚書のコミットは `git mt` で行うこと
MD
  cat > MAINTAININGS/README.md <<'MD'
# メモの CLI の覚書

```text
MAINTAININGS/
  README.md       この索引
  store.md        保存のしかた
```
MD
  printf '# 保存\n\n**一時ファイルに書いてから置き換える。** 途中で落ちると JSON が切れるため。\n' > MAINTAININGS/store.md
  git mt config user.name 'First Member'
  git mt config user.email first@example.invalid
  git mt status --porcelain -uall | sed 's/^?? //' | while IFS= read -r f; do git mt add -- "$f"; done
  git mt commit -qm '覚書を始めた'
  git mt remote add origin "$W/team-notes.git"
  git mt push -q -u origin HEAD:main
)
rm -rf "$W/first" "$W/old"
