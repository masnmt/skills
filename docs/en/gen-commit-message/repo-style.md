# Matching the repository

The commit message's format, language, and wording, and the line count for prompting `/simplify`, can be changed by writing them in the repository's CLAUDE.md.
Write them in the CLAUDE.md committed to the repository, so that everyone on the team writes by the same rules.

## How to write it

In the repository's CLAUDE.md, write a section like the following.

```markdown
## Commit messages

- Use Conventional Commits for the title (`feat:` `fix:` etc.). No scope
- Write the body in English
- End the body with `Refs: #<issue number>`
- Prompt /simplify only after code additions exceed 500 lines
```

The heading name is not fixed.
Writing it in a file under `.claude/rules/` committed to the repository works the same way.
Claude Code loads it on every start, so nothing needs to be set up on the skill's side.

## What can be changed

- The title's form (Conventional Commits types and scopes, etc.)
- Language
- The body's form (bullets or prose, whether to have a body, trailers such as `Refs:` `Signed-off-by:`)
- Wording (how change details end, etc.)
- The line count for prompting `/simplify`. 0 means never prompt ([Prompting /simplify and /code-review](./simplify))

## What cannot be changed

The following do not change, whatever CLAUDE.md says. They are the core of this skill.

- **What changed comes from the diff; why it changed comes from the conversation.** It does not fill in reasons by guessing, and does not write changes that are not in the diff
- **It checks whether to split into bundles or amend, and proposes it.** Even if CLAUDE.md says "do not split", it still proposes. Whether to take the proposal is up to the user on the spot
- **It confirms once before committing**
- **How it commits does not change.** It never skips hooks on its own (`--no-verify`)

## Which takes precedence

Higher ranks win; what is decided higher up is not looked at further down.

| Rank | Where it is decided | Example |
|---|---|---|
| 1 | Arguments when invoking | `/gen-commit-message in English` |
| 2 | Instructions within the session | "Follow Conventional Commits" |
| 3 | The repository's CLAUDE.md and `.claude/rules/` | The "Commit messages" section above |
| 4 | Matching against recent commits | If the style differs, it asks which to use |
| 5 | Personal `~/.claude/CLAUDE.md`, etc. | "Write commits in English" |
| 6 | This skill's defaults | Bullets, uniform item endings, 300 lines. The language is that of the recent commits, or the conversation language |

- **What the repository's CLAUDE.md says is followed without asking, even if recent commits differ.** It is the style the team decided on
- **Personal CLAUDE.md ranks below matching against recent commits.** So that personal taste does not silently break a style the team keeps consistent. If recent commits differ, it asks which to use
- Matching against recent commits is described in "Matching against the existing style" in [Message format](./message)
