# Usage

A skill that reads the commits and diff from the base branch to the current branch, writes a Japanese pull request title and description, and opens the pull request on GitHub after you confirm.

## Installation

The steps to install all five skills at once are in [Installation](/en/guide/install). To install only this skill:

```sh
npx skills add masnmt/skills --skill gen-pr-message
```

By default, it is installed only in the project where you run the command. To use it in every project, add `-g`.

Opening the pull request needs [gh (GitHub CLI)](https://cli.github.com/). Without gh, it still writes the title and description, and writes them to `.git/PR_MESSAGE.txt` ([Requirements](/en/guide/requirements)).

## How to call it

- Call it with `/gen-pr-message`, or ask it to "open a PR"
- An argument becomes an instruction for that run (`/gen-pr-message develop に向けて`, "target develop")
- It can also open a pull request for a branch other than the one you are on (`/gen-pr-message feature-x の PR を作って`, "open a PR for feature-x"). The source branch must exist locally

## Flow

1. Runs the preparation in one go. Decides the base branch, fetches from origin, looks for a pull request template, and reads the commits and diff
2. Checks the base. It asks only when you gave one as an argument, or when the local base tracks a remote other than origin
3. Writes the title and description. What changed comes from the diff and commit messages; why it changed comes from the conversation
4. Shows the title and description in the same form it passes to the pull request, and asks you to confirm
5. When you enter OK, it pushes first if the branch is not pushed yet, opens the pull request, and shows its URL

## Reading the confirmation

The confirmation shows exactly what goes into the pull request.

```text
main <- feature/login

feat: ログイン画面を追加した

## 概要

…
```

- The first line is the direction of the pull request (`<base> <- <source branch>`). The base is the branch name only
- Next is the title, and the description starts after that

Below it come the counts, notes, and what you can enter.

```text
origin/main へ 3 コミット / 5 ファイル変更
# タイトルが 72 バイトを超えたので短くしました (54 / 元案 102)。
#   元案: feat: PR テンプレートの探索を 3 か所に広げ複数テンプレート形式に対応した

OK を入力すると push して PR を作成します。
FILE を入力すると .git/PR_MESSAGE.txt に出力します。
修正箇所(タイトル等)があるならその指示を入力してください。
```

- The `#` lines appear only when something needs your judgment: it shortened the title, added a section beyond the five, found several pull request templates, and so on
- The OK line changes to match what will happen. If the branch is already pushed it only says it will open the pull request; if gh is missing it says it will write to `.git/PR_MESSAGE.txt`
- Enter **FILE** to write to `.git/PR_MESSAGE.txt` without opening the pull request. Use it when you want to open it after a review, for example
- Any other input is read as a correction; it fixes the text and shows the confirmation again

## When it stops or asks

| What happened | What the skill does |
|---|---|
| The base branch cannot be decided | Asks for the name of the branch the pull request goes into |
| The target branch is not on origin and exists only locally (such as the lower branch of stacked pull requests) | Tells you to push it first, and stops. The skill does not push the target branch |
| `origin/HEAD` points to a branch that is not on the remote | Shows the command that fixes it (`git remote set-head origin --auto`) and stops. The skill does not run it |
| Cannot fetch from origin | Asks whether to continue with what was last fetched |
| There are no commits | Says there is nothing to open a pull request for, and stops |
| The content does not fit the pull request template's structure | Stops instead of using a different format |
| SSH cannot push (when the remote is on github.com) | Asks whether it may push over HTTPS with gh's credentials. It switches only for that one push and does not change the repository's settings. If you push yourself and say so, it only opens the pull request |
| The pull request could not be opened | Tells you why, and that the description was written to `.git/PR_MESSAGE.txt`. If a previous file exists, it keeps it under a name with its date and time |

It writes under `.git/` so the file does not show up in `git status` or slip into the next commit.
Saved-aside files are not deleted automatically.

## What it does not do

- **It does not skip the confirmation to push or open the pull request.** Nothing happens until you enter OK
- **In a repository with a pull request template, it does not open a pull request in a different format.**
- **It does not rewrite the repository's settings.** Fixing `origin/HEAD` is only suggested, and switching to HTTPS lasts only for that one push
- **It does not rewrite files in the working tree.** It uses only Bash and Read
- **It does not write a guessed "why".** If neither the conversation nor the commit messages give a reason, it does not write one
