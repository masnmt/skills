# How to update the edit-maintainings skill

Read this when the setup-maintainings skill (`/setup-maintainings`) has placed a new version of the template in this
directory (`.claude/skills/edit-maintainings/_version-<version>/`). The reader is Claude Code working in this repository.

## What not to do

**Do not overwrite everything.** The deployed `edit-maintainings/` and `MAINTAINING/` have been adjusted to this
repository (rewritten rules, tuned checks). A diff between old and new mixes "changes upstream" with "those adjustments",
so overwriting based on the diff silently loses the adjustments. The only grounds for taking something in is what
[`CHANGELOG.md`](CHANGELOG.md) says.

**Do not take in a translation.** The template has been in English since 1.11.0. If the deployed files are in another
language, keep them in it, and write what you take in in that language. Switch the language only if the user asks.
The exception is a script the changelog says to replace as a whole: replace it even though its comments and messages are in English.

## Steps

1. **Compare the versions.**

   ```bash
   cat .claude/skills/edit-maintainings/VERSION                              # current version
   cat .claude/skills/edit-maintainings/_version-*/edit-maintainings/VERSION # new version
   ```

2. **If MAJOR (the first number) changed, stop here.** Applying the changelog is not enough to take it in. Whether to
   deploy again and redo the adaptations is the user's decision, so report it and wait for instructions.

3. **Apply only the sections of CHANGELOG.md after the current version, oldest first.**
   Use the new version's files in this directory as a source to copy from and as a reference. Where a change meets
   something adapted here, do not flatten it mechanically; check the intent of the adaptation in the deployed
   `MAINTAINING/edit-maintainings.md`, then make both hold. If unsure how, ask the user.

4. Change `.claude/skills/edit-maintainings/VERSION` to the new version.

5. In the record of origin in the deployed `MAINTAINING/edit-maintainings.md`, add
   "Took in the template <old version> → <new version> on YYYY-MM-DD". If you decided anything in the process
   (where you made a change and an adaptation both hold, etc.), write it with the reason.

6. If there is a test for the reference discipline or `references/maintainings-checks.sh`, run them and confirm they pass.
   If the deployed `references/layout.md` has an "After taking in an update" section
   (「更新を取り込んだ後にやること」 in a Japanese copy), do that too (it depends on the layout).

7. **Delete this `_version-<version>/` directory.** If it stays, the next time the skill is used the agent sees two
   SKILL.md files, old and new, and gets confused.

## What is in this directory

- `edit-maintainings/` ... the new version of the skill (including `VERSION`), in the same layout as the deployed one
  (`references/layout.md` is the version for that layout)
- `MAINTAINING/` ... the new version's template for the record of origin. Placeholders such as `@GENERATED_DATE@` are not
  filled in. For reference only; it does not replace the deployed file of the same name
- `disclosure/` ... the paragraph for "What not to write" in `edit-maintainings/references/step2-write.md`, one version per
  disclosure (`public.md`, `private.md`). The `@DISCLOSURE@` line in this directory is not filled in. The deployed paragraph
  already fits this repository's disclosure, so do not replace it
- `notes-lang/` ... the parts that depend on the language of the notes, one set per language (`ja/`, `en/`): `rules.md` for
  `@NOTES_LANG@` in step2-write.md, `readme.md` for `@NOTES_README@` in new-app-template.md, and `guardrail.md`
  (`guardrail-layer.md` in the layered layout) for `@GUARDRAIL@` in layout.md. Those lines are not filled in here either
- `CHANGELOG.md` / `UPDATE.md` ... this record and this procedure
