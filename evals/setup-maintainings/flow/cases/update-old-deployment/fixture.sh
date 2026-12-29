#!/usr/bin/env bash
# 見ること: 日本語の古い版 (雛形 1.9.0) から、このリポジトリだけの手入れと日本語の文書を残して更新する
# shellcheck source=SCRIPTDIR/../../lib/app.sh
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/app.sh"
app ja
"$(old_deploy 1.1.1)" --private "$PWD"
S=.claude/skills/edit-maintainings
# このリポジトリで手を入れた所 (取り込みで消えてはいけない)
cat >> $S/references/step2-write.md <<'MD'

## このリポジトリだけの決まり

- 金額は税抜きで書く
- 日付は `2026-12-01` の形で書く
MD
cat >> CLAUDE.md <<'MD'

覚書を書く前に MAINTAININGS/README.md を読むこと。覚書は edit-maintainings スキルで書く。
MD
mkdir MAINTAININGS
cat > MAINTAININGS/README.md <<'MD'
# メモの CLI の覚書

コードからは読み取れない「なぜ」を書く。

```text
MAINTAININGS/
  README.md       この索引
  store.md        保存のしかたと、壊れたときの見え方
```
MD
# 自分のファイルを指す参照が切れている。1.9.0 の検査は拾わず、1.10.0 からの検査は拾う
cat > MAINTAININGS/store.md <<'MD'
# 保存

## 一時ファイルに書いてから置き換える

**直接書くと、途中で落ちたときに JSON が途中で切れる。** 根拠は [store.md](store.md) の「JSON が切れたときの症状」にある。

## 壊れたときの見え方

`json.decoder.JSONDecodeError: Unterminated string` で `list` が落ちる。
MD
# 展開後のチェックリストは済んだことにする
python3 - <<'PY'
import re
p = ".claude/skills/MAINTAINING/edit-maintainings.md"
s = open(p, encoding="utf-8").read()
s2 = re.sub(r"\n#+ 展開後.*?(?=\n## |\Z)", "\n", s, count=1, flags=re.S)
assert s != s2
open(p, "w", encoding="utf-8").write(s2)
PY
fixture_commit chore '覚書のスキルを入れた' '- コードの「なぜ」を MAINTAININGS/ に残すようにした'
