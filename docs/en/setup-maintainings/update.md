# Taking in updates

The deployed skill has been modified to fit its repository (adapt).
So a new version of the template (the set of files this skill carries and deploys from) is **not written over it**; it is taken in following the change log.
The steps for changing the disclosure are in "Changing disclosure" in [Disclosure](./disclosure).

## Flow

1. Update this skill with `npx skills update setup-maintainings -g`
2. Call `/setup-maintainings` in the deployed repository
3. If the template is newer, the full new version is placed in the inbox `.claude/skills/edit-maintainings/_version-<version>/`
4. Claude takes it in following the steps in the inbox's `UPDATE.md`

| State when called | What it does |
|---|---|
| Placed a new version in the inbox | Takes it in following `UPDATE.md` |
| Same version | Nothing. If an inbox has been left without being taken in, asks whether to take it in or delete it |
| The deployed side is newer | This skill is out of date. Run `npx skills update setup-maintainings -g`, then call it again |

## The steps in UPDATE.md

- **It stops if MAJOR (the first number of the version) has changed.** A change that size can't be taken in by applying the change log, so you decide whether to redeploy and redo the adaptation
- Only the sections of the change log (`CHANGELOG.md`) "after the current version" are applied, oldest first.
  A diff of the old and new files mixes "upstream changes" with "that repository's own modifications," so the change log is the only basis for taking changes in
- When a change conflicts with a local modification, it doesn't flatten it mechanically; it checks the intent of the modification in the design record (`.claude/skills/MAINTAINING/edit-maintainings.md`) and makes the two work together. If it is unsure how to make them work together, it asks you
- **It does not take in the translation.** The template has been in English since 1.11.0, but a skill deployed in Japanese keeps working in Japanese. Replacing the wording would lose the local modifications, so changes are added in Japanese too. If you want it in English, ask for it
- It sets `VERSION` to the new version and records in the origin section of the design record which version of the template was taken in, and from which
- It runs the checks and deletes the inbox. If the inbox were left, the next time the skill is used, the agent would see two `SKILL.md` files, old and new, and get confused

## Taking in updates in the layered layout

- After taking in the scripts in `layer/`, reinstall the hooks with `.claude/skills/edit-maintainings/layer/attach.sh --init .`
- Commit the changes you took in with `git mt`
- If the update changed `layer/`, after pushing, have team members run `attach.sh --init .` too.
  The hooks are copies, so `git mt pull` doesn't replace them (an outdated copy prints a warning on every commit)
