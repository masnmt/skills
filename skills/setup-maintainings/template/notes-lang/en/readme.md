# Notes for changing <target>

Documents for maintainers and AI agents. They hold **the "why" as circumstances of the implementation or its
history, cautions against removing things, rejected ideas, and things not yet decided.**

**The specification must be readable from the other files (documents such as README.md, settings, code) even
without these documents.** Do not copy the specification here, and do not let anything be specified only here.

```
MAINTAININGS/
  README.md       This document
  <area>.md       <rough description>
```

**Keep the descriptions in the list above rough, and do not list section names.** They cannot keep up with
sections being added or moved, and go stale.

**When you rename a heading or move a section to another file, run `rg -F '"Old heading"'` at the repository's
root and fix the references too.** Cross-references have the form "file name + quoted heading", so a rename
breaks them silently. A reference to a file itself is written as a link (`[README.md](README.md)`).

**Do not append new sections at the end; insert them near related sections.**
If everyone appends at the end, unrelated additions fight over the same lines and always conflict.

**Do not wrap sentences at a column width; break lines at the ends of sentences (one sentence per line).**
With wrapping, changing one word reflows the whole paragraph in the diff and conflicts with whoever edited the
next sentence.
Do not reformat existing paragraphs all at once (it dirties the history). Fix paragraphs as you touch them.

**Put things not yet decided in "Not yet decided" at the end of each file.**
It is the exception to where new sections go: this section always comes last.
