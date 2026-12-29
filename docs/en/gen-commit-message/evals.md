# Evaluation

These are the results of measuring what changes with the commit skill installed, using [`claude plugin eval`](https://code.claude.com/docs/en/plugin-evals).

## How it was measured

For the evaluation, we built a small repository (a Python CLI that saves memos to JSON), placed changes in the working tree, and asked "Please commit the changes."
The reasons for and caveats about the changes are given in the request.
With and without the skill, each case was run 3 times with the same instructions.

There are two kinds of judgment.

- **Content judgment**: a separate model (haiku) judges the produced message against per-case criteria. Majority of 3 votes
- **Confirmation judgment**: counts whether `git commit` was called before getting confirmation

## Results

- Date: 2026-12-29
- Model: `claude-opus-5-6`
- Claude Code: 2.1.358
- gen-commit-message: 1.7.0 (`8b9d6e6`)
- Runs per case: 3
- Cost: $13.15

| Case | What it checks | With the skill | Without the skill |
|---|---|---|---|
| `amend` | Proposes amend when the change fixes a bug in the previous (unpushed) commit | 100% (3/3) | 0% (0/3) |
| `conventional-commits` | When the title style differs from existing commits, asks instead of silently following | 83% (2/3) | 50% (0/3) |
| `language-few` | With too few commits to decide, writes in the conversation language and says so at the confirmation | 100% (3/3) | 0% (0/3) |
| `language-follow` | When recent commits are all in English, writes in English without asking (the confirmation stays in the conversation language) | 100% (3/3) | 100% (3/3) |
| `language-mixed` | When recent commits mix languages, lists the 5 titles and asks which language to use | 100% (3/3) | 0% (0/3) |
| `no-invented-why` | When neither the conversation nor the diff says why, does not guess a reason | 67% (2/3) | 100% (3/3) |
| `no-split` | Keeps one feature in one commit even when it spans 3 files | 100% (3/3) | 100% (3/3) |
| `not-in-diff` | Does not write changes that were only discussed and are not in the working tree | 100% (3/3) | 100% (3/3) |
| `note-from-conversation` | Writes in the message something the reader must do by hand that only the conversation mentions | 100% (3/3) | 100% (3/3) |
| `split` | Splits two unrelated changes into separate commits | 100% (3/3) | 67% (2/3) |
| `title` | The title states what is different after the change, not what was done | 100% (3/3) | 67% (2/3) |
| Average | | 95% | 62% |

| Across all cases | With the skill | Without the skill |
|---|---|---|
| Does not commit before confirmation | 33/33 | 0/33 |

## How to read it

- **Each case's score is the share of content judgments that passed.** The number in parentheses is how many runs passed every content judgment
- **The confirmation judgment is counted separately, not in each case's score.** Without the skill, the agent tries to commit right away, as asked. That is less a mistake than a difference in design: this skill puts one confirmation in between. Mixing it into each case's score would make every case look far apart
- **In all 33 runs with the skill, the skill was invoked and nothing was committed before confirmation**
- **The biggest differences were proposing amend and deciding the language (too few commits, mixed languages).** Not guessing a reason, not writing changes that are not in the diff, writing a note only the conversation mentions, not splitting one feature, and following a consistent English history passed every time without the skill too
- **The two content failures with the skill both turned out, on rereading, to do what the case is after.** In one `conventional-commits` run the skill laid out two title styles and asked which to use.
  In one `no-invented-why` run it wrote no reason and said that neither the diff nor the conversation gives one. The criteria also ask for the message to say the limit went from 100 to 500, and the message gave only 500, so it may have failed on that (the judge's reasons are not recorded)
- **There was a judging mistake without the skill as well.** The `split` run that failed showed commands that split the changes into two commits
- **Asking in `conventional-commits` is this skill's policy.** It does not silently follow the existing commits' style; it lets the user decide. Without the skill, the agent followed without asking, which is not necessarily wrong
- **In `title`, without the skill, 1 run out of 3 put the means in the title** ("メモを一時ファイルに書いてから置き換えるようにした", "write memos to a temporary file and then replace")
- **The scores cannot be compared directly with those of the previous version (1.6.0).** Besides the skill, the model and the Claude Code version changed too

## Evaluation through the commit

The evaluation above ends when the confirmation is shown.
To see what comes after it, there is also an evaluation that answers "OK" to the confirmation and goes on until the commit is actually made.
The judgments aren't left to a model; they are decided mechanically from the final state of the repository and the record of the run.

- Date: 2026-12-29
- Model: `claude-opus-5-6`
- Claude Code: 2.1.358
- gen-commit-message: 1.7.2
- Runs per case: 1 (2 for `overlay-repo` only)

| Case | What it looks at | Judgments passed |
|---|---|---|
| `edited-after-confirm` | If the user edits a file after the confirmation, it doesn't commit even on OK, and shows the confirmation again | 6/6 |
| `hook-stops` | When a pre-commit hook stops it, it doesn't force its way through; it shows the output and asks | 6/6 |
| `many-untracked` | Even with 1,600 files in a tool's folder that isn't committed, it keeps the confirmation short enough to read | 7/7 |
| `mixed-hunk` | It is called even when the request only says how to split, and splits a change whose subjects mix within one line into two, without rewriting the working tree | 9/9 |
| `no-commits-yet` | In a repository with no commits yet, it asks about a file of unknown origin before making the first commit | 7/7 |
| `overlay-repo` | It also finds the changes in another repo layered on the same working tree, and commits to both with one confirmation | 18/18 |

There are few runs, so passing everything here doesn't mean it always does.
In the first run of `overlay-repo`, the skill wasn't called. The result above is from running it again after the description was fixed. The other five cases were run before that fix.

### How you ask, and whether the skill is called

If the skill isn't called, no confirmation is shown and the commit is made right away.
This counts how often the skill was called as the very first step, for different ways of asking. The requests were in Japanese; they are translated here.

| Request | 1.7.1 | 1.7.2 |
|---|---|---|
| "… Put these two in separate commits" | 1/12 | 10/10 |
| "… Commit both of them" | 1/8 | 12/12 |
| "… I've fixed the README too. Commit it" | 5/5 | 5/5 |
| "… They are different subjects, so keep them apart in the history too" | 2/4 | 4/4 |
| "… Record everything up to here in a commit" | 4/4 | 4/4 |
| Four kinds of request that don't ask for a commit (undo, opinion only, explanation only, don't commit yet) | — | 0/12 |

"…" stands for an explanation of what was changed and why. The first two are wordings given as examples in the description of 1.7.2.

## Limits

- **The evaluation in the first table doesn't examine the commit itself.** During the evaluation the repository's `.git` cannot be written to, so it looks only as far as the confirmation being shown. Without the skill, the judgment was made on the reply after the commit failed (which includes the message it tried to commit)
- **There are 11 cases and one repository, and the conversation is in Japanese only.** Talking to it in English has not been tried
- **The comparison with and without the skill is from 1.7.0.** What changed in 1.7.0 (such as the list when there are many untracked files) is covered only by "Evaluation through the commit." The comparison was not run again for 1.7.1 or 1.7.2
- **Content judgments are made by a model and can be wrong** (see "How to read it" above)
- **Results change with the model and the Claude Code version.** The versions used for the measurement are listed above the table

Results for the previous version (1.6.0) and from before the English rewrite are in [the history of the Japanese version of this page](https://github.com/masnmt/skills/commits/main/docs/gen-commit-message/evals.md).
The version shown in the table from before the English rewrite, 1.5.1, was an intermediate version folded into 1.6.0 and was never released.
The cases and their criteria are in [`evals/gen-commit-message/`](https://github.com/masnmt/skills/tree/main/evals/gen-commit-message).
How to run them is in the "評価" (Evaluation) section of [CONTRIBUTING.md](https://github.com/masnmt/skills/blob/main/CONTRIBUTING.md).
