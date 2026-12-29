# Starting MAINTAININGS/

The procedure for creating `MAINTAININGS/` in a place that has none (the repository's root, or an application's root).
Prepare the following three. Replace what is in `<>` to fit the target.

## 1. README.md

Create it from the skeleton below. Its paragraphs of rules are the canon for how the notes are written, so copy them
without cutting any. It is in the language chosen for the notes.

````markdown
@NOTES_README@
````

## 2. Add the guardrail to the guardrail file

A skill has no effect unless it is called, so guardrails that should always apply go in a file read every session.
Which file is in `references/layout.md`, "Guardrail file", and the text is in "Guardrail text" of the same document.

## 3. Set up enforcement

Prepare something that stops the notes from being referred to outside the places where that is allowed.
Without it, the reference discipline is a promise on paper and gets broken silently.
What enforces it depends on the layout, so follow "Setting up enforcement" in `references/layout.md`.
