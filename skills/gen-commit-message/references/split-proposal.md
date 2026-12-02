# Proposing bundles

## Before proposing, find files that span bundles

**Do not decide subjects per file.** One file can hold several subjects.
**Once bundles are decided, compare the file lists of the bundles and name any file that appears in
more than one.** To find them, look at the subject of each hunk.

```bash
git diff HEAD -U0 -- <file> | grep -A1 '^@@'
```

Printing only `@@` and the first changed line is enough to tell what each hunk is about. If you find
them after proposing, both the bundles and their order have to be decided again.

## How to propose

**Show each bundle with its subject, destination, and why it is split off.** Without the reason the
user cannot judge. The destination (amend to the previous commit, or a new commit) is decided per
bundle with `references/commit-amend.md`.

```text
2 つの主題が入っています。分けることを提案します。

  束1: lint の指摘解消 (foo.sh, bar.sh)
       → 直前のコミット 1a2b3c4 に amend
       「lint を導入した」の続き。その場で見つかった違反
  束2: 未使用モジュールの撤去 (baz.el)
       → 新しいコミット
       別方針が決まって不要になったもの。束1 とは無関係

1 コミットにまとめる場合はそう言ってください。
```

In English:

```text
This contains 2 subjects. I propose splitting them.

  Bundle 1: Resolve lint warnings (foo.sh, bar.sh)
            → amend to the previous commit 1a2b3c4
            Continues "Introduce lint"; violations found on the spot
  Bundle 2: Remove the unused module (baz.el)
            → new commit
            No longer needed after a different approach was chosen; unrelated to bundle 1

If you want a single commit, say so.
```

Put the amend bundle first. The order of the proposal is the order of the commits.

**If there is no agreement, proceeding with one commit is fine.** Splitting is a proposal, not a requirement.
With one commit, decide the destination again for the whole change as one bundle.

Regrouping is not all-or-nothing. Moving just one bundle into its neighbor is also possible.

**If one bundle is left whose why cannot be written, offer three choices.** Get a one-line reason /
commit without a why (the change details would just restate the title, so it becomes a title-only
commit) / move it into a neighboring bundle.
**Do not pick one on your own** — each leaves a different history.

**If the same file spans several bundles, tell the user with the file name.** The procedure is in
`references/commit-amend.md`, "Hunk bundles", but it takes the effort of building a patch per bundle,
so the user may prefer one commit.

## Confirmation with two or more bundles

**Still confirm once.** Do not ask again per bundle. Put each bundle's message in its own fence,
side by side, and then show the files that go into each.

**Show the proposal and the confirmation in one message.** Follow the proposal with the messages and
the state, and commit all bundles on OK. Get agreement on the proposal first only when the split
itself is waiting on the user's judgment (a bundle whose why cannot be written, or choosing amend on
something already pushed).

**`read-status.sh` is exact only for the first bundle.** The index holds only one bundle, so the
second and later are "what is planned to go in". Say which is which.

**Take the fingerprints of the second and later bundles before showing the confirmation, and keep them.**
`read-status.sh` prints the first bundle's. Take the others with the command below (for a hunk bundle,
pass all of that bundle's files). Pass each to `commit.sh --expect` when committing. If the contents
changed after the confirmation, it stops at that bundle.

```bash
"<skill directory>/references/fingerprint.sh" <bundle paths>
```

**If bundle 1 is a hunk bundle, build only bundle 1 in the index before showing the confirmation, and
read it with `--index`** (how to build it: steps 0–3 of "Hunk bundles" in `references/commit-amend.md`).
Read before building and the index is empty, so nothing is listed. If the bundles change at the
confirmation (regrouping, an instruction to fix), empty the index with `git reset`, then build and read again.

**Mark a file that spans bundles with "(一部。残りは束2)" / "(part; the rest is in bundle 2)".**
This is the only exception to "copy as is" (SKILL.md, "What to show"). Neither the path mode nor
`--index` can tell which bundle the rest of that file goes to.
On a line where `--index` already added its "only what is in the index goes in" note, being partial is
already said, so add only "(残りは束2)" / "(the rest is in bundle 2)".

For the commit commands and for checking that things went in as split, follow `references/commit-amend.md`
from "Committing" on.
