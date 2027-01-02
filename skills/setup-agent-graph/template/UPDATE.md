# How to take in a new version

Read this when `/setup-agent-graph` has placed a new version of the template in this directory
(`.claude/skills/run-agent-graph/_version-<version>/`). The reader is Claude Code working in this repository.

## What not to do

**Do not overwrite everything.** The deployed definitions may have been changed to fit this repository, and overwriting loses those
changes. The only grounds for taking something in is what [`CHANGELOG.md`](CHANGELOG.md) says.

**Do not take in a translation.** The template has been in English since 1.2.0. If the deployed files are in another language, keep them
in it, and write what you take in in that language. Switch the language only if the user asks.

## Steps

1. Compare `.claude/skills/run-agent-graph/VERSION` with `run-agent-graph/VERSION` in this directory.
2. If MAJOR (the first number) changed, stop here and ask the user what to do.
3. Apply only the sections of `CHANGELOG.md` after the current version, oldest first. Use the files in this directory as a source to copy
   from. Where a change meets something changed here, check the reason in the deployed `run-agent-graph/ADAPTATIONS.md` and make both hold.
   If unsure how, ask the user.

   | In this directory | Deployed as |
   |---|---|
   | `agents/` | `.claude/agents/` |
   | `workflow-map/SKILL.md.template` | `.claude/skills/workflow-map/SKILL.md` |
   | `run-agent-graph/SKILL.md.template` | `.claude/skills/run-agent-graph/SKILL.md` |
   | `run-agent-graph/references/` | `.claude/skills/run-agent-graph/references/` |

   `run-agent-graph/ADAPTATIONS.md` in this directory is not filled in. Do not replace the deployed one with it.
4. Change the deployed `VERSION` to the new version, and add the date and "took in the template <old version> → <new version>" to
   `ADAPTATIONS.md`. If you decided anything in the process, write it with the reason.
5. Delete this `_version-<version>/` directory. Commit only after the user confirms.
