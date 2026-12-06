# e2e-cli.sh commands

Call the generated `e2e-cli.sh` in the form `<command> [options] [-- playwright args...]`.
`./e2e-cli.sh help` shows the list at any time.

## Commands

| Command | What it does |
|---|---|
| `init` | Builds the E2E image. Idempotent; does nothing if the contents have not changed |
| `run` | Runs the tests headless (dev mode by default; for the modes, see "Two modes" in [Usage](./usage)) |
| `ui` | Starts Playwright UI mode. With `--vnc`, you can watch the running headed browser through noVNC |
| `report` | Shows the latest HTML report and traces |
| `check` | Tests a snapshot of a commit, running everything in build mode (HEAD by default). Interrupted when `run` / `ui` starts |
| `result` | Shows the result of `check` for a commit (HEAD by default). Exit code 0 only on pass |
| `clean` | Removes disposable containers (by default only this CLI's; the shared viewer stays) |
| `status` | Shows the state of the prerequisites (for the agent's self-diagnosis) |
| `help` | Help |

`check` / `result` / `--build` are not available in `E2E_BUILD_MODE=0` setups ([--build and check](./build-mode)).

## Options

| Option | Meaning |
|---|---|
| `--build` | Runs against the build-and-preview version (HTTPS) |
| `--dev` | Runs against the dev version (default) |
| `--no-deps` | With the build version, skips rebuilding and starting the dependencies |
| `--port <n>` | The starting port that the shared viewer ([Shared viewer and ui --vnc](./viewer)) publishes on the host (default 9323; if it is taken, moves up to the next number) |
| `--all` | `clean`: also removes E2E containers other than this CLI's |
| `--viewer` | `clean`: also removes the shared viewer (affects the whole repository) |
| `--images` | `clean`: also removes old images |
| `--vnc` | `ui`: runs the tests headed and shows that screen through noVNC (view-only). Whether it is headed is decided at startup |

## Examples

```sh
./e2e/e2e-cli.sh run member-payment --reporter=list
./e2e/e2e-cli.sh run --build -- -g '決済開始APIの入力に'
./e2e/e2e-cli.sh run -- --grep @smoke
./e2e/e2e-cli.sh ui --vnc
./e2e/e2e-cli.sh check HEAD
```

## Exit codes

- `run` returns Playwright's exit code as is. If any spec fails, it is not 0
- Usage errors (`--vnc` given to something other than `ui`, `--port` given without a number, `check` called with `E2E_BUILD_MODE=0`, etc.) stop with 2, because 1 could not be told apart from "a test failed"
- `result` is 0 only when that commit's `check` passed

## Concurrency limits

`run` / `ui` / `check` never run at the same time within the same CLI (they take a lock with flock).
If you start `run` or `ui` while `check` is running, `check` is interrupted and its result becomes cancelled.
