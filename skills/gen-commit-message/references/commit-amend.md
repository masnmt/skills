# Amend or a new commit, and how to commit

## Destination per bundle

For each bundle, check whether its subject is the same as the previous commit's.

| | Destination |
|---|---|
| Same subject | Continues what the previous commit wrote, polishes it, or fixes a bug found on the spot. Amend |
| Different subject | A change in another area, work started for another reason. New commit |

**At most one amend bundle.** If two or more bundles share the previous commit's subject, they share
a subject with each other too, so merge them into one. The decision to split them was the mistake.

With two or more bundles, add the chosen destination to the proposal in `references/split-proposal.md`.

If there is no amend bundle, skip "Already pushed?" and "Reviewing the message" and go to "Committing".

## Already pushed?

```bash
git branch -r --contains HEAD
```

**Do not decide by `@{u}` or by whether an upstream is set.** What matters is whether this commit has
reached a remote, which has nothing to do with whether an upstream is configured. Just adding or removing
that setting would flip the answer while the commit stays put (measured).

- **No output**: not on any remote-tracking branch. Propose amend as is
- **Output**: already pushed. **State the fact and let the user choose**

```text
直前のコミットは origin/skills に push 済みです。
amend すると履歴が分岐し、force push が要ります。

  1. 新しいコミットにする
  2. amend する
```

In English:

```text
The previous commit is already pushed to origin/skills.
Amending forks the history and needs a force push.

  1. Make a new commit
  2. Amend
```

**Do not silently fall back to a new commit.** Only the user can decide whether a force push is acceptable.
If a new commit is chosen, change that bundle's destination to a new commit.

**Remote-tracking refs can be stale, in either direction.** `git fetch --prune` fixes both, but it goes
to the network, so do not run it here.
**If the user mentions something relevant, trust that instead.**

| Actually | Local ref | Result |
|---|---|---|
| Pushed from another machine | Not known yet | No output → wrongly treated as unpushed |
| Remote branch deleted | Ref still there | Output → wrongly treated as pushed |

## Reviewing the message

**When amending, review the message too.** If the added changes cannot be traced from the title or the
change details, add them. Amending without that leaves no way to tell later what the commit did.

## Committing

Passing it to `commit.sh`, keeping the delimiter quoted, and reading a stop are the same as in SKILL.md,
"Passing the message".

**Pass each bundle's fingerprint, taken at the confirmation, with `--expect`.**
The first bundle's is the `fingerprint:` line of `read-status.sh`; the second and later were taken
before the confirmation (`references/split-proposal.md`, "Confirmation with two or more bundles").

**Commit the amend bundle first.** If another bundle is committed first, HEAD moves and the amend target
becomes that bundle.

**Always pass a message.** `--amend` alone opens an editor with the old message and stops in a
non-interactive run.

### One bundle, amending everything

```bash
"<skill directory>/references/commit.sh" --expect <fingerprint> --amend -a <<'MSG'
(title)

(change details and notes)
MSG
```

**Do not omit `-a` here.** Without it, **it exits 0 and looks successful**, but only the message is
rewritten and the changes stay in the working tree (measured). A new commit fails with
`no changes added to commit`, but amend does not show the failure.

### Two or more bundles, or excluding some files

For each bundle, **pass that bundle's paths to `git commit` itself.** Include deleted files, and for a
rename pass both the old and the new path.

A new-commit bundle:

```bash
"<skill directory>/references/commit.sh" --expect <bundle fingerprint> -- <bundle paths> <<'MSG'
(bundle title)

(bundle change details and notes)
MSG
```

An amend bundle:

```bash
"<skill directory>/references/commit.sh" --expect <bundle fingerprint> --amend -- <bundle paths> <<'MSG'
(bundle title)

(bundle change details and notes)
MSG
```

This form needs no `git add`. For tracked files, whether unstaged, deleted, renamed, or staged,
`-- <bundle paths>` alone puts the working tree version in. Only untracked files need adding, and they
were added before the confirmation per SKILL.md, "Untracked files" (with a hunk bundle, right before
committing that bundle). If one is missing, it exits 1 with
`pathspec ... did not match any file(s) known to git`.

Do not pass deleted or staged paths to `git add`. A single path that is in neither the index nor the
working tree (a staged deletion, a rename source) stops everything with `fatal: pathspec ... did not match`
(exit 128), and the other paths on the same line are not added either.

Put paths directly on the command line. Do not put them in a variable and pass `$paths`. If the Bash
tool's shell is zsh, an unquoted variable is not split and becomes one path (`'a b'`).
In zsh the name `path` is tied to `PATH`; assigning to it makes `git` itself unfindable.

**Do not omit `-- <bundle paths>`.** `git commit` without paths commits the whole index.
**`git add` only adds what to put in the index now and does not remove what is already there**, so if
another bundle was staged at the start, it goes into the same commit (measured).

**Do not use `-a` or `git add -A`.** Both pick up changes outside the bundle.

**Each of these mistakes exits 0, and nothing shows that the split did not happen.**
If the first `git status` already has `M ` (left column) or `A ` lines, the index is already dirty.

**If one file spans several bundles, this form cannot split it.** Follow "Hunk bundles" below.

### Hunk bundles (one file spans several bundles)

The path form above cannot split it. **`git commit` with paths commits those files from the working tree,
not the index** (the default `--only`), so even partially staged, the whole file goes in.
So for each bundle, apply its hunks to the index and commit **without paths**.

Repeat the following per bundle. The working tree keeps all the changes until the end, so stopping
midway loses nothing.

```bash
git reset -q                             # 0. empty the index (the working tree does not change)
git diff HEAD -U0 -- <file>              # 1. always take it again against the current HEAD
```

In step 2, copy only this bundle's hunks from step 1's output and pass them to `apply-hunks.sh`, per file.
Copying from the `@@` lines is enough; the file headers (`diff --git` `---` `+++`) are not needed.
Pass one file's hunks in a single call.

```bash
"<skill directory>/references/apply-hunks.sh" <file> <<'HUNKS'
@@ -4 +4 @@ line 3
-line 4
+line 4 bundle 1
HUNKS
```

If it ends with non-zero, the index is as it was before applying. Read the reason, fix the hunks, and
run step 2 again.

```bash
git add <other files of the bundle>      # 3. files that go in whole (including the bundle's untracked files)
git diff --cached                        # 4. stop here if it differs from what the bundle should be
```

In step 5, commit **without paths** (using the index as is). Run `commit.sh` on its own.
Pass the bundle's fingerprint to `--expect`. Without paths, it compares the files in the index.

```bash
"<skill directory>/references/commit.sh" --expect <bundle fingerprint> <<'MSG'
(bundle title)

(bundle change details and notes)
MSG
```

In step 6, only if `commit.sh` exited 0, run `git show --stat --oneline HEAD | tail -1` and check the
file count. If not 0, nothing was committed (SKILL.md, "Passing the message").

- **Do not skip step 0.** Committing without paths takes other bundles' changes in the index too
  (things staged from the start, untracked files added before the confirmation). Add other bundles'
  untracked files right before committing those bundles. New files that were staged become untracked
  again in step 0, so add them again in that bundle's step 3
- **Do not pass hunks to `git apply` directly.** git apply locates where to apply from the `+` side line
  numbers. If you take only some hunks from one diff, the skipped hunks' line shifts remain on the `+`
  side; insertions land in the wrong place, and replacing a line with common content (`}` etc.) hits a
  nearby different line. Both exit 0 (measured). `apply-hunks.sh` renumbers the `+` side for the kept
  hunks only and checks the index after applying
- **Do not `git add` a file you passed to `apply-hunks.sh`.** The part put in the index is overwritten
  by the whole working tree version. It exits 0, and nothing shows the split failed.
  Only files that go in whole may be `git add`ed (step 3)
- **In step 3, deletions and renames are staged by `git add` too.** Step 0 reset the index to HEAD, so
  deleted paths are still in the index. For a rename pass both the old and the new path
- **Take `git diff HEAD` again for each bundle.** `apply-hunks.sh` reads the `-` side as HEAD's line
  numbers. Committing the previous bundle moves HEAD's line numbers, so reusing hunks taken earlier
  shifts the `-` side. It stops if a `-` line differs from HEAD, but where identical lines are lined up
  it cannot tell
- **Split an `@@` into single lines only when adjacent lines belong to different bundles.** Even with
  `-U0`, consecutive changed lines form one hunk. When splitting, adjust only the `-` side start line and
  count. The `+` side is renumbered by `apply-hunks.sh`, so it need not match
- **Call the confirmation (`read-status.sh`) with `--index`.** The default mode builds the list assuming
  "the whole working tree goes in", which is false on this path
- For an amend bundle, make step 5 `commit.sh --amend`. **No paths here either**
- If subjects mix inside one hunk, or inside a new file, see the two sections below
- Only when you want checks to run against the commit's contents, align the working tree to the index with
  `git stash push --keep-index`, and restore with `git stash pop` after committing. **Not by default.**
  pop is a three-way merge and conflicts with adjacent changes

### When subjects mix inside one hunk

Like a hunk that rewrites a whole paragraph, the new lines themselves can contain two bundles' content.
Splitting into single lines does not help (there is nothing to split into).

**Rewrite the hunk's `+` lines to the content as of that bundle, and pass it to `apply-hunks.sh`.**
The script checks only the `-` lines (against HEAD), so the `+` lines need not match the working tree.

```bash
"<skill directory>/references/apply-hunks.sh" <file> <<'HUNKS'
@@ -2 +2 @@
-old text
+text with only bundle 1's change
HUNKS
```

Everything else is as in the steps above, `--expect` included. The next bundle's `git diff HEAD` shows
what is left between this content and the final one. Nothing checks the lines you wrote, so read them in
step 4 (`git diff --cached`).

**When many hunks are mixed, do not copy them by hand.** Make the whole file as of that bundle outside the
working tree, and take the hunks from it. Run this at the repository's root, with the path from the root.

```bash
T=$(mktemp -d); echo "$T"
git show "HEAD:<path>" > "$T/head"; cp "$T/head" "$T/bundle"
# edit $T/bundle to the content as of this bundle, then:
git diff --no-index -U0 "$T/head" "$T/bundle" | sed -n '/^@@ /,$p' |
  "<skill directory>/references/apply-hunks.sh" <path>
git cat-file blob ":<path>" | cmp - "$T/bundle"
```

- **Start from HEAD's content, not from a copy of the working tree file.** With `eol=crlf`, the copy has CRLF
  line endings and they go into the index, with exit 0 (measured)
- If the call that edits is separate, write out the directory it printed; `$T` does not carry over
- `cmp` prints nothing when the index has exactly what you made

**Do not rewrite the file in the working tree, not even for a moment.** Editors and tools that watch files
pick up the half-way version, and the working tree is the only original of the final one.

### When subjects mix inside a new file

`apply-hunks.sh` refuses a file that is not in HEAD (in a repository with no commits yet, that is every
file). Instead of steps 1 and 2, put the content as of that bundle straight into the index.
Run both commands at the repository's root, with the path from the root. The first prints the hash that
the second takes.

```bash
git hash-object -w --stdin --path=<path> <<'FILE'
(the whole file as of this bundle)
FILE
git update-index --add --cacheinfo "100644,<hash>,<path>"
```

- **Do not omit `--path`.** It applies that path's attributes. Without it, CRLF content of a file with
  `eol=crlf` goes in as CRLF (measured), and other filters are skipped too
- Use `100755` for an executable file
- Do not `git add` that file in step 3. For the next bundle it is in HEAD, so go back to the usual steps

## Checking that it went in as split

When split into two or more bundles, or when some files were excluded, **check the file count right
after each commit.** Run it in a separate call, after seeing `commit.sh` exit 0 (SKILL.md, "Passing the message").

```bash
git show --stat --oneline HEAD | tail -1
```

For a new commit it is the bundle's file count; for amend, the count including the previous commit's
files. If it does not match, it swallowed another bundle, so undo it. The index and working tree are
unchanged, so you can pass the paths again and recommit.

| What you just did | How to undo |
|---|---|
| New commit | `git reset --soft HEAD^` |
| Amend | `git reset --soft 'HEAD@{1}'` |

**Do not undo an amend with `HEAD^`.** It also undoes the commit that was amended, and its changes mix
into the index (measured). If nothing is pushed yet, neither undo loses anything.
