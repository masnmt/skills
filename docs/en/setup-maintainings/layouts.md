<script setup>
import LayoutDiagram from '../../setup-maintainings/LayoutDiagram.vue'
</script>

# Layouts

There are two ways to keep the notes (layouts). You choose one at the first deployment, and **you can't change it later**.

- **Standard layout** — commit the notes to the same repository as the code
- **Layered layout** — keep only the notes in a separate private repo and overlay it on the same directory

You can't move from the standard layout to the layered layout. The notes would stay in the public history and couldn't be hidden.

## Terms on this page

- **Working tree** — the directory where you edit files. It is where you cloned the repository
- **git dir** — the directory where git keeps the history, the index, and settings. Usually `.git/` directly under the working tree.
  Git treats a pair of a git dir and a working tree as one repository, so if you create another git dir and point it at the same working tree, one directory can be handled as two repositories
- **Public side** — in the layered layout, the original repository the notes are overlaid on. It is called this even if it isn't public
- **Notes layer** — in the layered layout, the separate repository that holds only the notes. Its git dir is placed inside `.git/` (`.git/layers/maintainings.git`)
- **`git mt`** — a git alias for operating on the notes layer. Deployment adds it to the public side's `.git/config`.
  `git mt status` is `git status` aimed at the notes layer, and `git mt commit` commits to the notes layer
- **Guardrail** — a short rule written in a file the agent reads every session. For example, "read the notes before removing a setting or code" or "the notes may be referred to only from here"

## Comparison

| | Standard layout | Layered layout |
|---|---|---|
| <span class="nowrap">Where the notes live</span> | The same repository as the code | A separate private repo, overlaid on the same working tree |
| <span class="nowrap">Suited to</span> | Repositories where the notes may go into the same history as the code | Public repositories whose notes should be shared only within the team. Also repositories that aren't public but that you don't want to clutter |
| <span class="nowrap">git dir</span> | One: `.git/` | Two: `.git/` (public side) and `.git/layers/maintainings.git` (notes layer) |
| <span class="nowrap">Guardrail</span> | `CLAUDE.md` in the parent directory of `MAINTAININGS/` | `.claude/rules/maintainings.md` at the repository root |
| <span class="nowrap">Committing the notes</span> | Can go into the same commit and PR as the code | Committed separately with `git mt` |
| <span class="nowrap">Where the notes may be referred to</span> | Only `CLAUDE.md` | The existence of the notes appears nowhere in the public side's tracked files |

## Standard layout

The notes are committed to the same repository as the code.

<LayoutDiagram kind="normal" />

- The guardrail goes in `CLAUDE.md` in the parent directory of `MAINTAININGS/`. It is read every session, so it works even during work where the skill wasn't called
- Only `CLAUDE.md` may refer to `MAINTAININGS/`. The README, other documents, and code comments don't refer to it
- To enforce this, a test is written, in that repository's own testing style, that scans the source tree and fails if `MAINTAININGS` appears outside `CLAUDE.md`

## Layered layout

A separate git repository that holds only the notes (the notes layer) is overlaid on the working tree of an existing repository (the public side).
Neither notes files nor notes commits go into the public side.

- When, for a **public repository**, you want to share the notes only within the team
- When you **don't want to clutter an existing repository**. For example, you can't get agreement to add notes files or commits, you don't have permission to add them, or you don't want notes in the history

<LayoutDiagram kind="layer" />

::: tip It works with git alone
No extra tools or servers are needed. It uses only standard git features.

| git feature used | Role |
|---|---|
| A second git dir and `core.worktree` (a setting in the git dir that records where the working tree is) | Keeps the notes' history separate from the public side while pointing at the same working tree |
| `.git/info/exclude` (a file that lists paths not to track, without putting them in the repository) | Hides the notes from the public side, and the public side's files from the notes layer |
| alias (`git mt`) | Calls git pointed at the notes layer's git dir |
| pre-commit hooks | Stop leaks into the public side and stray files getting into the notes layer |

Team members need nothing besides git and bash. The script that does the overlaying is inside the notes repo.
:::

### What the notes layer owns

The files the notes layer holds (its owned files) are these.

- `MAINTAININGS/` in each place
- `.claude/rules/maintainings.md` (the guardrail)
- `.rgignore` (exclusion settings read by `rg` (ripgrep); it undoes the exclusion so that the notes are included in searches)
- The deployed skill (`.claude/skills/edit-maintainings/`) and its design record

`.git/info/exclude` hides the owned files from the public side, so they are not published.
Conversely, the notes layer sees nothing but its owned files.

### git mt

Commit the notes with `git mt`.

```sh
git mt status
git mt add MAINTAININGS/common.md
git mt commit
git mt push
```

- Changes to the notes don't show in the public side's `git status`
- **Before writing notes, bring the notes layer up to date with its remote** (`git mt fetch`, then `git mt pull --rebase --autostash` if it is behind). The notes are a separate repo, so pulling on the public side doesn't update them
- **Don't add files in bulk with `git mt add .` or `-A`.** Negation patterns in the public side's `.gitignore` (such as `!.env.example`) take precedence over the notes layer's exclude, and public-side files can show up as untracked.
  If a negation pattern exists only to bring back a file the public side already tracks, deleting that line on the public side makes it disappear (git doesn't ignore tracked files, so it stays tracked)
- Notes and code can't go into the same commit or PR. Share the notes with the team by pushing to the notes repo
- If you ask the [commit skill (gen-commit-message)](/en/gen-commit-message/) to commit, it finds the notes layer on its own, splits the public-side changes and the notes changes topic by topic, and commits the notes side with `git mt`

### The two hooks

| Hook | What it stops |
|---|---|
| Public side's pre-commit | Commits where the word `maintainings` (in any case) appears in a tracked file's path or content, because that would reveal that the notes exist |
| Notes layer's pre-commit | Commits of paths that aren't among its owned files |

The hooks print their messages in both English and Japanese.
You can also run the public side's hook without committing: `.claude/skills/edit-maintainings/layer/pre-commit.sh --worktree`.
If `core.hooksPath` is set or another hook already exists, it leaves that hook alone and places the copy next to it as `hooks/pre-commit-layer`.
It takes effect once you add this line as the second line of the existing hook (right after `#!/bin/sh` or the like). **Until then, leaks to the public side aren't stopped.**

```sh
h=$(git rev-parse --git-common-dir)/hooks/pre-commit-layer; [ ! -x "$h" ] || "$h" || exit 1
```

You are asked whether to add it. It does nothing where there is no copy, so it can also go into a hook the repository shares.

### Cautions to avoid breaking things

- **Running `git clean -fdx` on the public side also deletes the notes files.** The public side sees them as ignored files.
  If they are committed, `git mt checkout -- .` brings them back, but uncommitted drafts are lost
- Don't `git add -f` the notes on the public side. The hook stops it, but `--no-verify` gets past it
- A working tree created with `git worktree` has no notes. How to overlay them, and the cautions, are in [Team members and worktrees](./team)

### How it differs from similar tools

There are other tools that overlay a second git dir on the same working tree.

| Tool | Difference |
|---|---|
| <span class="nowrap">[git-dupe](https://github.com/BrianWeiHaoMa/git-dupe)</span> | Almost the same mechanism (a second git dir inside `.git` and `.git/info/exclude`). Aimed at personal files, with no hook to keep the existence of the notes out of the public side's tracked files. A worktree's git dir is deleted along with the worktree by `git worktree remove`. Every user installs a binary |
| <span class="nowrap">[git-side](https://github.com/Solexma/git-side)</span> | Puts a bare repository outside the project and doesn't touch the public side. Push and pull are forced (either the local side or the remote wins), so it doesn't suit a team writing together |
| <span class="nowrap">[GitOne](https://github.com/devidevio/gitone)</span> | Removes the root `.git` and operates every repository through `gitone`. Its ownership check on push is strong, but tools that assume `.git` can no longer use it as plain git. Writing a private repository into the public side's settings reveals that it exists |

The notes skill's layered layout focuses on keeping the public side an ordinary git repository, never revealing the existence of the notes on the public side, and letting a team write notes together.
