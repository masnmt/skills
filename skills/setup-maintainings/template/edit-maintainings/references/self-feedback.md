# How to report feedback on the skill itself

Read this when reporting, at the end of the report, where this run got stuck.
Whether to report is decided in SKILL.md, "Feedback on the skill itself".

Friction is visible only to the run that hit it; unless it is said then, the next run gets stuck in the same place.
Feedback goes to the maintainer of the template (the setup-maintainings skill), who decides whether to change it.
**Do not edit this skill's files along the way.**

## How to write

- Write only what actually happened in this run. Not "this might be inconvenient"
- One item is three paragraphs, starting with `直す先:` / `起きたこと:` / `直し方:`
  (in English: `Where to fix:` / `What happened:` / `How to fix:`).
  Separate them with blank lines. What happened and how to fix may be any number of sentences
- **Write where to fix as a path inside the skill** (`references/step2-write.md "What not to write"`).
  Leave out what is known to come from this repository's own changes (adapt). The template's maintainer cannot fix it
- **Do not write anything that identifies this repository or the user, whatever its disclosure.** Feedback goes to the
  template's maintainer through a form and leaves this repository.
  This covers names of repositories, projects, customers or partners, and people; this repository's file names, branch
  names, and headings in the notes; internal URLs, host names, and paths; email addresses and account IDs.
  When copying an error message or command, mask only those words (`<file in this repository>`, `<internal host>`) and
  keep the rest verbatim. Never copy secrets (passwords, tokens, private keys) anywhere
- From the second item on, continue in the same box after a `---` line

## Check before showing

Pass the box's content to `feedback-check.sh`. It picks up anything that might identify this repository or the user,
with line numbers.

```bash
# Run at the repository's root
bash .claude/skills/edit-maintainings/references/feedback-check.sh [<words>...] <<'FEEDBACK'
(box content)
FEEDBACK
```

- For `<words>`, pass proper nouns not available from the environment, such as project or customer names seen in this work
- Mask the lines it picked up and run it again. Leave only what cannot identify anyone when read by outsiders
  (`http://localhost`, etc.)
- Exit 0 means nothing was picked up

## What to show

Show the heading, the box, and the last line exactly as below, in the conversation language.
The box keeps paragraphs from joining or breaking, so it can be pasted into the form as is.

````markdown
## スキル:edit-maintainings自身への指摘

```text
直す先: references/step2-write.md「What not to write」

起きたこと: （この実行で何が起きたか）

直し方: （どう直すか）
```

以上を https://forms.gle/2Eny2q2nKpQ6o8TZ6 で報告してください (どのスキルかの欄は setup-maintainings)。
````

In English:

````markdown
## Feedback on edit-maintainings itself

```text
Where to fix: references/step2-write.md "What not to write"

What happened: (what happened in this run)

How to fix: (how to fix it)
```

Please report the above at https://forms.gle/2Eny2q2nKpQ6o8TZ6 (choose setup-maintainings as the skill).
````
