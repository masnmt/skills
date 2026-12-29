# Layout: layered (notes kept in a separate private repo, overlaid on the public repo's working tree)

This file collects only the rules that change with how the notes are kept (the layout).
The version for the chosen layout is placed here at deployment, so the other `references/` point to this file whatever
the layout is.

## How this layout works

**A separate git repository that holds only the notes (the notes layer) is overlaid on the public repo's working tree.**
"Public side" means the original repository, even when it is not public.
The notes layer's git dir is `.git/layers/maintainings.git` (in a worktree,
`.git/layers/worktrees/<worktree name>.git`), and it uses the same working tree as the public repo.
The notes layer owns every `MAINTAININGS/`, `.claude/rules/maintainings.md`, `.rgignore`, this skill
(`.claude/skills/edit-maintainings/`), and its design record.
`.git/info/exclude` hides them from the public repo, so they are not published.
The notes layer sees nothing but its own files (`info/exclude` in its git dir).
`rg` searches the notes too, because `.rgignore` includes them again (`.claude/rules/maintainings.md` is in a hidden
directory, so only with `--hidden`).

**Never let both layers hold the same path.** They would overwrite each other on every checkout.

## Guardrail file

**`.claude/rules/maintainings.md` at the repository's root.**
The notes layer owns it, and Claude Code loads it every session, so it works even while the skill is not called.
Put these two in it.

- The guardrail (its text is in "Guardrail text" below)
- Pointers from a rule to the section with its grounds

**Write nothing that mentions the notes in the public side's CLAUDE.md.**
Rules that may be public can go in CLAUDE.md, but without a pointer to their grounds; put only the pointer here
(as in `` The grounds for "Test DB" in CLAUDE.md are in `MAINTAININGS/common.md`, "Test DB" ``).
Rules that should not be public go here as a whole.

**Write pointers from the repository's root:** `` `MAINTAININGS/common.md`, "Test DB" `` or
`` `apps/web/MAINTAININGS/form.md`, "Confirmation screen" `` in English,
`` `MAINTAININGS/common.md` の「テストの DB」 `` in Japanese
(the link form, `[...](apps/web/MAINTAININGS/form.md)` followed by the same quotation, is also fine).
Check 8 in Step 3 matches this form.
Leaving out the path from the root falls outside the net and breaks silently on a rename.

## Guardrail text

@GUARDRAIL@

## Reference discipline

**The existence of the notes must not appear anywhere in files tracked on the public side.**
That means the word `maintainings` (in any case) appears neither in the paths nor in the contents of tracked files.
Every file the notes layer owns has the word in its path or contents, so this also stops them from getting mixed into the
public side.
The public side's pre-commit hook stops it (a copy of `.claude/skills/edit-maintainings/layer/pre-commit.sh`).
To check without committing, run `.claude/skills/edit-maintainings/layer/pre-commit.sh --worktree`.
This skill's checks do not look at it (so as not to duplicate the hook).

**In the other direction, only its own files go into the notes layer.**
The notes layer's pre-commit hook (a copy of `layer/layer-pre-commit.sh`) stops commits of paths that are not in the list
of owned files.

## Setting up enforcement

`layer/attach.sh` has installed two hooks: `.git/hooks/pre-commit` on the public side, and `hooks/pre-commit` in the notes
layer's git dir.
If git runs another pre-commit hook (one was already there, or `core.hooksPath` points elsewhere), `attach.sh` leaves it alone,
places the copy as `hooks/pre-commit-layer` in the same git dir, and prints a note. **Until that hook calls the copy, nothing
stops a mention of the notes from being committed on the public side.** Tell the user, and offer to add this line right after
the first line of that hook (before any `exit`):

```sh
h=$(git rev-parse --git-common-dir)/hooks/pre-commit-layer; [ ! -x "$h" ] || "$h" || exit 1
```

- It is the user's hook, so add the line only after they agree. If they have not answered, do not wait: go on, take this item off
  the checklist, and list the line in the report as work left for the user
- If that hook is a file the public side tracks (`.githooks/`, etc.), adding the line is a commit on the public side. The line does not
  have the word `maintainings`, so the check passes, and it does nothing for people without the notes
- If that hook is not a shell script, call the copy in the same way in its language, or from the tool's configuration
- After adding it, confirm that a commit mentioning the notes is stopped, in a disposable clone. `attach.sh --init .` updates the copy
  and no longer prints the note

## Before writing

**Bring the notes layer up to date with its remote before going to Step 1.**
The notes layer is a separate repo, so pulling the public side does not update it.
Notes are also pushed from other environments. Writing while behind means deciding from old guardrails and notes, and
repeating fixes the remote already has (noticed only when `git mt push` is rejected as non-fast-forward).

1. Run `git mt fetch`, then look at `git mt status -sb`
2. If it is behind, update with `git mt pull --rebase --autostash` before going to Step 1 (it puts unpushed commits and
   uncommitted notes back on top of the remote).
   If it conflicts, stop and tell the user
3. If there is no remote, or fetching fails (authentication or network), write in the report that it could not be brought up
   to date, and go on

## Committing notes

**Changes to the notes appear neither in the public side's `git status` nor in the git state Claude Code sees.**
Commit them with `git mt` (an alias that points to the notes layer, set in the public side's `.git/config`):
`git mt status` / `git mt add <path>` / `git mt commit` / `git mt push`.
**Do not add in bulk with `git mt add .` or `-A`.**
Negated patterns in the public side's `.gitignore` (`!.env.example`, etc.) are stronger than the notes layer's exclude, so
files tracked on the public side can show up as untracked in `git mt status`.
Adding in bulk takes them in too (the notes layer's hook stops the commit).
The notes layer cannot hide them.
If the negated pattern is there only to bring back a file the public side already tracks (a `.gitignore` with just `*` and
`!.gitignore`, etc.), deleting that line on the public side makes them disappear.
Git does not ignore files that are already tracked, so they stay tracked (adding the same thing anew needs `git add -f`).
It becomes a commit on the public side, though, and the documentation of an imported asset may ask for that line, so ask the
user whether to delete it.
Notes cannot go into the same commit or PR as the code.
Share them with the team by pushing to the notes layer's remote (a private repo).
In Step 3, "After moving text from an existing document", read `git diff` as `git mt diff` when the source is owned by the
notes layer (`.claude/rules/maintainings.md`, etc.).

## Keeping it intact

- **Running `git clean -fdx` on the public side deletes the notes too.** The public side sees them as ignored files.
  Committed ones come back with `git mt checkout -- .`, but uncommitted drafts are lost
- **Do not `git add -f` notes on the public side.** The pre-commit hook stops it, but `--no-verify` lets it through
- **A new `git worktree add` has no notes.** To use them there, run `attach.sh <path to the worktree>` from a clone of the
  notes repo, the same way as "Adding a team member" below.
  The deployment script and `attach.sh --init` stop, so as not to create an empty notes layer
- **`git worktree remove` does not delete a worktree's notes layer.** To avoid losing unpushed notes, it is kept in
  `.git/layers/worktrees/<name>.git`, not in `.git/worktrees/`.
  Delete it by hand when it is no longer needed. A new worktree with the same name takes it over
- **After `git worktree move`, `git mt` does not work** (the notes layer points to the old location).
  Run `.claude/skills/edit-maintainings/layer/attach.sh --init .` in the new location to fix it

## After deploying

The checklist after deployment points here.
**The checklist is owned by the notes layer too, so delete it before the first commit.**
Deleting it after the commit takes another commit and push.

1. Add the notes repo (private) as the remote (`git mt remote add origin <notes repo>`).
   Creating the notes repo is up to the user; if there is none, say so and have them prepare it (the remote can be added later).
   Then compare the notes layer's branch (`git mt symbolic-ref --short HEAD`) with the notes repo's default branch
   (`git mt ls-remote --symref origin HEAD`; it prints nothing for an empty repo).
   If they differ, change it before the first commit with `git mt symbolic-ref HEAD refs/heads/<default branch>`.
   A member's clone checks out the default branch, so pushing only another one leaves their clone empty
2. Delete the finished items of the checklist (this one too; when all are done, delete the whole subsection)
3. Make the first commit in the notes layer. Add the owned files that `git mt status` shows as untracked, by path
   (`git mt add <path>...`, then `git mt commit`).
   Do not use `git mt add .` ("Committing notes").
   If `attach.sh` printed a note about the author, pass the public side's author for this commit only, without asking:
   `git mt -c user.name="$(git config user.name)" -c user.email="$(git config user.email)" commit`.
   Do not write it into the notes layer's config. Say in the report which author was used, and give the two commands in the
   note as work left for the user (they need them before committing notes by hand)

What happens after the first commit does not go in the checklist; list it in the report as work left for the user.

- Pushing to the notes repo (`git mt push -u origin HEAD`)
- Telling the team members about "Adding a team member" below

## After taking in an update

The update procedure (`_version-<version>/UPDATE.md`) points here.

- If you took in scripts in `layer/`, run `.claude/skills/edit-maintainings/layer/attach.sh --init .` to reinstall the hooks
- Confirm that `.claude/skills/edit-maintainings/layer/pre-commit.sh --worktree` passes
- Commit what you took in with `git mt` (it does not appear in the public side's `git status`)
- If the update changed `layer/`, tell the user to have the team members run `attach.sh --init .` too after it is pushed.
  The hooks are copies, so `git mt pull` does not replace them (an old copy prints a note on every commit)

## Adding a team member

How a member who can read and write the notes repo (private) overlays the notes layer on their own clone of the public repo.

1. Clone the notes repo to a temporary place (`git clone <notes repo> <temporary directory>`)
2. Run `.claude/skills/edit-maintainings/layer/attach.sh` in it, passing the root of your clone of the public repo
3. Delete the temporary directory (it was only the source of the notes and is not used afterwards)

If the public side's working tree already has a file at the same path, `attach.sh` stops without changing anything.
