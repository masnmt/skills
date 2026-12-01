# Committing layered repositories too

Another git repository may be layered on the same working tree.
A layer that holds only notes (operated with an alias such as `git mt`), git-dupe (`git dupe`), and so on:
**that repository's changes do not appear in the main repository's `git status`.** If you miss them,
only those changes are left out of the commit.

Follow this document for each line `overlay-repos.sh` printed (`<op>\t<git dir>`).
`<op>` is the head of the command that operates that repository (`git mt`, `git dupe`).

**If `<op>` is empty, first check whether the repository's instructions (CLAUDE.md, `.claude/rules/`)
say how to handle it.** If not, tell the user that repository exists, and ask whether to include it
in the commit and how to operate it.
Tools that keep the git dir outside the working tree (git-side, vcsh, etc.) do not show up in
`overlay-repos.sh`. If the repository's instructions point to one, handle it the same way.

## Reading the state

**Read a layered repository's state and diff with its own operation.**

```bash
<op> status -uall
<op> diff HEAD --stat
<op> diff HEAD
```

**Do not read it with plain `git status` pointed at its `GIT_DIR`.**
For tools like git-dupe that narrow `status` to their own files, plain git shows every file in the
working tree as untracked.

## Bundles and messages

- **One commit cannot span two repositories.** A layered repository's changes form that repository's bundles
- If they share a subject with a bundle in the main repository, line them up as the same subject
  (a code change and the notes that record its why, etc.).
  The criteria for splitting are the same as in the main repository
- Match the style (`references/commit-style.md`) per repository. Read its recent commits with `<op> log`
- Decide amend per repository too. Check whether it is pushed with `<op> branch -r --contains HEAD`
- Untracked files are handled as in the main repository. To include one, add it with `<op> add <path>`

## Confirmation

**Confirm all repositories together, once.** Show the message and the list per repository.

For a layered repository's list, copy the output of `<op> status --short -uall` instead of
`read-status.sh`, and show which entries go into that bundle.
`read-status.sh` reads only the main repository's state.

Take the fingerprint of a layered repository's bundle against that repository before showing the
confirmation, and pass it to `--expect` when committing. `D` and `W` are as in "Committing" below.

```bash
GIT_DIR="$D" GIT_WORK_TREE="$W" "<skill directory>/references/fingerprint.sh" <bundle paths>
```

## Committing

Commit the main repository's bundles first and the layered repository's bundles after.

For a commit with paths, run `commit.sh` pointed at the layered repository.
Take `GIT_DIR` and `GIT_WORK_TREE` from that repository's operation.

```bash
D=$(<op> rev-parse --absolute-git-dir)
W=$(<op> rev-parse --show-toplevel)
GIT_DIR="$D" GIT_WORK_TREE="$W" "<skill directory>/references/commit.sh" --expect <bundle fingerprint> -- <bundle paths> <<'MSG'
(bundle title)

(bundle change details and notes)
MSG
```

- **Always pass paths.** Use neither `-a` nor `-A`.
  From the layered repository's plain git, even the main repository's files can look changed or untracked
- The layered repository's pre-commit hook runs as is (a hook that stops paths it does not own, etc.).
  If it stops, show the output and ask what to do, as with the main repository
- **If bundles split inside one file, follow "Hunk bundles" in `references/commit-amend.md`.**
  Run `apply-hunks.sh` and `commit.sh` with the same `GIT_DIR` and `GIT_WORK_TREE`.
  Empty the index and take the hunks again with that repository's operation
  (`<op> reset -q`, `<op> diff HEAD -U0 -- <file>`)
- Check the file count with `<op> show --stat --oneline HEAD | tail -1`

## After committing

- Run `simplify-range.sh` only in the main repository
- Do not push. The user pushes the layered repository too
