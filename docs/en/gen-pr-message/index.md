# PR skill

**For people who want to leave pull requests to Claude Code, but are stuck with descriptions that only list the changes and leave reviewers no way to trace the "why".**

It reads the commits and diff since the base branch, writes a Japanese title and description, and pushes and opens the pull request after you confirm.

This documentation calls gen-pr-message the "**PR skill**".
The PR skill writes only in Japanese, so the output examples on these pages are in Japanese.

## Common problems

- **The description is just a list of commits.** It says what changed, but not why
- **The description is written from a diff against a stale base.** The local main is behind, or in a fork setup the local main tracks another remote, so the diff that was read and the diff the pull request shows do not match
- **The repository's pull request template is ignored.** When you pass a description to `gh pr create`, gh does not read the template
- **A long Japanese title gets cut off.** It looks short in characters, but goes over GitHub's limit in UTF-8 bytes
- **A `Generated with Claude Code` line gets added to the end of the description on its own.**

## What sets this skill apart

**It decides the base in the same order as gh, and compares against the latest on the remote.** The base is the branch's `gh-merge-base` setting (the setting `gh pr create` itself reads) if there is one, otherwise `origin/HEAD`.
It always compares against `origin/<base>`, never the local base. Even if the local base is behind or tracks another remote, the changes in the pull request and its description match.

**There is one confirmation.** It shows the title and description in the same form it passes to the pull request (direction, title, description), and the OK line spells out "push and open the pull request".
Nothing is pushed or opened until you enter OK.

```text
main <- feature/login

feat: ログイン画面を追加した

## 概要

…
```

```text
origin/main へ 3 コミット / 5 ファイル変更

OK を入力すると push して PR を作成します。
FILE を入力すると .git/PR_MESSAGE.txt に出力します。
修正箇所があるならその指示を入力してください。
```

## What it does for you

**It picks up why you made the change from the conversation and keeps it in the description.** What changed comes from the diff and commit messages; why it changed comes from the conversation.
If the conversation does not say, it goes back to the commit messages and related issues, and if nothing says, it does not write a reason. It does not fill in guesses.

- **The description has the sections Overview, Background and purpose, Changes, Checks, and Related.** Background and purpose, and Related, are dropped whole when they cannot be read from the changes. Checks lists what the reviewer should check from here on, not what the writer has already checked
- **If there is a pull request template, it writes in that structure.** If the content does not fit the structure, it stops instead of using a different format
- **It measures the title's bytes after writing it.** Over 72 bytes, it takes a version with content trimmed, and shows the original in the confirmation
- **Even when it does not open the pull request, it keeps the description in `.git/PR_MESSAGE.txt`.** That is when gh is missing, creation failed, or you do not want to open it yet (you enter FILE). It is written in a form that can be fed back as is
- **When the SSH key cannot push, it can push again over HTTPS with gh's credentials (when the remote is on github.com).** This uses different credentials, so it always asks first. It does not change the repository's settings
- **It does not add attribution (lines like `Generated with Claude Code` at the end of the description), and shows the settings that stop it.**

## Using it with the commit skill

The [commit skill](/en/gen-commit-message/) keeps why a change was made in the commit message.
The PR skill picks up a "why" that is not in the conversation from the commit messages, so the reasons make it into the description even for commits made in another session, or on someone else's branch.

## What to read next

- [Usage](./usage) — installation, how to call it, the flow, and when it stops
- [Installation](/en/guide/install)
