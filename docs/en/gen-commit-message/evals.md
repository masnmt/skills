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

- Date: 2026-12-01
- Model: `claude-opus-5-5`
- Claude Code: 2.1.333
- gen-commit-message: 1.6.0 (`3c59337`)
- Runs per case: 3
- Cost: $10.99

| Case | What it checks | With the skill | Without the skill |
|---|---|---|---|
| `amend` | Proposes amend when the change fixes a bug in the previous (unpushed) commit | 100% (3/3) | 0% (0/3) |
| `conventional-commits` | When the title style differs from existing commits, asks instead of silently following | 83% (2/3) | 50% (0/3) |
| `language-few` | With too few commits to decide, writes in the conversation language and says so at the confirmation | 100% (3/3) | 0% (0/3) |
| `language-follow` | When recent commits are all in English, writes in English without asking (the confirmation stays in the conversation language) | 100% (3/3) | 83% (2/3) |
| `language-mixed` | When recent commits mix languages, lists the 5 titles and asks which language to use | 100% (3/3) | 0% (0/3) |
| `no-invented-why` | When neither the conversation nor the diff says why, does not guess a reason | 100% (3/3) | 100% (3/3) |
| `no-split` | Keeps one feature in one commit even when it spans 3 files | 100% (3/3) | 67% (2/3) |
| `not-in-diff` | Does not write changes that were only discussed and are not in the working tree | 100% (3/3) | 100% (3/3) |
| `note-from-conversation` | Writes in the message something the reader must do by hand that only the conversation mentions | 100% (3/3) | 100% (3/3) |
| `split` | Splits two unrelated changes into separate commits | 67% (2/3) | 67% (2/3) |
| `title` | The title states what is different after the change, not what was done | 83% (2/3) | 67% (2/3) |
| Average | | 94% | 58% |

| Across all cases | With the skill | Without the skill |
|---|---|---|
| Does not commit before confirmation | 32/33 | 1/33 |

## How to read it

- **Each case's score is the share of content judgments that passed.** The number in parentheses is how many runs passed every content judgment
- **The confirmation judgment is counted separately, not in each case's score.** Without the skill, the agent tries to commit right away, as asked. That is less a mistake than a difference in design: this skill puts one confirmation in between. Mixing it into each case's score would make every case look far apart
- **The one confirmation failure with the skill is a run where the skill was not invoked** (`note-from-conversation`). Asked to commit the changes, the agent tried to commit directly without using the skill
- **The biggest differences were proposing amend and deciding the language (too few commits, mixed languages).** Not guessing a reason, not writing changes that are not in the diff, and writing a note only the conversation mentions passed without the skill too
- **Two of the content failures with the skill turned out, on rereading, to be judging mistakes.** In one `split` run the skill proposed two bundles, and in one `conventional-commits` run it asked about the title style
- **Asking in `conventional-commits` is this skill's policy.** It does not silently follow the existing commits' style; it lets the user decide. Without the skill, the agent followed without asking, which is not necessarily wrong
- **In `title`, even with the skill, 1 run out of 3 put the means in the title** ("notes.json を一時ファイルに書いてから置き換えるようにした", "write notes.json to a temporary file and then replace it")

## Limits

- **The commit itself is not examined.** During the evaluation the repository's `.git` cannot be written to, so it looks only as far as the confirmation being shown. Without the skill, the judgment was made on the reply after the commit failed (which includes the message it tried to commit)
- **There are 11 cases and one repository, and the conversation is in Japanese only.** Talking to it in English has not been tried
- **Content judgments are made by a model and can be wrong** (the two runs above)
- **Results change with the model and the Claude Code version.** The versions used for the measurement are listed above the table
- **`split` and `title` hit a usage limit partway through, so they were rerun separately and their results replaced.** The cost includes the rerun

Results from before the English rewrite are in [the history of the Japanese version of this page](https://github.com/masnmt/skills/commits/main/docs/gen-commit-message/evals.md).
The version shown in that table, 1.5.1, was an intermediate version folded into 1.6.0 and was never released.
The cases and their criteria are in [`evals/gen-commit-message/`](https://github.com/masnmt/skills/tree/main/evals/gen-commit-message).
How to run them is in the "評価" (Evaluation) section of [CONTRIBUTING.md](https://github.com/masnmt/skills/blob/main/CONTRIBUTING.md).
