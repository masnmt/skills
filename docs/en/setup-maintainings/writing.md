# Writing notes

These are the rules for writing notes that the deployed edit-maintainings skill carries.
The skill runs when, during work, you ask something like "keep this finding," "record how we got here," or "document the trap we hit this time."
It is not used when you only read the notes (such as checking before removing something).

## Steps for writing

| Step | What it does |
|---|---|
| 1. Decide where to write | Tells whether something belongs in the notes, and picks which file in which `MAINTAININGS/` |
| 2. Write | Writes by rules that assume the main reader is an AI agent |
| 3. Check and report | Runs the machine checks, cleans up references, and reports |

### 1. Decide where to write

The notes hold only **the "why" as circumstances of the implementation or its history, cautions against removing things, rejected ideas, and things not yet decided**.
Everything else goes somewhere else.

| Content | Where it goes |
|---|---|
| Spec (what is set up and how, known limitations), procedures, commands | The README of that directory |
| Visual rules and the reasons for them | A visual design document such as DESIGN.md |
| Working cautions for Claude | CLAUDE.md. Tell them apart by asking "does it change what the reader (Claude) does next?" |
| Documents that are neither notes nor spec (such as an article draft) | Not in the notes; it asks you where to put them. An outdated explanation mixed in would be read by the agent as the current implementation |

If there are both a rule and its rationale, put the rule in CLAUDE.md and the rationale in the notes, and point to the rationale from next to the rule.
**Don't create spec that is written only in the notes.** When unsure, ask "if this disappeared, would the spec become unclear?"

### 2. Write

Notes are written in the language chosen at deployment ([The language of the notes](./deploy#the-language-of-the-notes)), even when the conversation is in another one.

Agents don't read straight through; they `rg` (ripgrep) for a symptom or an identifier and read only the sections that match. The rules are made for that.

#### Content

- **Make each section self-contained.** Don't use "as mentioned earlier" or "as written above"
- **Embed search keys in the text.** Write error messages, setting keys, paths, and command names verbatim, without rephrasing them
- **To a "don't do X," add why, and the symptom when it is ignored.** Without the symptom, someone who runs into it can't find it by searching
- **Mark what you actually measured as "measured" (実測 in Japanese notes).** This tells it apart from guesses

#### Format

- Paragraphs take the form of a bold lead sentence followed by the reason
- Don't wrap sentences at a column width; break lines at the ends of sentences (one sentence per line)
- Don't append new sections at the end; insert them near related sections. Only "Not yet decided" (まだ決まっていないこと in Japanese notes) always comes last in the file

#### What not to write

Secrets (passwords, tokens, private keys) are not written in any repository.
Whether identifying terms may be written depends on the repository's disclosure ([Disclosure](./disclosure)).

#### How to write references

- A reference to a file takes the form of a link: `[shop.md](shop.md)`
- A reference to a section is "link + quoted heading": ``[`common.md`](common.md), "Test DB"``, or ``[`common.md`](common.md) の「テストの DB」`` in Japanese notes. Copy the heading without changing a single character
- Don't use the anchor form (`](file.md#見出し)`). Anchors for Japanese headings vary from processor to processor, and when they break, the checks can't verify them

#### Condensing

- When a conclusion changes, rewrite that section in place (don't add a new section next to it and leave the old one)
- When a conclusion has been absorbed into code, tests, or the README, shrink the section to a pointer plus what isn't there
- Don't condense "rejected ideas" or "removed rules." History can't be searched for "what we didn't do"

### 3. Check and report

`.claude/skills/edit-maintainings/references/maintainings-checks.sh` checks eight things.

- That the list in `README.md` matches the actual files
- Broken links
- Broken quoted references
- Links in the anchor form (against the convention)
- Whether "Not yet decided" is the last section
- Line counts of files with 300 lines or more (not pass or fail, but a report of candidates for condensing)
- The line count of `CLAUDE.md` at the repository root when it has 100 lines or more (likewise)
- Broken pointers from files that hold the guardrail (the rules told to the agent every session)

## Feedback on the skill itself

The deployed skill, too, gives feedback at the end of its report when it got stuck somewhere during a run.
In the report form, choose setup-maintainings in the skill field ([Feedback](/en/guide/feedback)).
In a repository where you want feedback to go somewhere else, rewrite the last line of `.claude/skills/edit-maintainings/references/self-feedback.md`.
