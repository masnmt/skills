# Glossary

These are the terms used in this documentation, with links to the pages that explain them in detail.

## git

| Term | Meaning |
|---|---|
| <span class="nowrap">working tree</span> | The directory where you edit files. Where a repository is cloned to |
| <span class="nowrap">git dir</span> | The directory where git keeps history, the index, and config. Usually `.git/` directly under the working tree. A git dir and a working tree together make one repository |
| <span class="nowrap">layered repo</span> | A repository with a second git dir that points at the same working tree. Its changes do not appear in the original repo's `git status` ([Confirmation and committing](/en/gen-commit-message/confirm-and-commit)) |
| <span class="nowrap">hunk</span> | One block of changes in a diff |
| <span class="nowrap">amend</span> | Remaking the previous commit to add changes to it (`git commit --amend`) |

## Notes skill

| Term | Meaning |
|---|---|
| <span class="nowrap">notes skill</span> | The name for setup-maintainings together with the skill it deploys into a repository to write notes ([Notes skill](/en/setup-maintainings/)) |
| <span class="nowrap">notes</span> | Documents that record the code's "why", cautions about what not to delete, options passed over, and what is still undecided. They do not describe the specification |
| <span class="nowrap">guardrails</span> | Short rules written in a file the agent reads every session, such as "read the notes before deleting settings or code" |
| <span class="nowrap">layout</span> | How the notes are kept. There are two: the standard layout and the layered layout ([Layouts](/en/setup-maintainings/layouts)) |
| <span class="nowrap">layered layout</span> | A layout that keeps only the notes in a separate git repository, layered on the same working tree |
| <span class="nowrap">notes layer</span> | In the layered layout, the separate repository that holds only the notes |
| <span class="nowrap">public side</span> | In the layered layout, the original repository the notes are layered on. It is called this even if it is not public |
| <span class="nowrap">`git mt`</span> | The git alias that operates on the notes layer. `git mt status` is `git status` aimed at the notes layer |
| <span class="nowrap">template</span> | The set of files that setup-maintainings and setup-agent-graph each hold as the source of what they deploy |
| <span class="nowrap">adapt</span> | Adjusting the deployed skill to fit the repository |
| <span class="nowrap">inbox</span> | Where a new version of the template is placed (`_version-<version>/`). You take it in by following the steps inside ([Taking in updates](/en/setup-maintainings/update)) |
| <span class="nowrap">disclosure</span> | Whether the repository is public. It decides whether project-specific terms may be written in the notes ([Disclosure](/en/setup-maintainings/disclosure)) |

## Commit skill

| Term | Meaning |
|---|---|
| <span class="nowrap">commit skill</span> | What this documentation calls gen-commit-message ([Commit skill](/en/gen-commit-message/)) |
| <span class="nowrap">bundle</span> | Each unit when the changes are split into several commits. Not a commit yet, but a proposal of how to split them ([Confirmation and committing](/en/gen-commit-message/confirm-and-commit)) |
| <span class="nowrap">hunk bundle</span> | A bundle committed hunk by hunk, when one file spans several bundles |
| <span class="nowrap">attribution</span> | Lines such as `Co-Authored-By:` that Claude Code instructs the agent to add at the end of a commit ([Handling attribution](/en/gen-commit-message/attribution)) |
| <span class="nowrap">mark</span> | A ref (`refs/simplify/last`) placed at the commit where the results of `/simplify` or `/code-review` were committed ([Prompting /simplify and /code-review](/en/gen-commit-message/simplify)) |

## PR skill

| Term | Meaning |
|---|---|
| <span class="nowrap">PR skill</span> | What this documentation calls gen-pr-message ([PR skill](/en/gen-pr-message/)) |
| <span class="nowrap">base branch</span> | The branch the pull request goes into. Decided from the branch's `gh-merge-base` setting, or from `origin/HEAD` ([Usage](/en/gen-pr-message/usage)) |
| <span class="nowrap">remote-tracking branch</span> | A local copy of a remote branch (`origin/main`, etc.), updated by fetch. The PR skill compares against this, not the local base |
| <span class="nowrap">pull request template</span> | A skeleton for pull request descriptions kept in the repository (`.github/pull_request_template.md`, etc.). If one exists, the PR skill follows its structure |
| <span class="nowrap">`.git/PR_MESSAGE.txt`</span> | The file the PR skill writes the title and description to when it does not open the pull request. It can be fed back as is to open it later |

## E2E skill

| Term | Meaning |
|---|---|
| <span class="nowrap">E2E skill</span> | The name for setup-e2e-cli together with the E2E setup it generates ([E2E skill](/en/setup-e2e-cli/)) |
| <span class="nowrap">`e2e-cli.sh`</span> | The generated CLI. A thin file that only exports the repository's values and loads the assets ([Commands](/en/setup-e2e-cli/commands)) |
| <span class="nowrap">assets</span> | The Docker settings and scripts placed in `e2e/lib/`, the same in every repository (`compose.yml`, `Dockerfile`, `common.sh`, etc.) |
| <span class="nowrap">`E2E_ID`</span> | A name given to each `e2e-cli.sh`. Container names, locks, and the URLs of the views are kept apart by it |
| <span class="nowrap">dev mode</span> | Tests against the running dev server (`run` / `ui` / `report`) |
| <span class="nowrap">build mode</span> | Serves the app as a production bundle and tests it (`--build`, `check`) ([--build and check](/en/setup-e2e-cli/build-mode)) |
| <span class="nowrap">shared viewer</span> | A Caddy that gathers the `report` and `ui` views onto one host port. One runs per repository ([Shared viewer and ui --vnc](/en/setup-e2e-cli/viewer)) |
| <span class="nowrap">noVNC</span> | VNC viewed in a browser. Used with `ui --vnc` to watch the screen of the browser under test |

## HTTPS skill

| Term | Meaning |
|---|---|
| <span class="nowrap">HTTPS skill</span> | The name for setup-local-https ([HTTPS skill](/en/setup-local-https/)) |
| <span class="nowrap">mkcert</span> | A tool that creates a local certificate authority and issues certificates from it. Once the authority is in the machine's trust store, browsers trust the certificates it issues |
| <span class="nowrap">`*.localhost`</span> | Names that browsers and curl send to this machine without a DNS lookup. They open without editing `/etc/hosts` |
| <span class="nowrap">terminate TLS</span> | Decrypt HTTPS and pass requests on over HTTP. In the HTTPS skill's environments, Caddy in front does this |

## Graph engineering skill

| Term | Meaning |
|---|---|
| <span class="nowrap">graph engineering skill</span> | The name for setup-agent-graph together with the run-agent-graph it deploys ([Graph engineering skill](/en/setup-agent-graph/)) |
| <span class="nowrap">role</span> | An agent that takes on part of a stage. Each has a definition in `.claude/agents/`. There are 11 |
| <span class="nowrap">orchestrator</span> | The Claude you are talking with. It launches the roles, and takes on the questions, the judgment of pass or fail, and the records |
| <span class="nowrap">the map</span> | The stages, roles, and rules for handoffs that every role reads when it starts (`workflow-map`) |
| <span class="nowrap">handoff</span> | A message from role to role. It is written in a report with the receiver's name, and the orchestrator passes it on |
| <span class="nowrap">light flow</span> | A way of working for small changes that gets by with launching six agents ([How a feature is added](/en/setup-agent-graph/run)) |
