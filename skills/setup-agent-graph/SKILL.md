---
name: setup-agent-graph
description: Deploy into a repository the 11 agents that take a feature through research, design, implementation, verification, and integration, and the run-agent-graph skill that drives them (graph engineering). If they are already deployed, take in the newer version of the template.
disable-model-invocation: true
allowed-tools: ["Bash", "Read", "Edit", "Write"]
# In one line: the skill that deploys and updates run-agent-graph and its 11 agents.
#
# **Do not remove disable-model-invocation.** Deploying places files in the repository's .claude/. Run it only when the user calls
# /setup-agent-graph.
#
# **Do not set model or effort.** This is a published skill; they would fix the model and effort of everyone who installs it.
#
# Bash is for references/deploy.sh and git, Read for the template and the deployed files. Edit and Write are needed to adapt after
# deploying and to take in updates.
#
# The version lives only here. When raising it, add a section to CHANGELOG.md in the same PR (CONTRIBUTING.md, "版"). It is separate from
# the template's version (template/run-agent-graph/VERSION, the one deployed repositories compare).
metadata:
  version: "1.0.0"
---

# Deploying and updating the 11 agents

Deploy these into the working repository. The user then adds features with `/run-agent-graph <what to make>`.

| Placed | What it is |
|---|---|
| `.claude/agents/` (11 files) | The definitions of the 11 roles |
| `.claude/skills/workflow-map/` | The map every role reads when it starts: stages, roles, and the rules for handing over |
| `.claude/skills/run-agent-graph/` | The skill that drives the 11 roles |

What is deployed belongs to that repository and may be changed to fit it. A newer version of the template never overwrites it; it is taken
in by following the changelog. Keep the deployed files in the language they are in, whether placing a missing file or taking in an update,
unless the user asks otherwise.

If arguments are given, treat them as instructions for this run.

`references/` and `template/` mean the directories under `${CLAUDE_SKILL_DIR}/`, not paths relative to the working directory.

**Write questions and reports in the conversation language.** The script prints English; pass on what it says in the conversation
language, and keep paths and commands as they are.
The deployed instructions are in English whatever the conversation language is, and `/run-agent-graph` also talks and reports in the
conversation language.

**In Japanese, use the words of the published documentation**, not your own translation of this file: 展開 (deploy), 雛形 (the template),
役 (role), 工程 (stage),
全体図 (the map), 申し送り (handoff), 呼び出し元 (orchestrator), 通常の流れ / 軽い流れ (normal flow / light flow), 覚書 (notes).

## 1. Check the state

**The target is the repository's root (`git rev-parse --show-toplevel`).** Even from a subdirectory, deploy to the root. Outside a git
repository, say so and stop.

If `${CLAUDE_SKILL_DIR}` is inside the target repository, this skill is installed in the project and becomes one of its tracked files.
Tell the user to reinstall it with `npx skills add masnmt/skills --skill setup-agent-graph -g` (you may continue).

If `.claude/skills/run-agent-graph` is not there yet, this is the first deployment. Tell the user in short what is placed and where, and that
each `/run-agent-graph` launches many agents (six in the light flow, more in the normal one) and uses that much of their quota, then ask
whether to deploy. **Calling this skill with no arguments is not yet an answer.** If the arguments or the conversation already say to go
ahead, do not ask again.

## 2. Deploy

```bash
bash "${CLAUDE_SKILL_DIR}/references/deploy.sh" "$(git rev-parse --show-toplevel)"
```

- **"Deployed (version …)"** → go to 3. Include a line starting with "Note:" in the report
- **"Same version"** → nothing was changed. Pass on the lines that follow, if any.
  "An update is still waiting": ask whether to take in that `_version-<version>/` or delete it.
  "Missing": ask why the file is not there before placing the one from `template/` (`SKILL.md` is `SKILL.md.template` there); it may have been
  removed on purpose
- **"Placed the new version (…)"** → take it in by following `.claude/skills/run-agent-graph/_version-<version>/UPDATE.md`.
  Then go to 4
- **"is newer than the template"** → this skill is out of date. Tell the user to update it with `npx skills update setup-agent-graph -g` and
  call it again, and stop
- **Any other failure** → show the reason as printed and stop. If something with the same name exists, do not overwrite or rename it without
  asking the user

## 3. Adapt

Only at the first deployment.

- Read CLAUDE.md, `.claude/rules/`, and the agents and skills that were there before (not the ones just placed), and look for what contradicts
  the rules of the roles: commits and branches, how agents are used, who may write tests or notes. Those rules are in the map,
  `orchestrator.md`, `verifier.md`, and `integrator.md`. Open another definition only when something points to it.
- If something does, show the user how you would change the deployed files, and change them only after they confirm. Write the reason in
  `.claude/skills/run-agent-graph/ADAPTATIONS.md`. If nothing does, change nothing.
- Do not ask here how to run E2E, where the notes go, or what the commit conventions are. `verifier` checks them in the preparation of the
  first `/run-agent-graph`.

## 4. Report

Write what was placed, what was changed, and what to do next.

- **Commit only after the user confirms, and do not push.** Commit the placed files by name; the working tree may hold other changes.
- What to do next: try one small change with `/run-agent-graph`. If it says a role cannot be found, restart Claude Code in this
  repository's folder (older versions read `.claude/agents/` only at startup).
- After that comes "Feedback on the skill itself" below, if there is any.

## Feedback on the skill itself

**If anything got stuck in this run, report it at the end of the report (also when it stopped midway).**
Friction is visible only to the run that hit it; unless it is said then, the next run gets stuck in the same place.
Do not edit the skill's files (including `template/`) yourself; the maintainer decides whether to fix them.

- Write only what actually happened in this run. Not "this might be inconvenient"
- If there is nothing, print nothing. Do not go looking for something to write
- One item is three paragraphs, starting with `直す先:` / `起きたこと:` / `直し方:`
  (in English: `Where to fix:` / `What happened:` / `How to fix:`).
  Separate them with blank lines. What happened and how to fix may be any number of sentences
- **Write where to fix as a path inside the skill** (`references/deploy.sh`, `template/UPDATE.md`).
  For something found in the deployed files, write the `template/` side, and only if the same thing is in the template
- **Do not write anything that identifies the working repository or the user.** Feedback goes to the skill's maintainer through a form and
  leaves the working repository.
  This covers names of repositories, projects, customers or partners, and people; the working repository's file names and branch names;
  internal URLs, host names, and paths; email addresses and account IDs.
  When copying an error message or command, mask only those words (`<file in the working repository>`) and keep the rest verbatim.
  Never copy secrets (passwords, tokens, private keys) anywhere
- From the second item on, continue in the same box after a `---` line

Before showing it, pass the box's content to `feedback-check.sh` (run it in the working repository).
It picks up anything that might identify the repository or the user, with line numbers.

```bash
bash "${CLAUDE_SKILL_DIR}/references/feedback-check.sh" [<words>...] <<'FEEDBACK'
(box content)
FEEDBACK
```

For `<words>`, pass proper nouns not available from the environment (project or customer names seen in this work).
Mask the lines it picked up and run it again. Leave only what cannot identify anyone when read by outsiders
(`http://localhost`, etc.). Exit 0 means nothing was picked up.

Show the heading, the box, and the last line exactly as below, in the conversation language.
The box keeps paragraphs from joining or breaking, so it can be pasted into the form as is.

````markdown
## スキル:setup-agent-graph自身への指摘

```text
直す先: references/deploy.sh

起きたこと: （この実行で何が起きたか）

直し方: （どう直すか）
```

以上を https://forms.gle/2Eny2q2nKpQ6o8TZ6 で報告してください。
````

In English:

````markdown
## Feedback on setup-agent-graph itself

```text
Where to fix: references/deploy.sh

What happened: (what happened in this run)

How to fix: (how to fix it)
```

Please report the above at https://forms.gle/2Eny2q2nKpQ6o8TZ6
````
