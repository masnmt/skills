# Disclosure

At the first deployment, it asks whether the repository is public (or will be).
The answer changes what may be written in the notes.
It doesn't detect this automatically from settings such as GitHub's, because that can't pick up circumstances not yet reflected in the settings, such as "we plan to make it public."

| Answer | Identifying terms in the notes? |
|---|---|
| **Public** (or will be) | Not written. Replace them with general terms. The same applies in the layered layout, where the notes are kept in a separate private repo |
| **Not public** | May be written. If it is going to be made public, decide how to handle the notes before that |

Identifying terms are words that can identify circumstances outside the repository.
They include names of customers, business partners, and internal organizations or projects, personal names, and internal host names, URLs, and account IDs.
Rephrase them by role (another internal project → "another repository"; a partner's service name → "the integrated API").

**Why they aren't written even in the notes of a public repository:** The notes are read while fixing code.
Words seen there easily get copied into code comments, commit messages, and PRs, and once copied, they stay in the public history even if you notice later.

With either answer, secrets such as passwords, tokens, and private keys are not written.
The notes stay in the git history and can be recovered even after they are deleted.

## Where the answer goes

A paragraph matching the answer goes into the "What not to write" section of the deployed skill's `.claude/skills/edit-maintainings/references/step2-write.md`
(「書かないもの」 in skills deployed with template 1.10.0 or earlier).
The agent reads this paragraph every time it writes notes.

## Changing disclosure

If the disclosure changes, call `/setup-maintainings` in the deployed repository and tell it so.

- It replaces the "What not to write" paragraph with the matching version from the template (`public.md` or `private.md` in `template/disclosure/`)
- If the repository goes from not public to public, it searches the existing notes for identifying terms, shows them to you, and lets you decide whether to replace them.
  In the standard layout, the notes are in the same history as the code, so you also decide what to do about the history
