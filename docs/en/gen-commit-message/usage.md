# Usage

This skill compares the working tree with HEAD, writes a commit message in the repository's language and style, and commits after getting confirmation.

## Installation

Steps to install all three skills at once are in [Installation](/en/guide/install). To install only this skill, run the following.

```sh
npx skills add masnmt/skills --skill gen-commit-message
```

By default, it is installed only in the project where you ran the command. To use it in every project, add `-g`.

## How to invoke it

- Call it with `/gen-commit-message`, or ask something like "commit this" or "write a commit message"
- Arguments become instructions for that run (`/gen-commit-message write it in English`)

## Flow

1. Read the diff (`git status -uall` and `git diff HEAD`). Lock file diffs are not read
2. Write the title and the change details. What changed comes from the diff; why it changed comes from the conversation
3. Decide the notes paragraph. It picks up from the conversation what is not in the diff, such as manual migration that is needed or what could not be verified
4. Decide the commit units. If there are several subjects it proposes splitting them; if the change continues the previous commit it proposes amend
5. Lay out the full message and the files that go into the commit and those that don't, and get confirmation
6. Type OK and it commits. Afterwards, depending on how much change has piled up, it prompts `/simplify` and the like

The following pages have the details.

- [Message format](./message) — rules for the title, change details, and notes
- [Confirmation and committing](./confirm-and-commit) — reading the confirmation, splitting commits (bundles), amend, layered repos, hook failures
- [Prompting /simplify and /code-review](./simplify) — the line shown after committing
- [Handling attribution](./attribution) — why `Co-Authored-By:` and the like are not added, and the setting that stops them

## What it does not do

- **It does not push.** It stops at the commit
- **It does not rewrite files.** Its only tools are Bash and Read; it just reads the working tree and commits
- **It does not commit without confirmation.** Nothing is committed until OK is typed
- **It does not guess why.** If neither the conversation nor the diff gives a reason, it leaves the reason out, or asks when the answer changes the shape of the message
