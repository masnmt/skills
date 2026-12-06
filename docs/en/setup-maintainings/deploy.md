# First deployment

Calling `/setup-maintainings` in a repository where edit-maintainings has not been deployed yet starts the first deployment.

## What you are asked

You are asked for the layout first, and then for the disclosure only when it deploys (the standard or layered layout). Neither answer is decided for you.

- **Layout** — choose one of these three ([Layouts](./layouts))
  - Standard layout. When the notes may go into the same history as the code
  - Layered layout (you prepare a private repo for the notes). For a public repository, or when you don't want to clutter an existing repository
  - **Join the team's notes repo** — If someone has already started using this repository with the layered layout, it overlays the notes instead of deploying ([Team members and worktrees](./team)).
    A local clone can't tell whether that is the case, so this option is always offered
- **Disclosure** — whether the repository is public (or will be) or not ([Disclosure](./disclosure)).
  If you choose "Join the team's notes repo," you aren't asked, because nothing is deployed

## Deployment script

Based on your answers, it runs the deployment script bundled with the skill.

- Places `.claude/skills/edit-maintainings/` (the skill itself) and `.claude/skills/MAINTAINING/edit-maintainings.md` (the origin and design record)
- Puts the disclosure paragraph into the "what not to write" (書かないもの) section of `references/step2-write.md`
- In the layered layout, creates the notes layer's git dir and changes `.git/info/exclude`, the `git mt` alias in `.git/config`, and two pre-commit hooks (what each one means is in "Terms on this page" in [Layouts](./layouts)).
  It writes nothing into what the original repository (the public side) tracks. If the public side already has notes files or mentions of the notes, it stops and gives the reason

## Post-deployment checklist

Claude carries straight on with the "next steps" (次にやること) in the script's output.
They are the checklist in `.claude/skills/MAINTAINING/edit-maintainings.md`.

- Add the guardrail (`CLAUDE.md` in the standard layout, `.claude/rules/maintainings.md` in the layered layout)
- Decide where `MAINTAININGS/` goes, and set it up if it doesn't exist (starting from `README.md`)
- Set up a mechanism that enforces the rule on where the notes may be referred to (the standard layout writes a test; the layered layout already has the hook)
- Check that the conventions the check script assumes match how this repository writes things
- Last, in the layered layout, add the notes repo as a remote, delete the checklist, and then make the first commit in the notes layer.
  The checklist belongs to the notes layer too, so if it were left in place it would go into that commit. Pushing is listed in the report as work left for you

You are asked about things that depend on the repository's circumstances, such as where `MAINTAININGS/` goes and the URL of the notes repo.

**Commits and pushes happen only after confirmation.** In the standard layout, the placed files are committed on the public side; in the layered layout, they are committed with `git mt`.

## Report

At the end, it reports what it placed, the hooks it installed, the alias it added to `.git/config`, and whether it committed.
The work left for you (pushing, telling team members, the rest of the checklist) is listed last.
