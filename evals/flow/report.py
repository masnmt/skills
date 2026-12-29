"""run-flow.sh の結果を採点し、表を markdown で出す。 report.py <grade.py> <結果のディレクトリ> <作業ディレクトリ>

grading.json・timing.json・eval_metadata.json の形は、Claude の skill-creator スキルのビューアが読めるものにしてある
(eval-viewer/generate_review.py に結果のディレクトリを渡す)。
"""
import collections
import importlib.util
import json
import pathlib
import re
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import flow  # noqa: E402

grade_path, out, work = map(pathlib.Path, sys.argv[1:4])
spec = importlib.util.spec_from_file_location("grade", grade_path)
grade = importlib.util.module_from_spec(spec)
spec.loader.exec_module(grade)

meta = json.loads((out / "meta.json").read_text(encoding="utf-8"))
score = collections.defaultdict(lambda: [0, 0])
failed, errors, cost = [], [], 0.0
for run in sorted(out.glob("*/*_skill/run-*")):
    case, arm = run.parent.parent.name, run.parent.name
    label = f"{case} ({'新' if arm == 'with_skill' else '前'} {run.name[4:]})"
    if (run / "errors").exists() or not (run / "turns").exists():
        errors.append(f"{label}: {(run / 'errors').read_text().strip() if (run / 'errors').exists() else '途中で止まった'}")
        continue
    r = flow.Run(run, work)
    r.render()
    items = [{"text": t, "passed": bool(p), "evidence": e} for t, p, e in grade.CASES[case](r)]
    k = sum(x["passed"] for x in items)
    summary = {"passed": k, "failed": len(items) - k, "total": len(items), "pass_rate": round(k / len(items), 4)}
    dump = lambda name, v: name.write_text(json.dumps(v, ensure_ascii=False, indent=1), encoding="utf-8")
    dump(run / "grading.json", {"expectations": items, "summary": summary})
    dump(run / "timing.json", {"total_tokens": r.tokens, "duration_ms": r.ms, "total_duration_seconds": round(r.ms / 1000, 1), "cost_usd": r.cost})
    prompts = [r.hide(r.prompt[t]).strip() for t in range(1, r.n + 1)]
    dump(run.parent.parent / "eval_metadata.json", {"eval_name": case, "prompt": "\n→ (続けて) ".join(prompts), "assertions": [x["text"] for x in items]})
    score[case, arm][0] += k
    score[case, arm][1] += len(items)
    cost += r.cost
    failed += [f"- {label}: {x['text']} — {r.hide(x['evidence'])}" for x in items if not x["passed"]]

arms = ["with_skill"] + (["old_skill"] if meta["against"] else [])
lines = [f"- 日付: {meta['date']}", f"- モデル: `{meta['model']}`", f"- Claude Code: {meta['claudeCode'].split()[0]}",
         f"- {meta['skill']}: {meta['version']}" + (f" (比べた前の版: {meta['against']})" if meta["against"] else ""), f"- 費用: ${cost:.2f}", "",
         "| ケース | 見ること | " + " | ".join({"with_skill": meta["version"], "old_skill": meta["against"]}[a] for a in arms) + " |",
         "|---|---|" + "---|" * len(arms)]
for case in sorted({c for c, _ in score}):
    head = (grade_path.parent / "cases" / case / "fixture.sh").read_text(encoding="utf-8")
    what = re.search(r"^# 見ること: (.*)$", head, re.M)
    lines.append(f"| `{case}` | {what.group(1) if what else ''} | " + " | ".join("{}/{}".format(*score[case, a]) for a in arms) + " |")
if failed:
    lines += ["", "通らなかった判定:", ""] + failed
(out / "report.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
print("\n".join(lines))
if errors:
    print("\n流せなかった run があります (点数に入れていない):\n" + "\n".join("- " + e for e in errors), file=sys.stderr)
    sys.exit(1)
