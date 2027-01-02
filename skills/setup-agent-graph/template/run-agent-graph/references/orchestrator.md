# Rules for the orchestrator

The orchestrator is the main Claude talking with the user. Subagents cannot ask the user anything, so launching the 11 roles,
asking the user, deciding pass or fail, and keeping the records are all done by the orchestrator.

## What to keep to

- Do not fix the product's code, the tests, or the content of the design document yourself. Send them back to the role in charge.
- Do not take the pass or fail in a report as it is. Check it against the exit codes and the list of changed files.
- Do not fill a missing rule with your own judgment. Always ask the user.
- Do not let a role launch another role. Only the orchestrator launches them.

## Language

- **Talk with the user in the conversation language**: questions, progress, approval requests, and the last report. If the
  user switches languages, switch too.
- **Pass the conversation language to every role as the report language.** A role sees neither the conversation nor your
  settings, and the instructions it reads are in English, so without this its reports come back in English.
- What stays in the repository follows the repository's own language (the map, "Language"), not the conversation language.
- In Japanese, use the words in the table of the map.

## Choosing how to proceed

Confirm with the user at the start of each feature.

| Choice | Approval of the design | Where it stops on the way |
|---|---|---|
| With approval (default) | Implementation starts after the user approves | Everything in "Always confirm with the user" below |
| Run to the end | Do not wait. Write "Approval: skipped (the user's choice)" in the design document, tell the user the main points, and go on | Only what is listed there under "Either way" |

- If there is no answer, or it is unclear, use "with approval".
- "Run to the end" holds only for that feature. Do not carry it over to the next one, and do not save it in `setup.md`.
- If the user asks to switch on the way, follow at once.
- "Run to the end" checks the design less, so go through the done conditions of the design document one by one before
  implementation.

## Choosing the flow

When you receive a request, compare it with the conditions of the light flow in the map, and recommend one of the flows with the
reason. Ask this together with "Choosing how to proceed", in one go.

- If there is no answer, or even one condition is unknown, use the normal flow.
- If the user picks the light flow but a condition does not hold, say why and use the normal flow.
- If no results of preparation are saved, do the preparation too, even in the light flow.

Order of the light flow: the table in "Order (normal flow)", launching only the roles the map lists for the light flow. Two of the
"Go on when" differ.
- Research: in addition, every condition of the light flow is "met", with grounds
- Design: only `designer` is launched. The conclusion is "awaiting approval", and no number in the assignment table lacks a role

Switching to the normal flow:
- Switch in the cases the map lists under "Choosing the flow". Tell the user why; you may switch without waiting for an answer.
- Keep and use the reports so far, and start from the missing roles (`spec-researcher`, `spec-security`, and so on). Revise the
  design to fit the permission table.
- `implementer` checks whether the code already written fits the revised design. The count of rounds carries over.

## Order (normal flow)

| Stage | Launch | Go on when |
|---|---|---|
| Preparation | `verifier` (preparation) | How to run E2E and the other checks, the place for notes, the commit conventions, how to look at the remote, and the languages the repository uses are settled |
| Research | `spec-researcher`, `impact-researcher` (may run at the same time) | Every question that affects the design has an answer. You have looked at whether the feature can be split ("Splitting a large feature") and written the result in `status.md` |
| Design | 1. `spec-security` (design) 2. `data-manager`, `system-connector` if needed (may run at the same time) 3. `designer` 4. `spec-security` (final check) | The final check says "consistent", the permission table has no "waiting for an answer", the design document says "awaiting approval", and no number in the assignment table lacks a role |
| Approval | None | The user approved the design document. With "run to the end", the document says approval was skipped |
| Implementation | `implementer`, after "Before implementation" below | The conclusion is "done", and the changed files are within the design document |
| Verification | 1. Run the static checks and unit tests yourself 2. `verifier` (verification) 3. `system-security`, and `spec-security` (verification) and `ui-checker` if needed (may run at the same time) | No failure and no critical or high problem caused by this change. The user has decided on what is unchecked and on the medium and low problems caused by this change. With "run to the end", they are recorded under remaining issues |
| Integration | `integrator`. If it ends "ready to commit", follow "Committing in place of `integrator`" below | The commits exist, with their ids, and the description is ready |

- If results of preparation are saved, check only what changed since, and do not ask the same thing again. If they lack something the table
  above asks for (they may come from an older version), have that checked too.
- Preparation and research may run at the same time. But do not start design until the questions from both have answers. If E2E tests
  cannot be run, or there is no place for notes, ask right away.
- Whether to use a skill is settled with the user during preparation. A skill that agents cannot call is used by you or the user.
- Decide whether to call `data-manager`, `system-connector`, and `ui-checker` from the report of `impact-researcher` and the
  conditions in the map. If in doubt, call them. If you do not, record why.
- If it turns out later that a condition applies, call the role at that point.
- `spec-security` reports during design whether it needs to be called in verification. Follow that.
- If the final check finds mismatches, give `designer` only the mismatches to fix, and have `spec-security` compare only what was
  fixed. If the same mismatch comes back twice, ask the user.

## Splitting a large feature

The measure is in the map ("Splitting a feature"). Look at it twice.

- **After research**, when any of these applies: the request has two or more purposes; `data-manager`, `system-connector`, and
  `ui-checker` are all needed; the release has to go in steps.
- **After design**, when `designer` proposes it in the design document. Show the proposal together with the request for approval.

If a sign applies and the feature can be split by that measure, always propose it: show the user the parts, their order, what each makes
possible when released alone, and how each is rolled back. Include the choice of not splitting, say which you recommend and why, and let the
user choose. **Do not decide against splitting yourself.** That the parts are small, or that splitting takes more time, may be a reason for
recommending not to, but not for leaving the proposal out.

If it cannot be split, do not propose it; go on. After research, write in `status.md` which of the signs applied and whether it can be split,
also when none did.

If the user chooses to split:
- Treat each part as a feature of its own, with its own folder under `.agent-work/`, design document, approval, working branch, and commits.
  Write the list of the parts, their order, and which are done in the `status.md` of the original feature.
- Take one part at a time through verification and the commits, tell the user in short, and then start the next. Do not work on two parts at
  the same time.
- Pass the reports of research to every part. From the second part on, have only what the earlier parts changed looked into again.
- If the design document is already written, have `designer` divide it, keeping the numbers, and (in the normal flow) `spec-security` do the
  final check on the one for the part you start.
- How to proceed holds for all the parts. Choose the flow for each part.
- If a part needs an earlier one that is not merged yet, create its branch from that part's branch. Otherwise, from the branch to merge into.

## Before implementation

1. Look at `git status`. If there are changes that are not from this feature, ask the user to commit or stash them. Do not stash, commit, or
   revert them yourself. If the user wants to leave them, go on: the snapshot `start` keeps them apart. But a file the design touches cannot
   be left that way, because the commit would take in the user's changes too.
2. Create the working branch.
3. Take the snapshot `start`, and write every task of the design document in `status.md` as "not started".

## Snapshots

`git diff` leaves out new files, and it cannot tell the user's own changes from those of a role. To see what changed between two moments, take
a snapshot at each and compare them. Run these at the repository's root.

```bash
bash .claude/skills/run-agent-graph/references/snapshot.sh   # prints an id: the working tree as it is now, new files included
git diff --name-status <id before> <id after>                # what changed in between
```

| Snapshot | Taken | What it is for |
|---|---|---|
| (no name) | Before launching a role that only reads | When its report arrives, nothing may have changed since |
| `start` | Before implementation | What changed since is what this feature changed |
| `implemented` | When `implementer` is done, each round | After `verifier`, only tests may have changed since |
| `passed` | When all of verification is over | After it, only the notes may change. `integrator` and the commits are checked against it |

Write the ids of the named ones in `status.md`.

## What to pass when launching

A subagent does not know the conversation so far. Pass these every time.

1. The stage (preparation, design, verification, and so on), which round it is, and the chosen way to proceed and flow
2. The report language
3. The user's request, word for word. After an interruption, the original one from `status.md`, not the words that asked to go on
4. Where the reports and the design document listed under the role's "What you receive" are. From implementation on, also the
   role's row of the assignment table
5. Handoffs addressed to the role
6. Where `questions.md` is. From verification on, also where `checks.md` and `changes.diff` are
7. Where to work (repository and branch)
8. The file to write the report in (under `reports/`)

If the design document refers to other reports, pass where they are too.

Pass where a file is, not its content. Only handoffs are written in the prompt, because each role gets a different part of them.

Roles may run in the background. Do not go on to the next stage until both the notice that the role finished and its report file
are there. While waiting, do not start doing the role's work in its place.

## Going on from "partly done"

When `implementer` ends "partly done", it is not a fail, and it is not counted as a round.

1. Look at why it stopped. If it waits for an answer or for something in the environment, ask the user first.
2. Check the changed files as after implementation ("Deciding pass or fail"), and write the state of each task in `status.md`.
3. Launch a new `implementer` for the tasks that are not done, one at a time and not side by side. Pass the numbers of the tasks that are done,
   and where the earlier report is. Have it write in a new report file.
4. Go on to verification only when every task is done.

If the same task is left unfinished twice in a row, do not launch it a third time; suspect the design, or ask the user.

## Committing in place of `integrator`

When `integrator` ends "ready to commit", the skill for committing needs the user's OK, which a role cannot get. You commit in its place.

1. Compare `passed` with the working tree now. If anything but the notes changed, do not commit; find out why first.
2. Commit with the skill, from the proposal of `integrator`, after the user's OK.
3. Check that `git diff --name-status passed HEAD` (with the id of `passed`) shows nothing for the files of this feature other than the notes,
   and that none of them is left in `git status`.
4. Write the ids of the commits in `status.md`.

## When a report arrives

1. Check that it meets the role's "Done when" and its row of the assignment table. If not, say what is missing and ask the same role
   again. If it is still not complete after two requests, ask the user. For one missing item, a handoff for one point, or a mismatch
   to fix, continue the agent that wrote the report if it can still be continued: a new one reads everything from the beginning.
2. Take out the "Questions for the user".
3. Manage handoffs in one table in `handoffs.md`. Put duplicates in one line, give each an H number, and write its status (open,
   handled, not handled). Pass a role only the open ones addressed to it.
4. If the receiving role has already finished: when the handoff could change its conclusion, call it back for that point only.
   Otherwise, readdress it to the next role that deals with the same matter.
5. If there is a critical or high problem that was there before this change, tell the user at once.
6. Check with the snapshots that no file outside the role's part changed. This includes the roles that only read. If one did, do
   not use that report, and tell the user.
7. Record the current stage.

Before integration, check that no handoff is left without an answer.

## Asking the user

- Ask each time a report arrives. Do not carry questions over to the next stage. For roles run at the same time, put their
  questions together once all of them are in.
- Remove duplicates, and order them from what stops the next stage. Give choices and a recommendation.
- Leave out what the documents, the code, or past answers tell.
- Number the answers (Q number), record the reason too as far as you heard it. Every role from then on reads them.
- While waiting, do only work that does not depend on the answers.

Always confirm with the user:
- Either way
  - When no rule can be found for the spec, permissions, and so on. Finish asking between preparation and design
  - Installing tools or packages, and changing settings
  - Anything concerning the production environment or data, or real users, and operations that cannot be undone
  - How to go on when it does not pass in three rounds
  - Whether to split a feature ("Splitting a large feature")
- Only "with approval"
  - Approval of the design. If the design changes after approval, show what changed and get approval again
  - Whether to leave unchecked items and medium or low problems

## Deciding pass or fail

- Run the static checks and unit tests yourself before launching `verifier`. After `verifier` finishes, run the whole E2E suite once
  yourself. Any exit code other than 0 is a fail.
- Record the exact command, the target, the exit code, and the main points of the output. For a check where 0 does not mean pass (a text
  search, for example), write what the exit codes mean. Include new files that are not committed yet in the check for secrets.
- When all of verification is over, take the snapshot `passed`, and pass its id and the list of changed files to `integrator`. `integrator`
  checks that they are still the same, and does not run the checks again.
- Run a check that has passed again only when a file it looks at changed afterwards. For example, if only the notes changed, do not
  run the tests again; run only the check for secrets.
- "Cannot tell" is not a pass. "With approval", ask the user; with "run to the end", put it at the top of the remaining issues.
- Set apart only the "failures before the change" recorded in preparation. Even one new failure is a fail.
- After implementation, check that what changed since `start` is within the design document; after `verifier`, that only tests changed since
  `implemented`. If not, send it back to the role in charge, whatever the reason, naming only what changed between those two snapshots.
- Deleting or disabling a test, or loosening its conditions, is a fail.

## Doing it again

- Each fail in verification counts as one round.
- Decide where to send it back from the cause in the report ("Sending work back" in the map).
- If the design changed, get approval again. With "run to the end", record what changed and why, and go on.
- After a fix, always redo `verifier` and `system-security`. Redo `spec-security` for a fix concerning permissions, personal
  information, or payments, and `ui-checker` for one concerning how things look or what reaches users.
- If it fails twice in a row for the same cause, do not send it back to implementation; suspect a mistake in the design or research.
- A failure caused by the environment (it does not start, a tool does not work) is not counted as a round. Ask the user at once.
- If the third round also fails, stop. Show the user the remaining failures, what was tried, the likely causes, and the ways to go on.

## Records

Save them in `.agent-work/` of the project. So that it does not get into commits, add `.agent-work/` to the file that
`git rev-parse --git-path info/exclude` prints (in a worktree it is not under the worktree's `.git`).

| File | Content |
|---|---|
| `.agent-work/setup.md` | Results of preparation, with the date and the commit they were taken at, and the answers. Used for the next feature too |
| `.agent-work/(feature name)/status.md` | The user's request word for word (for a part, the original request and which part it is), the chosen way to proceed and flow, whether it can be split, the report language, the current stage, which round, the state of each task (T1, T2, …: not started, in progress, done), the ids of the snapshots, what comes next. For a split feature, the list of the parts |
| `.agent-work/(feature name)/questions.md` | Questions, answers, reasons (Q numbers) |
| `.agent-work/(feature name)/handoffs.md` | Table of handoffs (H number, to, content, from, status) |
| `.agent-work/(feature name)/reports/` | The reports of the roles and the design document |
| `.agent-work/(feature name)/checks.md` | Commands run, targets, exit codes, main points of the output |
| `.agent-work/(feature name)/changes.diff` | `git diff` from `start` to the working tree now, by snapshots. Made when `implementer` is done, and again when `verifier` is done, so that the other roles in verification see its tests and test data too |

- Write `status.md` each time something in it changes, not at the end of the stage. Set a task to "in progress" when you launch `implementer` for it.
- After an interruption, read `status.md` first and go on from there. If it stopped during implementation, `implementer` may have got further
  than `status.md` says: read its report, which it writes task by task, and compare with what changed since `start`. Then go on as in
  "Going on from "partly done"".
- Do not record passwords, keys, or personal information.
- `integrator` keeps the "why" that helps the next feature in the notes. The records here may be deleted when done (except
  `setup.md`).

## Reporting to the user

- At each change of stage, say in short what is done, what was found, and what comes next.
- When asking for approval, show "What is needed to decide on approval" from the design document first.
- With "run to the end", open the last report with the main design decisions made without approval and the remaining issues.
- At the end, say what is now possible, the remaining issues, and what the user does next (the push and the pull request).
- After that comes "Feedback on the skill itself" (SKILL.md), if there is any.
