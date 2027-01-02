# Usage

This skill deploys into a repository a way to add features with 11 roles.
After deploying, you call `/run-agent-graph` in that repository.

## Installation

The steps to install all the skills at once are in [Installation](/en/guide/install). To install only this skill:

```sh
npx skills add masnmt/skills --skill setup-agent-graph -g
```

**Install it into your home directory with `-g`.** It places things in other repositories, so if you install it into a project, the skill itself becomes tracked files of that repository.

## Deploying

Call `/setup-agent-graph` in the repository you want to deploy to. **It runs only when you call it.**

1. It tells you what is placed and where, and asks whether to deploy
2. It places the files in `.claude/` at the root of the repository. Even if you call it in a subdirectory, it deploys at the root
3. It reads CLAUDE.md and the existing `.claude/`, and if something contradicts the rules of the roles, it shows how it would change them and gets your confirmation
4. It commits after you confirm. It does not push

**If an agent or a skill with the same name already exists, it stops without placing anything.** It never overwrites or renames one without asking.

It does not ask here how to run E2E, where the notes go, or what the commit conventions are. The verifying role checks them in the preparation of the first `/run-agent-graph`.

## What is placed

| Item | Location | Role |
|---|---|---|
| Definitions of the 11 roles | 11 files in `.claude/agents/` | What each role takes on, what it checks, and the form of its report |
| The map | `.claude/skills/workflow-map/` | Stages, roles, and the rules for handoffs and for sending work back. Every role reads it when it starts |
| run-agent-graph skill | `.claude/skills/run-agent-graph/` | Rules for the "orchestrator", which launches the roles, asks the questions, and decides pass or fail |

**What is deployed belongs to that repository.** You may change it to fit the repository.
When you do, add one line with the file name and the reason to `.claude/skills/run-agent-graph/ADAPTATIONS.md`, so that the change is kept when an update is taken in.

## Using it

```text
/run-agent-graph <what to make or fix>
```

**Trying one small change first is recommended.** The results of preparation (how to run E2E, the place for notes, the commit conventions, and so on) are saved, and from the next feature on you are not asked the same things.

If it says a role cannot be launched, restart Claude Code in that repository's folder.

How it goes and what you are asked on the way are in [How a feature is added](./run).

## Updating

What was deployed may have been changed, so a new version of the template (the set of files this skill carries and deploys from) is **not written over it; it is taken in following the changelog.**

1. Update this skill with `npx skills update setup-agent-graph -g`
2. Call `/setup-agent-graph` in the repository you deployed to
3. If the template is newer, the full new version is placed in `.claude/skills/run-agent-graph/_version-<version>/`, and Claude takes it in following the `UPDATE.md` inside

| State when called | What it does |
|---|---|
| The template is newer | Places the new version and applies only the changes after the current version. Changes listed in `ADAPTATIONS.md` are kept |
| Same version | Nothing. If there is an update not taken in yet, or a role definition that is gone, it tells you |
| What is deployed is newer | This skill is out of date. Update the skill, then call it again |

If the first number of the version (MAJOR) changed, it stops and asks you before taking it in.

## Removing it

Delete the 11 files in `.claude/agents/`, and `.claude/skills/workflow-map/` and `.claude/skills/run-agent-graph/`.
If you do not need the records of the work, delete `.agent-work/` too.

## More details

- [How a feature is added](./run)
- [Using them together](/en/guide/combine)
