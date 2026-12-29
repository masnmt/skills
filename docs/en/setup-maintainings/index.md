<script setup>
import LayoutDiagram from '../../setup-maintainings/LayoutDiagram.vue'
</script>

# Notes skill

**This skill is for people who leave long-term maintenance to an agent and have been hurt when the "why it is this way" got lost.**

It sets up your repository so that the "why" behind the code is written down and read before anything is removed.

The names are hard to say, so this documentation calls it, together with the skill it deploys to write the notes (edit-maintainings), the "**notes skill**."

You choose at deployment whether the notes are written in English or Japanese. Questions and reports come in the language of the conversation.

## Common problems

- **The agent removed a setting that "looked unused," and a bug you thought you had fixed came back.**
  Why that setting was needed survived only in the conversation where you fixed it
- **You keep redoing the same investigation.** An agent in another session tries again an idea that already failed.
  "Why it failed" is written down nowhere
- **There is no place for the "why."** It is too long for a code comment, and in the README it gets mixed up with the description of the spec.
  A commit message can only be traced from the commit that last touched the line
- **In a public repository, you want to share the history and internal circumstances only within the team.**
- **You don't want to clutter an existing repository.** You can't get agreement to add notes files to the team's repository, you don't have permission to add them, or you don't want notes in its history

## What it does for you

**The agent reads the notes before it removes a setting or code, or resets it to the default.**
A short rule telling it so (a guardrail) goes into a file that is read every session (such as CLAUDE.md), so it works even in the middle of work where the skill was not called.

A note looks like this, for example.

```markdown
### Do not share the test DB (2026-10-03)

**Recreate the DB for each test. Do not go back to a shared DB.**
When tests run in parallel, count assertions fail on rows another test inserted (`expected 3, got 4`).
It fails only in CI, where tests run in parallel; run one at a time locally, they pass (measured).
Rejected idea: emptying the tables after each test. A test that failed midway skipped its cleanup and polluted the next run.
```

- **The reason not to remove it, and the symptom when that is ignored, are kept.** The symptom (`expected 3, got 4`) is written verbatim, so an agent that runs into the same symptom can find the note by searching
- **Rejected ideas are kept.** Git history can't be searched for "what we didn't do," so only the notes can stop the same idea from being tried again
- **The spec is not copied into the notes.** The spec stays readable from the README, settings, and code, and the notes hold only the "why"
- **There are rules for how to write notes, and machine checks.** The checks find broken references to sections and mismatches in the file list ([Writing notes](./writing))


## Layouts

There are two ways to keep the notes (layouts): the **standard layout** and the **layered layout**. Details are in [Layouts](./layouts).

### Standard layout

The notes are committed to the same repository as the code.
`MAINTAININGS/`, `.claude/skills/edit-maintainings/`, and `.claude/skills/MAINTAINING/edit-maintainings.md` (the origin and design record) are added at the project root, and a guardrail is added to `CLAUDE.md`.
`MAINTAININGS/` is also added to other directories as needed.

<LayoutDiagram kind="normal" />

### Layered layout

**A separate git repository that holds only the notes (the notes layer) is overlaid on the same directory.**  
It works with git alone, so no extra tools are needed.

You operate on the notes layer with `git mt`.  
Deployment adds a git alias, so `git mt status` is `git status` aimed at the notes layer, and `git mt commit` is `git commit` aimed at the notes layer.  
Neither notes files nor notes commits go into the original repository, and it can't even see that they exist.

This layout fits when you want to keep the notes only within the team for a public repository, or when the repository isn't public but you don't want to clutter an existing repository.

<LayoutDiagram kind="layer" />

The mechanism is just this: create another git dir (where git keeps history, usually `.git/`) and point it at the same directory with `core.worktree`.
That is combined with `.git/info/exclude`, an alias (`git mt`), and pre-commit hooks.
Team members need nothing besides git and bash.

## Combining with the E2E skill

Install it together with the [E2E skill (setup-e2e-cli)](/en/setup-e2e-cli/), and the benefits multiply as time goes on.
Traps found when the E2E tests fail are kept in the notes, and the notes make the next fix faster ([Using them together](/en/guide/combine)).

## What to read next

- [Usage](./usage) — installation, how to call it, what gets deployed
- [Installation](/en/guide/install)
