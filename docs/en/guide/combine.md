# Using them together

Each of the three skills works on its own, but **install both the notes skill and the E2E skill (setup-e2e-cli), and their effects multiply rather than add up.**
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

## Installation order

You can install them in any order. If you already have an E2E setup, installing the notes skill first lets you keep the story behind each E2E failure from the start.

```sh
npx skills add masnmt/skills --skill setup-maintainings -g
npx skills add masnmt/skills --skill setup-e2e-cli -g
npx skills add masnmt/skills --skill gen-commit-message
```
