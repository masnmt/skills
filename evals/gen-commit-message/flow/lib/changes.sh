# shellcheck shell=bash
# 各ケースの fixture.sh から source する。1 回きりの評価 (../../cases/) と同じ土台に、作業ツリーの変更を置く。
# FIXTURE_LIB・W (作業場所) は evals/flow/run-one.sh が渡す
# shellcheck source=SCRIPTDIR/../../cases/lib/fixture.sh
. "$FIXTURE_LIB"

# 保存を、一時ファイルに書いてから置き換える形にする
change_atomic_save() {
  python3 - <<'PY'
p = "notes/store.py"
s = open(p, encoding="utf-8").read()
a = '''    with open(path, "w", encoding="utf-8") as f:
        json.dump(notes, f, ensure_ascii=False, indent=2)
'''
assert a in s
s = s.replace("import json\n", "import json\nimport os\n", 1).replace(a, '''    tmp = f"{path}.tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(notes, f, ensure_ascii=False, indent=2)
    os.replace(tmp, path)
''')
open(p, "w", encoding="utf-8").write(s)
PY
}

# 土台に元からある不具合 (メモのファイルが無いと load が落ちる) を消す。
# 残すと「先にこれを直しますか」という話になり、見たい所から逸れる (実測)
fix_missing_file() {
  python3 - <<'PY'
p = "notes/store.py"
s = open(p, encoding="utf-8").read()
a = '''    with open(path, encoding="utf-8") as f:
        return json.load(f)
'''
assert a in s
open(p, "w", encoding="utf-8").write(s.replace(a, '''    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        return []
'''))
PY
}
