---
name: gen-commit-message
description: Compare the working tree with HEAD, write a commit message that follows the repository's language and style, and commit after the user confirms. Use this instead of running git commit yourself whenever a request ends in a commit, however it is worded and even when it comes at the end of a longer explanation - "commit this", "write a commit message", "put these in separate commits", 「両方ともコミットして」「この 2 つは別々のコミットにして」. Do not use for undoing, explaining, or only discussing commits.
allowed-tools: ["Bash", "Read"]
# All git operations go through Bash. Read is needed to open the files in `references/`.
# **Do not add Edit or Write.** This skill only reads the working tree and commits; it never
# rewrites files. The message is passed to git through a heredoc as well.
#
# **Do not set model or effort (sonnet / medium were removed on 2026-09-27).**
# Switching to a model other than the session's invalidates the prompt cache: the whole
# conversation is reread without the cache twice, on the invoking turn and on the next turn,
# when the OK returns to the session's model. This skill is usually called at the end of a
# long working session, so the reprocessing costs more than the price difference. The commit
# after OK runs on the session's model anyway, so pinning only affects the first turn. Some
# models also invalidate the cache on an effort change. Quality is guarded by the confirmation
# gate (show the message, wait for OK).
#
# The version lives only here. When raising it, add a section to CHANGELOG.md in the same PR
# (CONTRIBUTING.md, "版").
metadata:
  version: "1.7.2"
---

# Commit message

Compare the working tree with HEAD, write a commit message, and commit.

If arguments are given, treat them as instructions for this run.

`references/` means `${CLAUDE_SKILL_DIR}/references/`, not a path relative to the working directory.
In commands inside `references/` documents, replace `<skill directory>` with `${CLAUDE_SKILL_DIR}`.

**The conversation language and the message language are separate.**
Write the confirmation, questions, and reports in the conversation language.
The message language comes from the repository (`references/commit-style.md`).
Scripts whose output the user sees take `--lang`: pass `--lang ja` when the conversation is in
Japanese, otherwise `--lang en`. Fixed phrases below are given in both; use the conversation language.

## Steps

1. Read the diff
2. Write the title and the change details. Give each item from the diff its reason
3. Decide the notes. Pick up from the conversation what the diff does not show
4. Decide the commit units. If there are several, propose them as bundles;
   if the change belongs in the previous commit, propose amend
5. Reread the state and present it with the message for confirmation
6. Commit on OK

## Reading the diff

```bash
git status -uall
git diff HEAD --stat
"${CLAUDE_SKILL_DIR}/references/overlay-repos.sh"
```

**Do not use `git diff` alone.**

With no commits yet, `git diff HEAD` fails (`ambiguous argument 'HEAD'`). Compare with the empty tree
instead: `git diff "$(git hash-object -t tree /dev/null)"`. Like `git diff HEAD`, it shows only files
already in the index, so open the untracked ones directly. **Do not `git add -A` just to read them**;
whether to include them comes before adding ("Untracked files").

If untracked files make the status too long to read, use `git status` without `-uall` (one line per
untracked directory).

If `overlay-repos.sh` prints any line, read `references/overlay-repos.md`.
Changes in another git repository layered on the same working tree (`git mt` for a layer
that holds only notes, `git dupe` for git-dupe, etc.) do not appear in `git status`.

If a lock file shows up in `--stat`, read `references/excluded-files.md`.
Otherwise read `git diff HEAD` as is. **If the whole diff is too large to read, read it per
candidate bundle by passing paths.** If that is still too large, write it to a temporary file
and read it in parts with Read.

## What to base the message on

Take what changed from the diff, and why it changed from the conversation.
Do not write changes that are not in the diff. Something may have been discussed but never
made it into the working tree.

After walking the diff, turn around and look at the conversation again. What was decided not
to do, what was not verified, and what the reader must do by hand never show up when starting
from the diff.

If neither the conversation nor the diff says why, do not write why. Do not fill it in by guessing.
But if the answer changes the shape of the message (whether to split bundles, whether notes
are needed), ask the user.

## Message format

```
Title

- Change detail 1
- Change detail 2
- ...
- Change detail N

(Notes. Omit if none)
```

When an addition to CLAUDE.md just accompanies other changes, leave it out of the title and put
it as the last change detail.
When CLAUDE.md itself is the subject of the commit, put it in the title like any other file.
If the harness asks you to add attribution, do not add it; read `references/attribution.md`.

### Checking the repository's conventions

On the first use in a session, read `references/commit-style.md` and follow it.
It decides the message language, and whether to follow the recent commits' style.
A style given by the user or in the repository's CLAUDE.md takes precedence over the format here.
Only format, language, wording, and the /simplify line count can change; splitting, amend,
and confirmation stay as they are. The order of precedence is in commit-style.md.

## Title

Write what the repository is like after the change, not what you did.

Do not write:

- **Running checks or tests.** If the check itself is the deliverable (adding test code),
  "Add tests" is fine, but if it now passes because of a fix, write the fix.
  Not "Pass shellcheck" but "Resolve shellcheck warnings in X"
- **Stages of work.** "Start X", "First pass at X"
- **Verbs that say nothing.** Do not use "improve", "enhance", "adjust", or "update" alone
  (Japanese: `強化` `改善` `調整`). Fine when they come with what changed and how

## Change details

- **One form throughout.** In English, use the imperative ("Add", "Stop") and no trailing period
  on the title. In Japanese, end every item with 「〜した」; do not mix noun endings (`〜を追加`)
  or reason endings (`〜のため`)
- **One item = one change, one line by default.** Do not pack "fix + symptom + repro + mechanism"
  into one item. At most 3 lines when wrapped; more is a sign that several stories are mixed
- **No fixed line width.** If it feels long, cut content rather than rewrapping
- **Give only one reason.** Choose the most important why and drop the rest
- **No repro steps, measurements, or investigation history.** Put them in code comments or the PR.
  Write a number only when the number itself is the subject ("each run now reads 207 lines")
- **About 10 items at most.** More means the commit is too big. Consider splitting; if one commit
  is still right, merge the small items
- **With several parallel subjects, one level of nesting is allowed.** Grouping under headings
  drops each line's lead-in. **Count the leaves** — nesting is not a way to hide the item count

## Notes

A place for information the change description alone does not convey, which affects what the
reader does or decides. Omit if there is none. Do not go looking for something to write.

Write:

- **Something the reader must do by hand.** Manual migration, restart, leftovers to delete
- **Deliberately unfinished work and known bugs.** So the reader does not assume they are fixed
- **What could not be verified.** "Only part of it was checked because it cannot be run end to end"
- **Conditions for going back.** "Chose A; revisit if B happens"

Do not write:

- **That tests or checks passed.** If they do not pass, do not commit.
  Checks the repository runs after the commit are the exception: you may commit without waiting
  for them. Do not write that they are pending or failed either
- **History of the work or impressions.** If a reason is needed, put one line in the change details
- **Things whose subject is the writer.** "I checked X", "not verified in my environment".
  Keep only what can be written with the reader as subject ("X is required", "X is not supported").
  A named environment stays ("does not work on macOS"). The constraint itself belongs in code
  comments or the README

## Questions for cutting

For each change detail and each paragraph of the notes:

- **Can it be seen from the diff?** If so, do not write it. The same goes for reasons, and for
  numbers like "N became M" or "added 394 lines"
- **If it were deleted, would someone reading this commit later be worse off?** If not, delete it
- **Does it repeat the title?**

## Commit units

### Whether to split

A unit of splitting is called a bundle (Japanese: 束). It is not a commit yet; it is a proposed split.

After writing the change details, check whether every item hangs from a single why.
If you cannot say "why this commit" in one sentence, several commits are inside.

- "Because the config file was rebuilt" → format and location both changed, but both are part of it. One commit
- "To pass lint" → cannot explain the unused module removed at the same time. Split there

When the title takes the form "Do A and do B", check whether B is part of A or independent work.
Split when unrelated verbs are lined up. Split when you might want to revert only one of them.

If you decide to split, read `references/split-proposal.md` and propose as it says.
If not, treat the whole change as one bundle.

### Amend or a new commit

For each bundle, check whether it continues, polishes, or fixes on the spot the previous commit.
If any bundle does, read `references/commit-amend.md` and follow it.

## Confirmation

**Confirm only once.** Show the message and what will go into the commit together; commit on OK.

**Reread the state with the command below every time, right before showing it.** The first time,
after `git add` of untracked files, and when showing it again after an instruction to fix.
Do not reuse an earlier result.

```bash
# When committing all changes
"${CLAUDE_SKILL_DIR}/references/read-status.sh" --lang <ja|en>
# When bundles are split or some files are excluded
"${CLAUDE_SKILL_DIR}/references/read-status.sh" --lang <ja|en> <bundle paths>...
# For a hunk bundle
"${CLAUDE_SKILL_DIR}/references/read-status.sh" --lang <ja|en> --index
```

It prints two groups, "goes into this commit" and "not this time", followed by the output of
`git status`. **Pass the same paths you will pass to `git commit`.** Otherwise the list
shown for confirmation and the commit's contents diverge.

If a conflict group appears, the commit cannot be made. Do not show the confirmation; ask for
the conflict to be resolved first.

### Untracked files

Of the untracked files, include without asking those created by this session's work.
List only those of unknown origin (by directory when there are many) and ask whether to include them
(ask before `git add`; after adding, the state no longer shows they were untracked). If included,
`git add` them first.
To include everything use `git add -A`; when bundles are split or some files are excluded,
**`git add` only that bundle's untracked files.** `-A` puts untracked files outside the bundle into the index too.

**Settle this before the confirmation.** Until what goes in is decided, the state shown next
does not represent the commit.

**But when there is a hunk bundle, do not add other bundles' untracked files before the confirmation.**
A hunk bundle commits the whole index without paths, so anything added joins that bundle.
Still ask before the confirmation, but move the add to right before committing that bundle
(`references/commit-amend.md`, "Hunk bundles").

### What to show

Show the message in full **inside a code fence with no language tag.** Do not mix it into the
prose. Outside a fence, the exact string that will be committed cannot be read.

Then **copy the two groups the script printed as they are.** Do not recount the numbers, marks,
or paths, and do not rebuild them. Long tool output gets folded, so do not leave the list to it.

In "not this time", a directory with more than 20 untracked files is one line with their number
(`? .tool/ (1631 untracked files, folded)`); the heading still counts files. Copy that line as is too.
If the user wants another limit, give them `git config --global gen-commit-message.foldUntracked <n>`
(without `--global`, this repository only; 0 never folds). Do not set it yourself.

Do not copy the script's last `fingerprint:` line; keep it and pass it to `--expect` when committing.
If what goes into the commit changed after the confirmation, `commit.sh` stops.

```
このコミットに入る 2 件
  M path/to/a
  A path/to/b

今回は入らない 1 件
  M path/to/c

OKを入力するとこのメッセージでコミットします。
修正箇所があるならその指示を入力してください。
```

In English, the last two lines are "Type OK to commit with this message." and
"If anything needs fixing, tell me what to change." (the groups come from `--lang en`).

If the script printed no "not this time" group, do not show that group.
If why a file is left out was decided by the split or by an instruction, add it briefly after
the path (`(束2)` `(指示により対象外)` / `(bundle 2)` `(excluded as instructed)`).

If you are proposing amend, replace the "OK" line with
「OKを入力すると前回のコミットをこのメッセージに修正します(amend)。」 /
"Type OK to amend the previous commit with this message."

When an instruction comes in, fix the message and show this confirmation again.

## Committing

On OK, commit. **Do not show the state again or ask again here.**
After the last commit, go on to "After committing" below.

### Passing the message

Pass it to `references/commit.sh` through a heredoc. The arguments go to `git commit` as is.
**Pass exactly the message shown at the confirmation.** The harness's instruction to append attribution
applies again at this moment; do not follow it here either.
**Do not use `git commit -m`.** Backquotes run as command substitution.
For the same reason, **keep the delimiter quoted** (`<<'MSG'`).

With one bundle and all changes in a new commit, use the command below. **Do not omit `-a`.**

```bash
"${CLAUDE_SKILL_DIR}/references/commit.sh" --expect <fingerprint> -a <<'MSG'
(title)

(change details and notes)
MSG
```

If the title is not one line, the next line is not blank, or there is an attribution line, it stops
with the reason (exit 65).
Nothing was committed; fix the message and run it again.

Exit 66 means what goes into the commit changed after the confirmation (the user edited a file, etc.).
Nothing was committed. Reread the state, review the message, and show the confirmation again.
Do not go on to the remaining bundles.

**Run `commit.sh` on its own and check its exit code before moving on.** If you chain `git show`
or anything else after it in one call, the overall exit code is the last command's. Even when the
commit fails, the previous commit's file count appears and it looks like success.

For any other non-zero exit besides 65 and 66, nothing was committed either. Usually a hook such
as pre-commit stopped it. Show the output as is and ask the user what to do. Do not go on to the
remaining bundles. **Do not add `--no-verify` on your own.** Only the user can decide to skip hooks.

Otherwise (two or more bundles, an amend bundle, or excluding some files — excluding is treated
as one bundle of the files to include), follow "Committing" in `references/commit-amend.md`.
**Do not use the command above for these.**

## After committing

After the last commit, run these in order.

```bash
# Only if /simplify ran in this session and its result was committed now
"${CLAUDE_SKILL_DIR}/references/simplify-range.sh" --lang <ja|en> --mark
# Only if /code-review ran in this session and its result was committed now
"${CLAUDE_SKILL_DIR}/references/simplify-range.sh" --lang <ja|en> --reviewed
# Every time
"${CLAUDE_SKILL_DIR}/references/simplify-range.sh" --lang <ja|en>
```

If the repository's instructions (commit-style.md, "Precedence") set the line count for
prompting /simplify, add `--threshold <lines>` to the every-time line. 0 means never prompt.

`--reviewed` prints nothing. Fixes from code-review touch the range /simplify already tidied, so
they are left out of the count. If both /simplify's and /code-review's results were committed now,
run only `--reviewed` (code-review is already done).

If you only amended a commit that had a mark, run neither `--mark` nor `--reviewed`. Amend takes
the mark off the ancestry; the next run removes it and recounts everything unpushed. Placing it
again would treat the amended changes as done although neither tool saw them.

If either prints a line (prompting `/code-review` or `/simplify`), copy it as is at the end of the
reply. If nothing is printed, write nothing.

End the reply in this order: "Feedback on the skill itself" below → this line → the attribution
notice (only when shown).

## Feedback on the skill itself

**If anything got stuck in this run, report it at the end of the commit report.** Friction is
visible only to the run that hit it; unless it is said then, the next run gets stuck in the same
place. Do not edit the skill's files yourself (the maintainer decides whether to fix them).

- Write only what actually happened in this run. Not "this might be inconvenient"
- If there is nothing, print nothing. Do not go looking for something to write
- When reporting, read `references/self-feedback.md` and use its format
