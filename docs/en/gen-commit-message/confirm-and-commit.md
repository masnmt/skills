# Confirmation and committing

## Reading the confirmation

There is only one confirmation. The full message and what goes into the commit appear together.

```
Goes into this commit: 2
  M path/to/a
  A path/to/b

Not this time: 1
  M path/to/c

Type OK to commit with this message.
If anything needs fixing, tell me what to change.
```

- The list is the state reread just before the confirmation is shown
- If the contents of files going into the commit change between showing the confirmation and typing OK (edited in an editor, etc.), it stops without committing and shows the confirmation again. Editing files that are not going into the commit does not stop it
- If you type what you want fixed, it fixes the message and shows the confirmation again
- If any file is in conflict, it does not show the confirmation and asks you to resolve the conflict first

## Untracked files

- Files created by that session's work are included without asking
- For untracked files of unknown origin, it asks before the confirmation whether to include them

### The list when there are many

In "Not this time", a directory with more than 20 untracked files is folded into one line.
The number in the heading counts files, including the folded ones. "Goes into this commit" is never folded.

```
Not this time: 1633
  ? .tool/ (1631 untracked files, folded)
  ? memo.txt
  ? src/new1
```

You can change the number at which folding starts in your git config. `0` turns folding off.

```sh
# In all your repositories, fold when there are more than 50
git config --global gen-commit-message.foldUntracked 50

# In this repository only, list everything without folding
git config gen-commit-message.foldUntracked 0
```

The setting affects only your machine and does not go into any commit. If you set both, the repository's value wins.

## Splitting commits (bundles)

When not every change hangs from a single "why", it proposes splitting them. Each unit of the split is called a "bundle".

- What it checks is **whether "why this commit" can be said in one sentence**. If not, several commits are inside
- When the title takes the form "Do A and do B", it checks whether B is part of A or independent work
- **If you might want to revert only one of them, it splits them.** The criterion is being able to undo just one later

```text
This contains 2 subjects. I propose splitting them.

  Bundle 1: Resolve lint warnings (foo.sh, bar.sh)
            → amend to the previous commit 1a2b3c4
  Bundle 2: Remove the unused module (baz.el)
            → new commit
```

- The order of the proposal is the order of the commits
- If you want one commit, say so and it makes one
- When one file spans several bundles, it commits split by hunk (a hunk bundle).
  Before moving on, it checks the index after applying them, to see that the split hunks landed where intended
- It can split even when changes for two bundles are mixed on the same line. It does not rewrite the file in the working tree; it builds only what goes into the commit (the index)

## Amend

If the change continues or polishes the previous commit, or fixes a bug in it found on the spot, it proposes amend.

- If the previous commit is already pushed, it says so and lets you choose between a new commit and amend.
  Amending needs a force push
- There is at most one amend bundle, and it is committed first

## How it commits

- The message is passed through a heredoc. `git commit -m` is not used (backquotes would run as commands)
- A message whose title is not one line, or whose line after the title is not blank, stops without committing
- When split, it checks the number of files that went in after each commit

## Layered repos

Another git repository may be layered on the same working tree.
Examples are the notes skill's layered layout (operated with `git mt`) and [git-dupe](https://github.com/BrianWeiHaoMa/git-dupe) (`git dupe`).
That repo's changes do not show up in the main repo's `git status`.

- **When reading the diff, it looks for layered repos on its own.** It finds a git dir (the directory where git keeps history) under `.git/` that points to the same working tree,
  and if there is an alias pointing to it (`git mt`) or git-dupe, it reads the state and diff through that operation
- If the main repo's `.gitignore` has a negated pattern (`!.env.example`, etc.), the main repo's files can show up as untracked in the layered repo.
  It narrows them down to the layered repo's own files, and does not mix the others into the confirmation list
- A layered repo's changes form that repo's bundles. One commit cannot span two repos.
  If they share a subject with a bundle in the main repo, they are lined up as the same subject
- The confirmation covers all repos at once, with a message and a list for each repo
- The main repo's bundles are committed first and the layered repo's after. It commits by passing paths and does not use `-a`
- The author of a layered repo's commit is the one in that repo's config (`user.name` and `user.email`) if it has one, and otherwise the main repo's author. A layered repo does not read the main repo's `.git/config`.
  If this differs from the author a manual commit in that repo would get, it adds a line to the confirmation. It does not write into the layered repo's config
- Tools that keep the git dir outside the working tree (git-side, vcsh, etc.) cannot be found. If the repository's instructions (CLAUDE.md, etc.) point to one, it is handled the same way

## Hook failures

If a hook such as pre-commit stops the commit, it shows the output as is and asks what to do.
**It never adds `--no-verify` on its own.** Only the user can decide whether to skip hooks.
