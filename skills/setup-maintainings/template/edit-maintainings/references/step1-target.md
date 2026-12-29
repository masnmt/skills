# Step 1: Decide where to write

## Which MAINTAININGS/

Write in the `MAINTAININGS/` nearest to the code you are touching.
If the target place has none yet, read `references/new-app-template.md`, start it, and come back.

## Does it belong in MAINTAININGS at all

MAINTAININGS/ holds only these four kinds.
**The "why" as circumstances of the implementation or its history, cautions against removing things, rejected
ideas, and things not yet decided.**

Everything else goes elsewhere. Sort it here before writing.

- Specification (what is set how, which values must match, known limits), procedures, commands → that directory's README
- Rules about appearance and why they were chosen → the document on appearance (DESIGN.md, etc.) if there is one.
  **Do not move the reasons for design decisions to MAINTAININGS**; without them, that document no longer explains anything
- Cautions for Claude while working → CLAUDE.md. **Ask: "Does it change what the reader (Claude) does next?"**
  If so, it is a rule and goes to CLAUDE.md. If it only says why something was decided, it is a record and goes to
  MAINTAININGS. If both, split it: the rule in CLAUDE.md, the grounds in MAINTAININGS.
  CLAUDE.md is loaded every session, so history written there is a permanent tax
- Documents that are neither notes nor specification (a draft article, a description of the implementation at some point,
  etc.) → ask the user where to put them.
  **Do not put them under `MAINTAININGS/` even if told there is no other place (they should stay private, etc.).**
  Notes are read as circumstances of the current implementation, so an agent would read an old description as the
  current one

**Pass every paragraph through this gate also when README or CLAUDE.md has grown long and you move text to MAINTAININGS.**
Moving it whole puts specification into MAINTAININGS and leaves a hole in the README.
Read each paragraph, move only the why and the history, and leave specification and rules in the original document
(the pointer to the section with the grounds goes where `references/layout.md`, "Guardrail file", says).
Afterwards, check that nothing was dropped with Step 3, "After moving text from an existing document".

**Do not let anything be specified only in MAINTAININGS.**
The specification must stay readable from other files (documents, settings, code) even without these documents.
When in doubt, ask: "If this disappeared, would the specification become unclear?"
If so, it is specification and goes to the README.

## Which file

Pick the file whose area matches from the list in `MAINTAININGS/README.md`.

- **When you add a screen or an area, add a file too, and add it to the list in README.md.**
  Keep the descriptions in the list rough, and do not list section names (they go stale as sections come and go)
- Where README or DESIGN.md has a matching section, use the same heading
- **When in doubt, use the area's file. The shared file (the one that collects overall matters) is only for what affects
  everything.** When a catch-all file grows, everyone touches it and conflicts pile up there

## Next

Read `references/step2-write.md`.
