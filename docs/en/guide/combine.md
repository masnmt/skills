# Using them together

Each skill works on its own, but **install both the notes skill and the E2E skill (setup-e2e-cli), and their effects multiply rather than add up.**
And the effect grows over time.

## What the two make up for in each other

| | What it protects | Weakness when installed alone |
|---|---|---|
| E2E skill | Checks "not broken" on every commit | When a test fails, it does not tell you why that behavior is needed. The agent may fix it by changing the test to match |
| Notes skill | Keeps "why things are the way they are", and has the agent read it before deleting anything | The notes alone cannot check whether the "why" they record still holds |

## How the cycle works

1. The agent changes code and commits
2. After the commit, the E2E skill's `check` runs all the E2E tests in the background
3. If a test fails, the agent reads the notes before fixing it. If the notes record a trap hit in the same place before, or a reason not to delete something, the agent can choose a fix that keeps the behavior that must be kept, instead of bending the test to match and deleting that behavior
4. The agent adds the story of the fix (new traps hit, what it measured, options it passed over) to the notes
5. The next agent to touch the same place reads the notes from the start. It does not hit the same trap or repeat the same investigation

**Each E2E failure grows the notes, and the grown notes make the next fix faster and more correct.**
A "do not delete" written in the notes is no longer just a written promise once a spec checks it.
The more specs and notes you have, the more each is worth to the other.

## With the commit skill (gen-commit-message)

Commit messages keep the "why" too.
The notes hold "why it is still this way" section by section, and commit messages hold "what was changed at the time, and why".
You can reach the reason both from a commit found with `git blame` and from the notes.

**Even when the notes are kept in a separate repo (the layered layout), you can ask for all the commits at once.**
Changes to the notes do not appear in the original repository's `git status`, but the commit skill finds repos layered on the same working tree by itself.
When it finds one, it splits the changes in the original repository and in the notes by subject, writes the messages, shows the confirmations side by side, and commits the notes with the alias that operates on the notes (`git mt`).
Code changes and the notes that record their "why" line up in the same units, even across separate repos ([Confirmation and committing](/en/gen-commit-message/confirm-and-commit)).

## Combining with the HTTPS skill (setup-local-https)

**If you don't have the Docker environment the E2E skill needs, create one with the HTTPS skill first.**
The E2E skill runs E2E by piggybacking on the Docker compose that the target app runs in.
If the app doesn't run in Docker yet, create an environment for a PHP site or static files with the HTTPS skill, and the E2E skill can piggyback on that compose.

- **The E2E skill cannot piggyback on the HTTPS skill's `proxy` setup (Caddy in front of a dev server running on the host).** Caddy runs on the host network, so there is no compose network for the E2E containers to join.
  If the dev server runs on the host, the E2E skill designs an E2E-only dev stack on the spot ([Generation flow](/en/setup-e2e-cli/generate))
- The HTTPS skill's environment is opened with `*.localhost` names and mkcert certificates. The settings for connecting from the E2E containers (redirecting the connection target, accepting the certificate warning) are adjusted when the E2E skill generates its setup ([Environment variable contract](/en/setup-e2e-cli/contract))
- Piggybacking the E2E skill on an environment created by the HTTPS skill has not been run end to end yet

## With the graph engineering skill (setup-agent-graph)

**The graph engineering skill works on its own, but uses the other skills if they are there.**
Which ones to use is checked in the preparation of the first `/run-agent-graph` and settled after asking you.

| Other skill | How it is used within the graph engineering skill |
|---|---|
| Notes skill | The roles in research, design, and implementation read the notes before touching anything. `integrator` writes the reasons for decisions and the rejected ideas in the notes |
| E2E skill | `verifier` runs E2E with `e2e-cli.sh` |
| Commit skill | `integrator` proposes how to split the commits and their titles, and the orchestrator gets your confirmation and commits |
| PR skill | The graph engineering skill stops at the commits and the description, so you can ask the PR skill for the push and the pull request after that |

- In a repository with neither a place for notes nor a tool for E2E, you are asked during preparation what to do. Install the notes skill and the E2E skill first, and it does not stop there
- Combining it with the notes skill and the E2E skill has not been run end to end yet

## Installation order

You can install them in any order. If you already have an E2E setup, installing the notes skill first lets you keep the story behind each E2E failure from the start.

```sh
npx skills add masnmt/skills --skill setup-maintainings -g
npx skills add masnmt/skills --skill setup-e2e-cli -g
npx skills add masnmt/skills --skill gen-commit-message
```
