# Updating the assets

When you call `/setup-e2e-cli` in a repository that already has the assets (where `e2e/lib/VERSION` exists), it updates the assets.
**It does not redo the generation.** `e2e-cli.sh` is a collection of measurements such as network and volume names, and regenerating it would mean measuring everything again.
The assets are the same in every repository, so replacing them wholesale is enough.

## Flow

1. Update the skill with `npx skills update setup-e2e-cli -g`
2. **Run `./e2e/e2e-cli.sh clean --all` while the old assets are still in place** (reason below)
3. Call `/setup-e2e-cli`. The update script runs
4. Check with `status` that no warning about the contract version (the assets version, `e2e/lib/VERSION`) appears, and that `run` passes

Step 2 runs with the old assets because, after switching to a version that changed how containers are labeled (such as 1.5.2), the new `clean` does not pick up containers started by the old assets.

## What the update script does

- Compares the versions
- Checks for a run in progress (the lock) and for uncommitted changes in `lib/`
- **Detects local edits.** It compares the target repository's `lib/` against the row for the same version in the skill's "table of asset sha256 hashes for each released version"
- Writes every file except `*.template` to `.new` first, then replaces it with `mv`
- Reports files left over after the replacement that do not exist upstream
- Checks the MAJOR version and the required variables

| Exit code | Meaning | What to do next |
|---|---|---|
| 0 | Updated / same version, nothing needed | Check with `status` and `run` |
| 1 | Stopped (local edits, uncommitted changes, a run in progress, the skill's assets are older) | The table below |
| 2 | Replacement alone is not enough | Follow the instructions in the output (MAJOR changed, or required variables are missing) |

| Reason for stopping with 1 | What to do |
|---|---|
| Local edits | These changes would be lost in the update. Only you can decide whether they can be discarded, so it asks you, naming the files. If they can be discarded, rerun with `--force` |
| Uncommitted changes | Decide whether to commit them or discard them |
| A run in progress | Rerun after `run` / `ui` / `check` finishes |
| The skill's assets are older | Update the skill, then rerun |

If you want to keep local edits, the proper place for those changes is the skill's assets. Fixes made in the target repository are lost in the next update.

## After the update

- **If you upgraded from 1.5.2 or earlier, take the viewer down.** From 1.5.3 the viewer is published only on loopback, but a running viewer stays published the old way and is not taken down even by `clean --all`. If nobody is using it, run `clean --viewer`
- **The update script does not touch the E2E section in CLAUDE.md.** If the template has gained subsections (such as "E2E の仕組みで詰まったら" (when stuck on the E2E setup), a subsection of the generated section added in 1.5.3), it asks whether to add them. It shows you the diff and gets your approval
- If the test directory has no `.gitignore`, it asks whether to place one (generations from 1.5.4 or earlier did not have it; it hides the npm and Chromium caches and the test outputs from git)
- For features that were added, check only those

## MAJOR updates

When MAJOR (the first digit of the assets version) goes up, an old `e2e-cli.sh` stops at startup. This keeps it from silently breaking once the meaning of a variable has changed.
`e2e-cli.sh` is regenerated, but **by carrying over the values from the old file, not by measuring again**. It shows you the diff against the old file and gets your approval.

## Playwright updates

The assets are not touched. Raise the version in the target repository's lock, and the next run builds an image with the new version.

```sh
cd <deps-dir> && npm install -D @playwright/test@<version> --save-exact
./e2e/e2e-cli.sh run
```

After upgrading, also check `ui --vnc`. The assets rely in places on Playwright's internal behavior, and if that changes, it does not show up as an error.
