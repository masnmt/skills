# Committing layered repositories too

Another git repository may be layered on the same working tree.
A layer that holds only notes (operated with an alias such as `git mt`), git-dupe (`git dupe`), and so on:
**that repository's changes do not appear in the main repository's `git status`.** If you miss them,
only those changes are left out of the commit.

Follow this document for each line `overlay-repos.sh` printed (`<op>\t<git dir>`).
`<op>` is the head of the command that operates that repository (`git mt`, `git dupe`,
`git --git-dir='<git dir>'`).

`git --git-dir='<git dir>'` appears when no alias definition contains that git dir's path.
An alias that builds the path when it runs (`git mt` in a linked worktree) does not match.
It is plain git on that repository and works, because the repository has its own `core.worktree`.
If the repository's instructions name another operation for it, use that one.
`overlay-repos.sh` only reads alias definitions and never runs them.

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

If that repository has no commits yet, `<op> diff HEAD` fails. Use
`<op> diff "$(<op> hash-object -t tree /dev/null)"` instead.

The main repository's files can show up as untracked in `<op> status`. A negated pattern in a
`.gitignore` (`!.env.example`, etc.) is stronger than the exclude file that hides them from the layered
repository. List only the layered repository's own untracked files with this:

```bash
<op> status --porcelain -uall | sed -n 's/^?? //p' |
  git -C "$(git rev-parse --show-toplevel)" -c core.quotepath=false check-ignore --stdin
```

The main repository ignores what belongs to the layered one, so what it does not ignore is its own.
No output (exit 1) means there is no untracked file to include.
**There is nothing to commit in the layered repository only when both this and `<op> diff HEAD --stat` are
empty.** `diff` alone misses new files.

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

For a layered repository's list, copy these instead of the output of `read-status.sh`, and show which
entries go into that bundle. `read-status.sh` reads only the main repository's state.

- Tracked changes: the output of `<op> status --porcelain -uno`
- Untracked files: `?? ` and each path from the command in "Reading the state". Do not copy the output of
  `<op> status -uall`; the main repository's files can be in it

Take the fingerprint of a layered repository's bundle against that repository before showing the
confirmation, and pass it to `--expect` when committing. `D` and `W` are as in "Committing" below.

```bash
GIT_DIR="$D" GIT_WORK_TREE="$W" "<skill directory>/references/fingerprint.sh" <bundle paths>
```

**Settle each layered repository's author before showing the confirmation.** Use the author in that
repository's own config (`--local`) if it has one, otherwise the main repository's.
A layered repository does not read the main repository's `.git/config`. With the author set only
there, its commit stops with `Author identity unknown`; with another author in the global config,
the commit silently goes in under that one.

```bash
N=$(<op> config --local user.name || git config user.name)
E=$(<op> config --local user.email || git config user.email)
printf '%s <%s>\n%s <%s>\n' "$N" "$E" "$(<op> config user.name)" "$(<op> config user.email)"
```

The first line is the author passed when committing; the second is the one a commit with `<op>`
by hand would use (` <>` when there is none). If they differ, add one line after that repository's
list. With `git mt` as `<op>`, the first is for no author, the second for another author:

```
作者は元の repo と同じ Main User <main@example.com> にする。git mt の config には作者が無く、手で git mt commit するなら user.name と user.email の設定が要る
作者は元の repo と同じ Main User <main@example.com> にする。git mt の config だけでは Other <other@example.com> になり、手で git mt commit するとそちらで入る
```

In English: "Author: Main User <main@example.com>, as in the main repository. git mt's config has no
author; to commit with git mt by hand, set user.name and user.email." /
"Author: Main User <main@example.com>, as in the main repository. git mt's config alone gives
Other <other@example.com>, which a commit with git mt by hand would use."

Do not write the author into the layered repository's config. Whether to set it is the user's call.

## Committing

Commit the main repository's bundles first and the layered repository's bundles after.

For a commit with paths, run `commit.sh` pointed at the layered repository.
Take `GIT_DIR` and `GIT_WORK_TREE` from that repository's operation, and pass the author settled in
"Confirmation" through `GIT_AUTHOR_*` and `GIT_COMMITTER_*`. Pass it even when the two lines matched;
the values are then the ones git would use anyway.

```bash
D=$(<op> rev-parse --absolute-git-dir)
W=$(<op> rev-parse --show-toplevel)
N=$(<op> config --local user.name || git config user.name)
E=$(<op> config --local user.email || git config user.email)
GIT_DIR="$D" GIT_WORK_TREE="$W" GIT_AUTHOR_NAME="$N" GIT_AUTHOR_EMAIL="$E" \
  GIT_COMMITTER_NAME="$N" GIT_COMMITTER_EMAIL="$E" \
  "<skill directory>/references/commit.sh" --expect <bundle fingerprint> -- <bundle paths> <<'MSG'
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
- Every `commit.sh` run against the layered repository gets the author variables, hunk bundles and
  amend included (amend keeps the commit's author and takes only the committer)
- Check the file count with `<op> show --stat --oneline HEAD | tail -1`

## After committing

- Run `simplify-range.sh` only in the main repository
- Do not push. The user pushes the layered repository too
