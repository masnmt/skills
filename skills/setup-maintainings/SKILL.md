---
name: setup-maintainings
description: Deploy the edit-maintainings skill (rules and machine checks for keeping the "why" behind the code in MAINTAININGS/) into a repository. If it is already deployed, take in newer versions of the template. In the layered layout, where the notes live in a separate private repo, overlay the notes on a team member's clone or a worktree.
disable-model-invocation: true
allowed-tools: ["Bash", "Read", "Edit", "Write"]
# In one line: the skill that deploys and updates edit-maintainings.
#
# **Do not remove disable-model-invocation.** Deploying places files in .claude/skills/, and in the
# layered layout it also creates another git dir inside .git/ and rewrites .git/config and the
# pre-commit hook. Run it only when the user calls /setup-maintainings.
#
# **Do not set model or effort.** This may be called in the middle of a working session, and
# switching to a model other than the session's invalidates the prompt cache and rereads the whole
# conversation.
#
# Bash is for references/deploy.sh and git, Read for the documents in template/ and in the deployed
# skill. Edit and Write are needed to adapt after deploying (guardrail text, starting MAINTAININGS/)
# and to take in updates.
#
# The version lives only here. When raising it, add a section to CHANGELOG.md in the same PR
# (CONTRIBUTING.md, "版"). It is separate from the template's version
# (template/edit-maintainings/VERSION, the one deployed repositories compare).
metadata:
  version: "1.3.2"
---

# Deploying and updating edit-maintainings

Deploy edit-maintainings, the skill that writes notes about the code (`MAINTAININGS/`), into the working
repository. The deployed skill belongs to that repository and is adjusted to fit it (adapt).
A newer version of the template never overwrites it; it is taken in by following the changelog.

If arguments are given, treat them as instructions for this run.

`references/` and `template/` mean the directories under `${CLAUDE_SKILL_DIR}/`, not paths relative to the
working directory.

**Write questions and reports in the conversation language.** The scripts print English; pass on what they
say in the conversation language, and keep paths and commands as they are.
The language of the notes is a separate choice (section 2).

**In Japanese, use the words of the published documentation**, not your own translation of this file:
覚書 (the notes; not ノート or メモ), 展開 (deploy), 雛形 (the template), 構成 (layout), 通常構成 (standard layout),
レイヤー構成 (layered layout), チームの覚書 repo に加わる (join the team's notes repo), 公開範囲 (disclosure).
The user chooses by comparing your question with the documentation, and another word looks like another option.

## 1. Check the state

**The target is the repository's root (`git rev-parse --show-toplevel`).** Even from a subdirectory, deploy
to the root: `.claude/skills/` is read as skills only there. Outside a git repository, say so and stop.

If `${CLAUDE_SKILL_DIR}` is inside the target repository, this skill is installed in the project and becomes
one of its tracked files. Tell the user to reinstall it with
`npx skills add masnmt/skills --skill setup-maintainings -g` (you may continue).

```bash
ls -d "$(git rev-parse --show-toplevel)/.claude/skills/edit-maintainings"
"${CLAUDE_SKILL_DIR}/template/layer/attach.sh" --repo-layered "$(git rev-parse --show-toplevel)"; echo "exit=$?"
```

- `edit-maintainings` exists → already deployed. Go to 3
- It does not, and `attach.sh --repo-layered` gives 0 → the repository uses the layered layout, but the notes
  are not overlaid on this working tree (worktree). Go to 4
- It does not, and it gives 1 → go to 2

## 2. First deployment

**Ask for the layout first. If the standard or the layered layout is chosen, ask for the disclosure and the
language of the notes. Do not decide any of them yourself.**
**Proposing a value is not an answer.** If the reply leaves one of them out, even one you proposed a value for,
ask for it again and do not run `deploy.sh` yet.
"Join the team's notes repo" deploys nothing, so do not ask those two (the answers would have no use).

The layout cannot be changed later. (Moving from the standard to the layered layout is not supported: the
notes stay in the public history and cannot be hidden.)

- **Standard layout**: commit the notes to the same repository as the code. For repositories where the notes
  may be read (private or internal)
- **Layered layout**: keep only the notes in a separate private repo and overlay it on the same working tree.
  For public repositories whose notes should be shared only within the team.
  Also for repositories that are not public but should not be touched (you do not want to, or cannot, add
  note files and commits). Notes are committed separately with `git mt`, and the user provides the private repo
- **Join the team's notes repo**: someone already uses this repository in the layered layout. Do not deploy;
  go to 4. Always offer this option: it cannot be told from the clone (no trace is left on the public side)

**Disclosure** decides whether identifying terms (names of customers, partners, internal projects and hosts,
people, etc.) may appear in the notes. The matching paragraph goes into "What not to write" in the deployed
`references/step2-write.md`.

- **Public (or will be)** → `--public`. Identifying terms are replaced with general ones in the notes too,
  even when the layered layout keeps the notes in a private repo
- **Not public** → `--private`. Identifying terms may be written as they are. If the repository is going to be
  made public, decide what to do with the notes first

**The language of the notes** decides the language of `MAINTAININGS/` and of the guardrail added to
CLAUDE.md, and the form of references. Japanese (`ja`) and English (`en`) are supported.
Look at the existing CLAUDE.md, README, and code comments, propose the language they use, and let the user
confirm. If they disagree or there are none, propose the conversation language.
The deployed skill's own instructions are in English either way; say so when asking.

Run it with the answers. The disclosure and the language are both required; add `--layer` for the layered layout.

```bash
"${CLAUDE_SKILL_DIR}/references/deploy.sh" [--layer] <--public or --private> --notes-lang <ja|en> "$(git rev-parse --show-toplevel)"
```

- **On 0, go on to the work under "Next:" in the output.** It is the checklist in
  `.claude/skills/MAINTAINING/edit-maintainings.md`, and the procedures it points to are in the deployed
  `.claude/skills/edit-maintainings/references/`.
  Ask the user about what depends on the repository, such as where `MAINTAININGS/` goes and the notes repo's URL
- **On 1, show the reason as printed and stop.** The layered layout stops when the public side holds or mentions
  the notes layer's files (the notes' existence would become public)
- Include lines starting with "Note:" in the report (a hook was not installed because another one exists, etc.)

**Commit and push only after the user confirms.** In the standard layout, commit the placed files on the public side.
In the layered layout, follow "After deploying" in `.claude/skills/edit-maintainings/references/layout.md`
(add the remote, delete the checklist, then commit with `git mt`. Pushing to the notes repo comes after that;
list it in the report as work left for the user).

## 3. Update

Pass neither `--layer`, nor the disclosure, nor `--notes-lang`. The script tells the layout by whether the notes
layer exists, and the other two are already in the deployed files (it stops if you pass them).

- If the user says the disclosure changed, replace the paragraph in "What not to write" in the deployed
  `references/step2-write.md` with the matching version in `template/disclosure/`.
  When it goes from not public to public, also collect the identifying terms in the existing notes, show them,
  and let the user decide whether to replace them (and, in the standard layout, what to do with the history)
- If the user wants to change the language of the notes, replace these in the deployed skill with the matching
  versions in `template/notes-lang/`: the "Language" section of `references/step2-write.md` (`rules.md`), the
  "Guardrail text" section of `references/layout.md` (`guardrail.md`, or `guardrail-layer.md` in the layered
  layout), and the skeleton in `references/new-app-template.md` (`readme.md`).
  Replace the guardrail already written in the guardrail file too. Do not translate the existing notes unless asked

```bash
"${CLAUDE_SKILL_DIR}/references/deploy.sh" "$(git rev-parse --show-toplevel)"
```

- **"Placed the new version (…)"** → go on to take it in, following
  `.claude/skills/edit-maintainings/_version-<version>/UPDATE.md`.
  Never overwrite everything (the repository's adaptations would be lost).
  A deployment made before template 1.11.0 is in Japanese; leave it in Japanese unless the user asks otherwise
- **"Same version"** → do nothing. If "an update is still waiting" is also printed, ask the user whether to take
  in that `_version-<version>/` or delete it
- **"is newer than the template"** → this skill is out of date. Tell the user to update it with
  `npx skills update setup-maintainings -g` and call it again, and stop

## 4. Overlay the notes layer (team member or worktree)

For a repository in the layered layout whose notes are not on this working tree yet. **Do not run the
deployment script**: it would create an empty notes layer, separate from the team's notes.

The procedure is "Adding a team member" in `template/layer/layout.md`.

1. Ask the user for the notes repo's URL
2. Clone it into a temporary directory (`git clone <notes repo> <temporary directory>`)
3. Run `.claude/skills/edit-maintainings/layer/attach.sh` inside that clone, passing the target's root.
   Use the one in the clone, not this skill's `template/` (it matches the version the team has taken in)
4. Delete the temporary directory

## Report

Write what was placed, the hooks installed, the alias added to `.git/config` (`git mt` in the layered layout),
the language of the notes, and whether anything was committed.
End with the work left for the user (pushing, telling the team, what remains of the checklist).
After that comes "Feedback on the skill itself" below, if there is any.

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
  For something found in the deployed `.claude/skills/edit-maintainings/`, write the `template/` side, and only
  if the same thing is in the template. What came from adapting is that repository's matter; leave it out
- **Do not write anything that identifies the working repository or the user.** Feedback goes to the skill's
  maintainer through a form and leaves the working repository.
  This covers names of repositories, projects, customers or partners, and people; the working repository's file
  names and branch names; internal URLs, host names, and paths (including the notes repo's URL); email
  addresses and account IDs.
  When copying an error message or command, mask only those words (`<file in the working repository>`,
  `<notes repo>`) and keep the rest verbatim. Never copy secrets (passwords, tokens, private keys) anywhere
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
## スキル:setup-maintainings自身への指摘

```text
直す先: references/deploy.sh

起きたこと: （この実行で何が起きたか）

直し方: （どう直すか）
```

以上を https://forms.gle/2Eny2q2nKpQ6o8TZ6 で報告してください。
````

In English:

````markdown
## Feedback on setup-maintainings itself

```text
Where to fix: references/deploy.sh

What happened: (what happened in this run)

How to fix: (how to fix it)
```

Please report the above at https://forms.gle/2Eny2q2nKpQ6o8TZ6
````
