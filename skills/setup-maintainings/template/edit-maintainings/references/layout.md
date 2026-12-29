# Layout: standard (notes kept in the same repository as the code)

This file collects only the rules that change with how the notes are kept (the layout).
The version for the chosen layout is placed here at deployment, so the other `references/` point to this file whatever
the layout is.

## Guardrail file

**`CLAUDE.md` in the parent directory of `MAINTAININGS/`.**
It is loaded every session, so it works even while the skill is not called.
Put these two in it.

- The guardrail (its text is in "Guardrail text" below)
- Pointers from a rule to the section with its grounds. Keep the rule in CLAUDE.md and the grounds in MAINTAININGS, and
  point to the grounds from next to the rule

**Write pointers starting from `MAINTAININGS/`:** `` `MAINTAININGS/common.md`, "Test DB" `` in English,
`` `MAINTAININGS/common.md` の「テストの DB」 `` in Japanese
(the link form, `[...](MAINTAININGS/common.md)` followed by the same quotation, is also fine).
Check 8 in Step 3 matches this form.
Writing just `common.md` without `MAINTAININGS/` falls outside the net and breaks silently on a rename.

## Guardrail text

@GUARDRAIL@

## Reference discipline

**Only the guardrail file (CLAUDE.md) may refer to MAINTAININGS/.**
Do not point to it from README, DESIGN.md, other documents, or code comments.
Enforce it with a test that walks the source tree (or a hook in its place).
This skill's checks do not look at it (so as not to duplicate the test).
If nothing enforces it yet, build it with "Setting up enforcement" below.

## Setting up enforcement

Write a test, in the way this repository writes tests, that walks the source tree and fails when the string
`MAINTAININGS` appears outside CLAUDE.md. Without it, the reference discipline is a promise on paper and gets broken
silently. The main points:

- Do not distinguish comments, strings, and code. Lean to "if it appears, it is a violation"
- The allowlist is CLAUDE.md, the test itself (it holds the string it looks for), and this skill's own files:
  `.claude/skills/edit-maintainings/` and `.claude/skills/MAINTAINING/` (they say where the notes go, so they contain it from the
  day they are deployed). Write the reason when adding to it
- Exclude third-party code (vendor, etc.), generated files, and `MAINTAININGS/` itself
- Put a lower bound on the number of files walked (so that a mistake in the exclusions does not pass by reading nothing)

In PHP, a plain PHPUnit `TestCase` is enough (it only reads files, so it needs neither the framework's TestCase, nor the
application, nor a DB). Walking with `RecursiveDirectoryIterator` and excluding with
`RecursiveCallbackFilterIterator` has worked in practice.
This paragraph is an example for PHP; in a repository that is not PHP, delete it when adapting for the first time.

**Where there is no way to run tests, a pre-commit hook can stand in.**
It stops the commit when `MAINTAININGS` appears in the staged files, with the same idea of allowlist and exclusions.
It is a weaker net than a test: it works only where it is enabled in each clone
(`git config core.hooksPath <hook directory>`), and it sees only staged files, so it does not find existing violations.
When introducing it, scan everything once and confirm there are none.
Do not watch the same place with both a test and a hook (put what the test watches in the hook's allowlist).
Also give it a mode that looks at the working tree, to run before committing. Without it, checking means repeating
`git add` and undoing it, which breaks the state when the user had staged only part of the changes.

## Committing notes

Commit them to the same repository as the code.
Changes to the notes may go into the same commit and PR as the code they belong to.
