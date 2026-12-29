# Step 3: Check and clean up

## Machine checks

Run them on the MAINTAININGS directories you touched (more than one is fine).

```bash
# Run at the repository's root
.claude/skills/edit-maintainings/references/maintainings-checks.sh <path to MAINTAININGS>
```

There are eight checks.
The list in README against the actual files / broken links / broken quoted references / anchor links (not allowed) /
whether the section for open items comes last / files with 300 lines or more / the length of CLAUDE.md at the
repository's root when it has 100 lines or more / broken pointers from the guardrail file (`references/layout.md`,
"Guardrail file").
The two about length are not failures; they report candidates for condensing.

Reading the output:

- Nothing under `=== <dir> ===` means no findings
- **If there is no `=== ` at all, the checks did not run**
- Fix the findings and run it again. If something cannot be fixed, do not leave it silently; write it in the report

## After renaming or moving a heading

Find the references and fix them too.
Cross-references are matched by string, so a rename breaks them silently.
The guardrail file (`references/layout.md`, "Guardrail file") also refers to headings by name.

```bash
# Run at the repository's root (without rg, use grep -rF '...' . instead)
rg -F '"Old heading"'      # notes in English
rg -F '「旧見出し」'         # notes in Japanese
```

The machine checks look only inside the directory and at the guardrail file, so for references from anywhere else
(CLAUDE.md in other directories, etc.) this search is the only net.

## After moving text from an existing document

After moving paragraphs from README or CLAUDE.md, check that nothing was dropped.
There is a lot to move, and rereading alone does not catch a single missing line.
Check that every identifier in the removed lines (words in backquotes) still appears somewhere in the documents.
It is taken from the diff against HEAD, so no copy from before the move is needed.

```bash
# Run at the repository's root. <source> is README.md, CLAUDE.md, etc. (more than one is fine)
S=$(mktemp -d)
git diff -U0 HEAD -- <source> | grep '^-' | grep -v '^---' | grep -oE '`[^`]+`' | sort -u > "$S/before"
cat <source> <path to MAINTAININGS>/*.md > "$S/after"
while IFS= read -r t; do grep -qF -- "$t" "$S/after" || printf 'missing: %s\n' "$t"; done < "$S/before"
```

- For each one printed, tell whether it was forgotten or removed on purpose because it was out of date.
  Write the ones removed on purpose in the report
- This looks only at identifiers. It does not catch dropped prose, so reread the sections you moved
- Pointers placed in the guardrail file are matched by check 8

## Reference discipline and committing notes

Where the notes may be referred to, what enforces it, and how to commit the notes depend on the layout.
Follow "Reference discipline" and "Committing notes" in `references/layout.md`.
If nothing enforces it yet, set it up with "Setting up enforcement" in the same file.
This skill's checks do not look at it (so as not to duplicate the test or the hook).

## Report

Report where you wrote (file and section), a summary, and the result of the checks.
Reread to confirm the rules the checks cannot see (self-contained sections, search keys, symptoms).
