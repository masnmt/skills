# --build and check

## --build

`run --build` tests the app served from its production bundle.
Three services in the assets' `compose.yml` take this on in turn.

1. `app-build` builds the dist
2. `preview` serves it from a single container
3. `caddy-preview` terminates HTTPS (`tls internal`)

This mode is for catching bugs that appear only in the production bundle and not on the dev server.
It applies only to apps that "build a dist and serve it from a single container", such as Vite SPAs.

## check

`check <commit>` tests a **snapshot** of a commit, running everything in build mode (HEAD by default).
It is meant to be run in the background after committing, with the result checked with `result` before pushing ([Running E2E with Claude Code](./with-claude)).

- The snapshot is created under `.worktrees/` with `git worktree`. Because it does not use the working tree, edits made during the run don't get mixed in
- When `run` / `ui` starts, it is interrupted and the result becomes cancelled. When a `check` for a newer commit starts, the older one becomes skipped
- View the result with `result <commit>`. The exit code is 0 only on pass

What `check` needs:

- `.worktrees/.gitignore` (containing `*` and `!.gitignore`). It stops if the snapshots are not ignored
- `E2E_SRC` and `E2E_DEPS_DIR` must be inside the repository, so that they can be redirected to the snapshot
- flock (util-linux)

### Files ignored by .gitignore

Since the snapshot is a `git worktree`, `.gitignore`d files are not in it.
For files the build needs (such as `.env.e2e`), list their paths relative to the repository root in `E2E_CHECK_COPY`, separated by spaces.
Paths containing `..` and absolute paths are not accepted.

## `E2E_BUILD_MODE=0` setups

For apps that need an app server or a database, set `E2E_BUILD_MODE=0`.

- `--build` / `check` / `result` stop right at the entry point with a reason and exit code 2
- `status` no longer shows the `node_modules` volume line. This keeps an unused volume from being reported as "missing" and looking like something to fix
- The `check` and `result` parts disappear from the CLAUDE.md section
