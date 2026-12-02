# Commit skill

**A skill for people who want to leave commits to Claude Code, but are stuck with messages that say only "what was done" and leave no way to trace the reason later.**

It splits commits into units that are easy to revert, checks whether a change should be added to the previous commit (amend), and commits after getting confirmation.

This documentation calls gen-commit-message the "**commit skill**".

## Common problems

- **`git log` is nothing but "Fix ..." and "Update foo.ts".** Even when `git blame` leads you there six months later, you cannot tell why it was changed
- **In one session, unrelated changes get mixed into one commit.** That hurts when you want to revert only one of them
- **The agent commits without checking which files go in.** Files still in progress or unrelated files slip in
- **`Co-Authored-By:` gets appended to the end of commits on its own.**

## What this skill does

**It splits commits into units that are easy to revert.** It checks whether every change hangs from a single "why", and if changes you might want to revert separately are mixed in, it proposes splitting them. Each unit of the split is called a "bundle".
Even when subjects are mixed within one file, it can split by hunk (one contiguous block of changes in a diff) ([Confirmation and committing](./confirm-and-commit)).

**Every time, it checks whether the change should be added to the previous commit (amend).** If the change continues or polishes the previous commit, or fixes a bug in it found on the spot, it proposes amend instead of a new commit.
It also checks whether the previous commit is already pushed; if so, it tells you a force push is needed and lets you choose whether to make a new commit instead.

```text
This contains 2 subjects. I propose splitting them.

  Bundle 1: Resolve lint warnings (foo.sh, bar.sh)
            → amend to the previous commit 1a2b3c4
            Continues "Introduce lint"; violations found on the spot
  Bundle 2: Remove the unused module (baz.el)
            → new commit
            No longer needed after a different approach was chosen; unrelated to bundle 1
```

## What you get

**It picks up why you changed things from the conversation and keeps it in the message.** What changed comes from the diff; why it changed comes from the conversation.
If neither the conversation nor the diff gives a reason, it does not fill one in by guessing.

```
Count only added lines toward the /simplify prompt

- Check the threshold against added lines only, not deleted ones, since deleted code is nothing to review
- Prefix the line counts in the output with + to show they are added lines
- Add tests that deletions alone do not prompt and rewrites prompt by their added lines
```

- **The title says what the repository is like after the change**, not what was done ("Fixed ...")
- **The format and language can be changed in the repository's CLAUDE.md.** Repositories that use Conventional Commits or write in a particular language get messages that follow the team's rules ([Matching the repository](./repo-style))
- **It always asks for confirmation before committing.** It lays out the full message and the files that go into the commit and those that don't, and does not commit until you type OK
- **It does not add attribution (trailing lines such as `Co-Authored-By:`), and shows the setting that stops it.** ([Handling attribution](./attribution))
- **When unpushed changes pile up, it prompts `/simplify` and `/code-review`.** It counts only added lines of code
- **It also commits other repos layered on the same working tree.** It finds repos whose changes do not show up in `git status`, such as [git-dupe](https://github.com/BrianWeiHaoMa/git-dupe) (`git dupe`), on its own, and commits them split by subject ([Confirmation and committing](./confirm-and-commit))

## Using it with the notes skill

Even with the [notes skill](/en/setup-maintainings/)'s layered layout (keeping only the notes in a separate repo, layered on the same directory), you can ask for all the commits at once.
It commits the code changes and the notes that record their "why" split by subject, and commits the notes through the alias that operates on them (`git mt`) ([Using them together](/en/guide/combine)).

## What to read next

- [Usage](./usage) — installation, how to invoke it, the flow
- [Evaluation](./evals) — results comparing runs with and without the skill
- [Installation](/en/guide/install)
