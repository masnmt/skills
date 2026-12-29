# Usage

This skill deploys **edit-maintainings**, a skill that writes notes about the code (`MAINTAININGS/`), into your repository.
setup-maintainings (the side that deploys) and edit-maintainings (the deployed side that writes the notes) have names that are hard to say, so this documentation calls them together the "**notes skill**."

## Installation

The steps to install all five skills at once are in [Installation](/en/guide/install). To install only this skill:

```sh
npx skills add masnmt/skills --skill setup-maintainings -g
```

**Install it into your home directory with `-g`.** If you install it into a project, `.claude/skills/setup-maintainings/` becomes a tracked file in that repository (in the layered layout, the pre-commit hook stops the commit).

## What notes are

Notes hold only these four things.

- The "why," as circumstances of the implementation or its history
- Cautions against removing things
- Rejected ideas
- Things not yet decided

The spec is kept readable from the README, settings, and code, and is not copied into the notes.
The main readers are AI agents. So that agents read the notes before removing a setting or code or resetting it to the default, a short rule telling them so (a guardrail) is placed in a file that is read every session.
What goes into the notes and what goes elsewhere is in [Writing notes](./writing).

## What gets deployed

| Item | Location | Role |
|---|---|---|
| edit-maintainings skill | `.claude/skills/edit-maintainings/` | Rules for writing notes, and machine checks (`references/maintainings-checks.sh`) |
| Origin and design record | `.claude/skills/MAINTAINING/edit-maintainings.md` | The deployed version, a checklist of what to adapt to this repository after deployment, and design decisions |
| Notes | `MAINTAININGS/` (location decided after deployment) | The "why" of the code |
| Guardrail | Depends on the layout ([Layouts](./layouts)) | Tells the agent every session to read the notes before removing things, and where the notes may be referred to |

**The deployed skill belongs to that repository.** You modify it to fit the repository and use it that way (adapt).
That is why it is not installed in your home directory; this skill places it in each repository.

The skill's instructions and the design record are in English. The notes and the guardrail are written in the language chosen at deployment ([The language of the notes](./deploy#the-language-of-the-notes)).

## How to call it

Call `/setup-maintainings` in the repository you want to deploy to. **It runs only when you call it.**
Deployment places files in `.claude/skills/`, and in the layered layout it also changes things inside `.git/` and the pre-commit hooks, so Claude never calls it on its own in the course of work.

When called, it looks at the state and does one of the following.

- **First deployment** — Asks about the layout (how the notes are kept; [Layouts](./layouts)), the disclosure, and the language of the notes, places the files, and carries on through adapting them to the repository ([First deployment](./deploy))
- **Update** — If already deployed, places the new version of the template (the set of files this skill carries and deploys from) in an inbox (`_version-<version>/`) and takes it in following the change log ([Taking in updates](./update))
- **Overlay the notes** — In a repository with the layered layout (the notes kept in a separate repo), overlays the notes from the notes repo onto a clone or worktree that doesn't have them yet ([Team members and worktrees](./team))

It targets the repository root. Even if you call it in a subdirectory, it deploys at the root.

## Using the deployed skill

The deployed edit-maintainings runs when, during work, you ask something like "keep this finding" or "record how we got here."
Even if you don't name the notes, it is used whenever the "why" of maintaining the code should be kept.
The rules for writing are in [Writing notes](./writing).

## More details

- [Disclosure](./disclosure) — whether identifying terms may be written in the notes
- [Layouts](./layouts) — the standard layout and the layered layout
- [First deployment](./deploy)
- [Taking in updates](./update)
- [Team members and worktrees](./team)
- [Writing notes](./writing)
