# Graph engineering skill

**For people who want to leave adding features to Claude Code, but have been hurt when researching, deciding, building, and checking ran together in one conversation and the gaps showed up only afterwards.**

It sets up in your repository a way to divide adding a feature into the stages of research, design, implementation, verification, and integration, and to give them to 11 roles (agents).

In this documentation, setup-agent-graph and the run-agent-graph it deploys are together called the "**graph engineering skill**".
The name comes from seeing the roles as nodes and what is passed from role to role as edges: the whole way of working becomes one graph (graph engineering).

Questions, progress, reports, and the design document are in the language of the conversation. The instructions of the deployed skills and agents are in English.

## Common troubles

- **Whoever built it also checks it, so oversights go straight through.** When the same conversation that implemented it says "the tests pass", you cannot tell whether they were written from the acceptance criteria or fitted to the implementation
- **Something undecided was filled in by guessing.** What to show when stock is 0, or who may see it, was decided without asking you
- **Checks of permissions and personal information are missing from some features.** It looks when asked, but you forget to ask every time
- **Unrelated files were changed too.** How far the change may go was not decided before starting
- **When long work stops midway, you cannot tell how far it got.**

## What you get

**With `/run-agent-graph <what to make>`, a different agent for each stage takes it from research to commit.**

```text
/run-agent-graph Show "Low stock" in the product list for products with 3 or fewer in stock
```

- **The role that builds and the role that checks are separate.** The verifying role writes tests from the acceptance criteria in the design document. Pass or fail is decided from the exit codes of tests and checks, not from what an agent reports
- **What has no rule to be found is asked before design.** Instead of being filled in by guessing, it becomes a question with choices and a recommendation
- **Implementation starts after you approve the design.** The files to change, the acceptance criteria, and how to roll back are in one design document, so you can fix it before there is any code. For each feature you can also choose to run to the end without waiting
- **Rules on permissions and a check for holes are part of the stages.** A table of who can do what, and a list of operations that must not be possible, are made before the design. Every code change is checked for holes that could be attacked
- **There is a light flow for small changes.** For fixing wording or looks, the number of agents launched can be cut to six
- **It proposes splitting a large feature when it can be split.** It looks at whether there are parts that can each be released alone and rolled back alone. You choose whether to split ([When the feature is large](./run#when-the-feature-is-large))
- **If it stops midway, you can go on from there.** The state of each task, questions and answers, reports, and results of checks stay in `.agent-work/`. They do not go into commits

**It does not push, create the pull request, or merge.** It stops at the commits on a working branch and the text of the pull request description.

## When it does not fit

- **When you want to keep usage low.** One run launches many agents: six in the light flow, more in the normal flow, plus one for preparation the first time in a repository
- **When you are trying something out.** If you are making it while deciding what you want, an ordinary conversation is faster
- **When it is not a website.** What the roles check is written for websites with screens, permissions, a database, and notifications. To use it for something else, change the definitions of the roles after deploying

## What to read next

- [Usage](./usage) — installation, deploying, what is placed, updating
- [How a feature is added](./run) — choosing the flow, stages and roles, what you are asked, the records kept
- [Installation](/en/guide/install)
