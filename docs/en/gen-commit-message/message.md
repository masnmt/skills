# Message format

```
Title

- Change detail 1
- Change detail 2

(Notes. Omit if none)
```

## Title

**It says what the repository is like after the change.** Not what was done.

Not written:

- Running checks or tests. If they pass as a result of a fix, it writes the fix
  ("Resolve shellcheck warnings" rather than "Pass shellcheck")
- Stages of work ("Start X", "First pass at X")
- Verbs alone that say nothing ("enhance", "improve", "adjust"). Fine when they come with what changed and how

## Change details

- In Japanese, every item ends with 「〜した」. In English, use the imperative ("Add", "Stop", etc.) and no trailing period on the title
- One item holds one change, one line by default. At most 3 lines when wrapped
- Give only one reason. Choose the most important "why"
- No repro steps, measurements, or investigation history. Those go in code comments or the PR
- About 10 items at most. More means it considers splitting the commit
- With several parallel subjects, nest one level

**What can be seen from the diff is not written.** The same goes for numbers like "N became M".

## Notes

The notes paragraph holds what the change description alone does not convey and what affects what the reader does or decides. Omit it if there is nothing.

Written:

- What the reader must do by hand (manual migration, restart, leftovers to delete)
- Deliberately unfinished work and known bugs
- What could not be verified
- Conditions for going back ("Chose A; revisit if B happens")

Not written:

- That tests or checks passed
- History of the work or impressions
- Things whose subject is the writer ("I checked X")

## Additions to CLAUDE.md

When an addition to CLAUDE.md just accompanies other changes, it is left out of the title and written as the last change detail.
When CLAUDE.md itself is the subject, it goes in the title like any other file.

## Matching against the existing style

On the first use in a session, it looks at the 5 most recent commits.
If the title's form (such as Conventional Commits' `feat:`) or whether there is a body differs from this format, it asks which to follow.

- Merge commits, bot commits (whose author ends with `[bot]`), and `Revert "…"` commits are not counted. They were not written by a person choosing a style
- The title and body forms are not matched to the existing ones automatically. If it kept matching them, a repository could never move to this skill's format (the language is matched, as below)
- To have it follow without asking, write the style in the repository's CLAUDE.md ([Matching the repository](./repo-style))
- A style given within the session takes precedence ("write it in English", "follow Conventional Commits", etc.)

The language follows the recent commits without asking.

- If the 5 recent commits are all in one language, it writes in that language. It asks nothing
- If languages are mixed, it lists the 5 titles in order and asks which to write in. It does not decide by majority or by the newest
- When there are too few commits to decide (a newly created repository, etc.), it writes in the conversation language and says so in the confirmation
- The confirmation and questions are written in the conversation language, not the message language
