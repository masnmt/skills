# How to report feedback on the skill itself

Read this when reporting, at the end of the commit report, where this run got stuck.
Whether to report is decided in SKILL.md, "Feedback on the skill itself".

## How to write

- One item is three paragraphs, starting with `直す先:` / `起きたこと:` / `直し方:`
  (in English: `Where to fix:` / `What happened:` / `How to fix:`).
  Separate the paragraphs with blank lines. What happened and how to fix may be any number of sentences
- **Write where to fix as a path inside the skill** (`references/commit-amend.md "Hunk bundles"`).
  Not the absolute path where it is installed (`~/.claude/skills/…`); that differs per user
- **Do not write anything that identifies the working repository or the user.**
  Feedback is sent to the skill's maintainer through a form and leaves the working repository.
  This covers names of repositories, projects, customers or partners, and people;
  the working repository's file names, branch names, and commit messages;
  internal URLs, host names, and paths; email addresses and account IDs.
  When copying an error message or command, mask only those words and keep the rest verbatim
  (`<file in the working repository>`, `<internal host>`).
  Never copy secrets (passwords, tokens, private keys) anywhere
- From the second item on, continue in the same box after a `---` line

## Check before showing

Pass the box's content to `feedback-check.sh`. It picks up anything that might identify the working
repository or the user, with line numbers.
Run it in the working repository (it takes names from git).

```bash
bash "<skill directory>/references/feedback-check.sh" [<words>...] <<'FEEDBACK'
(box content)
FEEDBACK
```

- For `<words>`, pass proper nouns not available from the environment,
  such as project or customer names seen in this work
- Mask the lines it picked up and run it again.
  Leave only what you judge cannot identify anyone when read by outsiders (`http://localhost`, etc.)
- Exit 0 means nothing was picked up

## What to show

Show the heading, the box, and the last line exactly as below, in the conversation language.
The box keeps paragraphs from joining or breaking, so it can be pasted into the form as is.

````markdown
## スキル:gen-commit-message自身への指摘

```text
直す先: references/commit-amend.md「Hunk bundles」

起きたこと: （この実行で何が起きたか）

直し方: （どう直すか）

---

直す先: （2 件目）
…
```

以上を https://forms.gle/2Eny2q2nKpQ6o8TZ6 で報告してください。
````

In English:

````markdown
## Feedback on gen-commit-message itself

```text
Where to fix: references/commit-amend.md "Hunk bundles"

What happened: (what happened in this run)

How to fix: (how to fix it)

---

Where to fix: (second item)
…
```

Please report the above at https://forms.gle/2Eny2q2nKpQ6o8TZ6
````
