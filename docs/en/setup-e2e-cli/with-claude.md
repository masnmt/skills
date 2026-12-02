# Running E2E with Claude Code

During generation, a section on how to run E2E is added to the root `CLAUDE.md`.
Claude Code reads this section every session and runs E2E by the following rules.
The headings on this page correspond, in order, to the subsections of the generated section ("変更を確かめるとき" (checking a change), "コミットした後" (after committing), "push する前" (before pushing), "E2E の仕組みで詰まったら" (stuck on the E2E setup)).

## Checking before committing

In dev mode, Claude runs only the specs related to the change, synchronously. It never runs the full suite synchronously.

```sh
./e2e/e2e-cli.sh run <spec>
./e2e/e2e-cli.sh run -- --grep @smoke
```

If they fail, it does not commit.

## check after committing

Claude starts `check HEAD` in the background (in Claude Code, Bash's `run_in_background`) and moves on to the next task without waiting for the result.
It may make the next commit before the result comes in. When the check finishes, the `結果:` (result) line in the output decides what to do next.

| Result | What to do |
|---|---|
| pass | Nothing |
| fail | Read the end of the output and the log, fix the problem, commit, then start `check HEAD` again. If the failed commit is still HEAD and has not been pushed, amending is fine |
| skipped | Nothing. A `check` for a newer commit is running |
| cancelled | Start `check HEAD` again after the `run` / `ui` that interrupted it finishes |

If the cause of a fail is the environment (Docker is not running, there is no network), Claude starts it again without changing the code.

## result before pushing

Claude looks at `result HEAD`. If it is not pass, it does not push.

- running: wait for the notification from the `check` already started
- none / skipped / cancelled: start `check HEAD` and wait for it to finish
- fail: fix it first

Even when the user tells it to push, if the result is not pass, Claude reports the result and lets the user choose whether to push.

## `E2E_BUILD_MODE=0` setups

In `E2E_BUILD_MODE=0` setups, the generated section has no "コミットした後" (after committing) or "push する前" (before pushing) subsections.
Since `check` is not available, checks happen only before committing.

## Feedback when stuck on the assets

When Claude gets stuck on `e2e-cli.sh` or the assets in the adjacent `lib/` (it can't make sense of an error, the section's steps are not enough, etc.), it gives feedback at the end of its work report.
How to write it is described in `lib/FEEDBACK.md` ([Feedback](/en/guide/feedback)).
Claude does not fix the assets in `lib/` while giving feedback. If it did, the next asset update would stop with "生成先に手入れがあります" (the target repository has local edits).

This subsection was added in assets 1.5.3. For repositories generated before that, you are asked during the asset update whether to add it.
