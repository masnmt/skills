# How a feature is added

This is how it goes after you call `/run-agent-graph <what to make>` in a repository you deployed to.

The Claude you are talking with becomes the "**orchestrator**" and launches the roles (agents) in order.
Roles cannot ask you anything, so the orchestrator takes on all the questions, the approval, the judgment of pass or fail, and the records.
The orchestrator does not fix the code or the tests itself.

## What you choose first

For each feature, you are asked these two together. The flow comes with a recommendation and the reason.

| To choose | Choices | If you do not answer |
|---|---|---|
| Flow | **Normal flow** (calls every role that is needed), **light flow** (gets by with six launches) | Normal flow |
| How to proceed | **With approval** (implementation starts after you approve the design), **run to the end** (goes on to integration without waiting for approval) | With approval |

"Run to the end" holds only for that feature. Even then, you are always asked about these.

- When no rule can be found for the spec, permissions, and so on
- Installing tools or packages, and changing settings
- Anything concerning the production environment or data, or real users, and operations that cannot be undone
- How to go on when it does not pass in three rounds
- Whether to split the feature ([When the feature is large](#when-the-feature-is-large))

### Changes the light flow can be used for

Only a change that meets all of these. If even one does not hold or is not known, it becomes the normal flow.

1. Who can see what, and who can do what, does not change
2. It does not touch personal information, payments, or the login mechanism
3. The fields, format, and retention of data do not change, nor do the place and expiry of caches and the like
4. Exchanges with outside systems, and the data the other side uses, do not change
5. The recipients, triggers, and number of notifications and emails do not change
6. No package is added
7. No shared component or setting used by many screens changes

Changing wording, fixing looks, the order of a list, and a small bug whose cause is known are examples.
If it turns out on the way that one does not hold, it tells you why and switches to the normal flow. The reports so far are kept and used.

## Stages and roles

| Stage | Role in charge | Goes on when |
|---|---|---|
| Preparation | `verifier` | How to run E2E and the other checks, the place for notes, and the commit conventions are settled |
| Research | `spec-researcher`, `impact-researcher` | Every question that affects the design has an answer |
| Design | `spec-security`, `designer` | The table of permissions and the design document are consistent |
| Approval | You | You approved the design document |
| Implementation | `implementer` | The changed files are within the design document |
| Verification | `verifier`, `system-security` | There is no failure, and no serious problem caused by this change |
| Integration | `integrator` | The commits and the pull request description are ready |

These three roles join only when needed.

| Role | Joins in | Called when |
|---|---|---|
| `data-manager` | Design | The fields, format, or retention of data, or how caches and the like are kept, change |
| `system-connector` | Design | Exchanges with another system inside or outside the company, or data the other side uses, change |
| `ui-checker` | Verification | Screens, emails, notifications, forms, or anything else that reaches users changes |

- **Preparation is done once, the first time in a repository.** For the next feature, only what changed is checked
- **The light flow leaves out `spec-researcher` and `spec-security`.** `designer` sorts out the requirements, and `verifier` looks at the changed screens
- **The working branch is created after approval.** Nothing is committed directly to the branch it will be merged into

## When the feature is large

**If a feature can be split, it proposes splitting it.** What it looks at is not the number of lines or the amount of work, but **whether there are parts that can each be released alone and rolled back alone**.
If it cannot be split, nothing is proposed.

| When | What makes it consider splitting |
|---|---|
| After research | There are two or more purposes; `data-manager`, `system-connector`, and `ui-checker` are all needed; the release has to go in steps |
| After design | What you need to decide on approval does not fit in 10 lines; there are two or more groups of tasks that do not depend on each other; there is a situation where only a part would be rolled back |

The proposal lists the parts, their order, what each makes possible when released alone, and how each is rolled back. **The choice of not splitting is always included.**

If you split it, each part goes as a feature of its own, with its own approval of the design, working branch, and commits.
One part is taken through verification and the commits before the next one starts. Two are never worked on at the same time.
The reports of research are used again, and only what the earlier parts changed is looked into again.

## When changes from before are left

**If there are changes you have not committed, you are asked to commit or stash them before implementation.** The orchestrator does not clear them away for you.
You can also go on with them left. It keeps a record of the state at the start, and looks at what the roles changed apart from it.
But if they are in a file this design changes, they would get into the commit, so you are asked to clear away that file first.

## When you approve

The design document opens with what you need to decide on approval, in 10 lines at most:
what becomes possible, existing behavior that changes, risks, and what cannot be undone.

It also has the files to change, the acceptance criteria, the order of tasks, what each role takes on, and how to release and roll back.
If the design changes after approval, it shows what changed and asks for approval again.

## When it does not pass

When verification fails, the work goes back according to the cause: code to implementation, acceptance criteria or places to change to design, a missed requirement to research.

- After a fix, `verifier` and `system-security` are always redone
- Deleting or disabling a test, or loosening its conditions, is treated as a fail
- **If it does not pass in three rounds, it stops.** It shows the remaining failures, what was tried, the likely causes, and the ways to go on, and asks you to decide

**Problems that were there before the change are not mixed into it.** You are told about dangerous ones as soon as they are found, and the others are listed in the last report under "Remaining issues".
For a dangerous problem that is not fixed yet, commits and the pull request description carry only an outline. How to reproduce it stays in the reports under `.agent-work/` only.

## When implementation ends partway

`implementer` writes its report each time it finishes a task. If it cannot finish them all, it stops at a good place and reports "partly done".
This is not counted as a fail. The orchestrator asks a new `implementer` for the tasks that are left, and goes on to verification only when all of them are done.
If the same task is left twice in a row, the design is looked at again, or you are asked what to do.

## The records kept

The records of the work stay in `.agent-work/` at the root of the repository. It is added to `.git/info/exclude`, so it does not go into commits.

| File | Content |
|---|---|
| `setup.md` | Results of preparation and the answers. Used for the next feature too |
| `<feature name>/status.md` | The chosen flow and way to proceed, the current stage, the state of each task (T1, T2, …), what comes next. For a split feature, the list of the parts too |
| `<feature name>/questions.md` | Questions and answers |
| `<feature name>/handoffs.md` | List of handoffs (messages from role to role) |
| `<feature name>/reports/` | The reports of the roles and the design document |
| `<feature name>/checks.md` | The checks run and their exit codes |
| `<feature name>/changes.diff` | The diff passed to the roles in verification |

**If it stopped midway, call `/run-agent-graph` again.** You do not have to give a request. If there is a feature that is not finished, it asks whether to go on with it.
If it stopped during implementation, it starts from the tasks that are not done.
You may delete the records of a finished feature (keep `setup.md`).

## Language

Questions, progress, reports, and the design document are written in the language of the conversation.
What stays in the repository, such as code comments, test names, notes, commit messages, and the pull request description, follows the language the repository uses. Preparation finds out which.

## What you do afterwards

The commits on the working branch and the text of the pull request description are ready. You do the push, the creation of the pull request, and the merge.
