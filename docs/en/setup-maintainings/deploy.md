# First deployment

Calling `/setup-maintainings` in a repository where edit-maintainings has not been deployed yet starts the first deployment.

## What you are asked

You are asked for the layout first, and then, only when it deploys (the standard or layered layout), for the disclosure and the language of the notes. None of the answers is decided for you.
If you leave one out, you are asked again before the deployment starts, even when a value was proposed.

- **Layout** — choose one of these three ([Layouts](./layouts))
  - Standard layout. When the notes may go into the same history as the code
  - Layered layout (you prepare a private repo for the notes). For a public repository, or when you don't want to clutter an existing repository
  - **Join the team's notes repo** — If someone has already started using this repository with the layered layout, it overlays the notes instead of deploying ([Team members and worktrees](./team)).
    A local clone can't tell whether that is the case, so this option is always offered
- **Disclosure** — whether the repository is public (or will be) or not ([Disclosure](./disclosure))
- **The language of the notes** — English or Japanese. It proposes one from the language of the existing CLAUDE.md and README (see "The language of the notes" below)

If you choose "Join the team's notes repo," you aren't asked about the disclosure or the language, because nothing is deployed.

## The language of the notes

What goes into people's documents is written in the language you choose.

- `MAINTAININGS/README.md`, and the notes written from then on
- The guardrail (the rules added to `CLAUDE.md` or its equivalent)

The language also decides the form of references and the name of the section that comes last.

| | English | Japanese |
|---|---|---|
| <span class="nowrap">Reference to a section</span> | ``[`common.md`](common.md), "Test DB"`` | ``[`common.md`](common.md) の「テストの DB」`` |
| <span class="nowrap">Last section</span> | Not yet decided | まだ決まっていないこと |

**The deployed skill's instructions and the design record are in English either way.** They are mostly read by the agent, so there is no version per language.
You can make requests in English or Japanese. Questions and reports come in the language of the conversation, whatever the language of the notes.

To change it later, call `/setup-maintainings` in the deployed repository and tell it so.
Only the parts of the skill and the guardrail that depend on the language are replaced. Existing notes aren't translated unless you ask.

## Deployment script

Based on your answers, it runs the deployment script bundled with the skill.

- Places `.claude/skills/edit-maintainings/` (the skill itself) and `.claude/skills/MAINTAINING/edit-maintainings.md` (the origin and design record)
- Puts the disclosure paragraph and the rules for the language of the notes into "What not to write" and "Language" in `references/step2-write.md`
- In the layered layout, creates the notes layer's git dir and changes `.git/info/exclude`, the `git mt` alias in `.git/config`, and two pre-commit hooks (what each one means is in "Terms on this page" in [Layouts](./layouts)).
  It writes nothing into what the original repository (the public side) tracks. If the public side already has notes files or mentions of the notes, it stops and gives the reason

## Post-deployment checklist

Claude carries straight on with the work under "Next:" in the script's output.
It is the checklist in `.claude/skills/MAINTAINING/edit-maintainings.md`.

- Add the guardrail (`CLAUDE.md` in the standard layout, `.claude/rules/maintainings.md` in the layered layout)
- Decide where `MAINTAININGS/` goes, and set it up if it doesn't exist (starting from `README.md`)
- Set up a mechanism that enforces the rule on where the notes may be referred to (the standard layout writes a test; the layered layout already has the hook)
- Check that the conventions the check script assumes match how this repository writes things
- Last, in the layered layout, add the notes repo as a remote, delete the checklist, and then make the first commit in the notes layer.
  The checklist belongs to the notes layer too, so if it were left in place it would go into that commit. Pushing is listed in the report as work left for you

In the layered layout, two things are checked before the first commit.

- **The branch name** — The notes layer's branch takes its name from the git setting `init.defaultBranch`, or is `main` if that isn't set.
  If you push a branch whose name differs from the notes repo's default branch, a team member's clone checks out nothing
- **The author of the commits** — The notes layer is a separate repository, so it doesn't inherit a `user.name` and `user.email` that are set only in the `.git/config` of the original repository (the public side).
  In that case only the first commit is made with the public side's author, and the report shows the settings you need before committing by hand. They aren't written for you

You are asked about things that depend on the repository's circumstances, such as where `MAINTAININGS/` goes and the URL of the notes repo.

**Commits and pushes happen only after confirmation.** In the standard layout, the placed files are committed on the public side; in the layered layout, they are committed with `git mt`.

## Report

At the end, it reports what it placed, the hooks it installed, the alias it added to `.git/config`, the language of the notes, and whether it committed.
The work left for you (pushing, telling team members, the rest of the checklist) is listed last.
