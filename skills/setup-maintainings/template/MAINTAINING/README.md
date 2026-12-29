# Design records of the skills

A place to record the design decisions behind this repository's skills (`.claude/skills/<skill>/`).
There is one file per skill (`<skill name>.md`). They are not read at run time.

**Whoever changes a skill reads its file before the change and adds to it afterwards.**
Add decisions and their grounds: the reason for the change, measurements such as false positives, rejected ideas, and
conditions for going back.
Without them, the next person repeats the same trial and error, or breaks a rule whose reason is unknown.

Two rules for writing, both to avoid conflicts when several people edit at once.

- **Do not append new sections at the end; insert them near related sections.**
  Additions at the end always conflict over the same lines, even when their contents are unrelated
- **Do not wrap sentences at a column width; break lines at the ends of sentences (one sentence per line).**
  Changing one word then does not reflow the whole paragraph in the diff

And two about what this place is.

- **Do not point here from files read at run time (the body of SKILL.md, `references/`).**
  Only comments in SKILL.md's frontmatter may point here.
  A pointer from the body makes every use of the skill read the design record too, and slows it down.
  Design records are for people who change the skill, not instructions for running it
- **They are not the notes about the code (`MAINTAININGS/`).**
  Those hold the "why" of this repository's code; these hold the "why" of a tool, the skill.
  The names are alike because the roles are, but the reference discipline differs (`MAINTAININGS/` only from the guardrail
  file, which the skill's `references/layout.md` decides; this place only from a skill's frontmatter)
