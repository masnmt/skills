# Step 2: Write

**The main reader is an AI agent.**
People read the notes too, but the rules fit how agents read.
Agents do not read straight through; they `rg` for a symptom or an identifier and read only the sections that match.

## Language

@NOTES_LANG@

## Content

- **Make each section self-contained.**
  Do not write "as mentioned above" or "as written earlier".
  For a reader who reads by section, a premise outside the section does not exist
- **Embed search keys in the text.**
  Readers reach a section through a symptom or an identifier.
  Write the actual error message, setting key, path, or command name verbatim, without rephrasing it
  (as in `failed to chown() the socket`). A summary or a translation does not match in `rg`
- **To every "do not do X", add why, and the symptom when it is ignored.**
  Without the symptom, a reader who ran into it cannot find the section by searching.
  Write it as it is observed, as in "only the CSS and JS fail to load, still with HTTP 200"
- **Mark statements based on measurement as measured.**
  If they cannot be told from guesses, readers give the guesses the same certainty

## What not to write

**Do not write secrets (passwords, tokens, private keys) in any repository.**
Notes stay in the git history and can be recovered after being deleted.
When copying an error message or a setting verbatim, mask only the secret value.

**Whether identifying terms may be written depends on this repository's disclosure.**
The user was asked about it at deployment, and the matching paragraph was placed below.

@DISCLOSURE@

## Format

- Paragraphs take the form of a **bold lead sentence + the reason**. Reading only the leads still gives the outline
- Do not wrap sentences at a column width; break lines at the ends of sentences (one sentence per line)
- Do not append new sections at the end; insert them near related sections
- Only the section for open items goes at the end of the file (its name is in "Language"). If there are none, leave the
  section out

(The reasons for the last three are in the target's `MAINTAININGS/README.md`. Do not write them in both places.)

## Condensing (do not let it only grow)

Readers read by section, so **an old conclusion left in the present tense does the most harm.**
They believe the old one without knowing the new section exists, and if a search key such as an error message
stays in the old section, `rg` leads them there.

- **When a conclusion changes, rewrite that section in place.**
  Do not add a new section next to it and leave the old one. If the history matters, one sentence: "It used to be ..."
- **When a conclusion has been absorbed into code (comments, assertions), tests, checks, or the README, shrink the
  section to a pointer and what is not there.** The git history keeps the full text from before
- **Do not condense "rejected ideas" and "removed rules". Keep them with their measurements.**
  Git history cannot be searched for "what we did not do"; this record alone stops them from coming back

## How to write references

Write them in the form the checks in Step 3 can match.

- A reference to a file is a link: `[shop.md](shop.md)`
- A reference to a section is a link plus the quoted heading, in the form given in "Language".
  Copy the heading as it is. Quoting a passage of the text is also fine, but copy it from the target without changing a
  single character (both the checks and the `rg -F` after a rename match by string)
- Do not use the anchor form (`](file.md#heading)`). Anchors for non-ASCII headings vary between renderers, and the
  checks cannot verify them when they break. The checks in Step 3 report the form itself as not allowed
- **How to point here from the guardrail file is in `references/layout.md`, "Guardrail file".**
  The checks in Step 3 match only that form. Anything else falls outside the net and breaks silently on a rename

## Next

Read `references/step3-verify.md`.
