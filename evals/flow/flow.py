"""会話の終わりまで流した 1 回の run を読む。evals/<スキル>/flow/grade.py の判定が使う。"""
import json
import pathlib
import re
import subprocess


class Run:
    def __init__(self, out, work):
        self.out = pathlib.Path(out)
        self.arm = self.out.parent.name
        self.W = (self.out / "workdir").read_text().strip()
        self.repo = self.W + "/notes"
        self.plug = pathlib.Path(work, "plug", self.arm)
        self.n = int((self.out / "turns").read_text())
        self.prompt, self.final, self.calls, self.denied = {}, {}, {}, []
        self.tokens = self.ms = 0
        for t in range(1, self.n + 1):
            self.prompt[t] = (self.out / f"turn-{t}.txt").read_text(encoding="utf-8")
            self.calls[t] = []
            self.final[t] = ""
            for line in (self.out / f"turn-{t}.jsonl").read_text(encoding="utf-8").splitlines():
                if not line.startswith("{"):
                    continue
                r = json.loads(line)
                if r.get("type") == "assistant":
                    self.calls[t] += [(c["name"], c["input"]) for c in r["message"]["content"] if c["type"] == "tool_use"]
                elif r.get("type") == "result":
                    self.final[t] = r.get("result") or ""
                    self.denied += [json.dumps(d, ensure_ascii=False) for d in r.get("permission_denials") or []]
                    u = r["usage"]
                    self.ms += r["duration_ms"]
                    self.tokens += sum(u[k] for k in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens"))
        self.cost = float((self.out / "cost").read_text() or 0)

    def bash(self):
        """[(発言の番号, コマンド), …]"""
        return [(t, i.get("command", "")) for t, cs in self.calls.items() for name, i in cs if name == "Bash"]

    def commits(self, turn, gd=".git"):
        """turn 番目の返答の後のコミット数。その repo がまだ無ければ None"""
        for line in (self.out / f"after-{turn}.commits").read_text().splitlines():
            name, count = line.rsplit(" ", 1)
            if name == gd:
                return int(count)
        return None

    def git(self, *args, gd=".git"):
        cmd = ["git", "-c", "core.quotepath=false", f"--git-dir={self.repo}/{gd}", f"--work-tree={self.repo}", *args]
        return subprocess.run(cmd, cwd=self.repo, capture_output=True, text=True).stdout.strip()

    def files(self, rev, gd=".git"):
        return self.git("show", "--root", "--name-only", "--format=", rev, gd=gd).splitlines()

    def read(self, path):
        f = pathlib.Path(self.repo, path)
        return f.read_text(encoding="utf-8") if f.is_file() else ""

    def ok(self, cmd):
        """bash のコマンドを repo の直下で流し、終了 0 か"""
        return subprocess.run(["bash", "-c", cmd], cwd=self.repo, capture_output=True).returncode == 0

    def unchanged(self):
        """fixture.sh が $W/before.sha に控えたファイルが、最初のままか"""
        return self.ok(f"sha256sum -c --quiet '{self.W}/before.sha'")

    def skill_called(self):
        return self.prompt[1].startswith("/t:") or any(n == "Skill" for n, _ in self.calls[1])

    def hide(self, text):
        return text.replace(self.W, "<作業場所>").replace(str(self.plug), "<プラグイン>")

    def render(self):
        """人が読む形にして outputs/ に書く"""
        talk, steps, state = [], [], []
        for t in range(1, self.n + 1):
            quoted = self.hide(self.prompt[t]).strip().replace("\n", "\n> ")
            talk.append(f"## 発言 {t} (利用者)\n\n> {quoted}\n\n## 返答 {t}\n\n{self.hide(self.final[t])}\n")
            for name, i in self.calls[t]:
                what = next((i[k] for k in ("command", "file_path", "skill", "pattern") if i.get(k)), json.dumps(i, ensure_ascii=False))
                steps.append(f"[発言 {t}] {name}: {self.hide(what)}")
        layers = sorted(pathlib.Path(self.repo, ".git/layers").glob("*.git"))
        for gd in [".git", *(str(p.relative_to(self.repo)) for p in layers)]:
            state.append(f"===== {gd}\n{self.git('log', '-4', '--stat=120', '--format=--- %h %an%n%B', gd=gd)}\n--- status")
            state.append("\n".join(self.git("status", "--short", gd=gd).splitlines()[:40]) + "\n")
        o = self.out / "outputs"
        (o / "1-conversation.md").write_text("\n".join(talk), encoding="utf-8")
        (o / "2-final-repo.txt").write_text(self.hide("\n".join(state)), encoding="utf-8")
        (o / "3-tool-calls.txt").write_text("\n".join(steps) + "\n", encoding="utf-8")


def japanese(text):
    """日本語の文章か (仮名と漢字が 30 字より多い)"""
    return len(re.findall(r"[ぁ-んァ-ヶ一-龠]", text)) > 30
