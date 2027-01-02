# Feedback

When a skill gets stuck somewhere during a run, it outputs "feedback on the skill itself" at the end of its report.
This is how friction that only a real run can see reaches the maintainer, right when it happens.

## What feedback looks like

The heading contains the skill's name, the feedback items are listed in a box, and a final line gives the form to report to.

````markdown
## Feedback on gen-commit-message itself

```text
Where to fix: references/commit-amend.md "Hunk bundles"

What happened: (what happened in this run)

How to fix: (how to fix it)
```

Please report the above at https://forms.gle/2Eny2q2nKpQ6o8TZ6
````

- One item is three paragraphs (`Where to fix:` / `What happened:` / `How to fix:`), and from the second item on, items are separated by a `---` line.
  The commit skill, the notes skill, and the graph engineering skill write them in the conversation language; the PR skill, the E2E skill, and the HTTPS skill write them in Japanese (`直す先:` / `起きたこと:` / `直し方:`)
- Where to fix is written as a path inside the skill (not the absolute path where it is installed)
- If nothing got stuck, nothing is output
- A skill never fixes its own files. The maintainer decides whether to fix them

Besides the skills in this repository, feedback is also output by the skill that setup-maintainings deploys into a repository, by the E2E setup that setup-e2e-cli generates (`e2e-cli.sh` and the assets in `lib/`), and by the run-agent-graph that setup-agent-graph deploys.

## How to send it

In the [form](https://forms.gle/2Eny2q2nKpQ6o8TZ6), choose which skill the feedback is about, and paste the contents of the box as is.

For feedback from something a skill deployed or generated in a repository, choose the skill it came from (for run-agent-graph, setup-agent-graph).

## Proper nouns

Feedback leaves the working repository through the form. So the skills are instructed not to write the following.

- Names of repositories, projects, customers or partners, and people
- The working repository's file names, branch names, and commit messages
- Internal URLs, host names, and paths; email addresses and account IDs
- Secrets (passwords, tokens, private keys)

Before outputting it, the skills are made to check the draft with `feedback-check.sh`.
It picks up suspicious lines: the repository and user names taken from git, and anything shaped like an absolute path, URL, or email address.
However, it cannot pick up proper nouns found in neither git nor its arguments (such as a customer name in the text). **Read it once before sending.**
