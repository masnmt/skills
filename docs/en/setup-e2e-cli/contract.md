# Environment variable contract

The environment variables that `e2e-cli.sh` exports and the assets read, and what the asset version means.
The Japanese page includes the assets' `lib/CONTRACT.md` as is; this page is a translation of it.
The file placed in your repository stays in Japanese.

<!-- source: skills/setup-e2e-cli/assets/CONTRACT.md 90ede18e64f71a46a625ce41fa15444681328577 -->
<!-- When the source changes, update this translation and the hash above (tests/docs/ checks it). -->

## Asset contract (environment variables `e2e-cli.sh` must export)

`VERSION` is raised when this list changes. `e2e-cli.sh` reads it at startup and checks it.

### What the version means (what to look at when replacing the assets)

| Digit raised | What changed | What to do in the target repository |
|---|---|---|
| **MAJOR** | A variable changes meaning or disappears, or how `common.sh` is loaded changes | **Rebuild `e2e-cli.sh`** (below). Copying the assets is not enough |
| MINOR | Variables were added | Copy the assets. If **required** ones were added, add the exports to `e2e-cli.sh` |
| PATCH | Implementation only | Copy the assets |

**MAJOR stops, not warns.** An old `e2e-cli.sh` silently breaks once a variable's meaning changes,
so it must not run. `e2e-cli.sh` exports `E2E_CLI_CONTRACT` (MAJOR), and `common.sh` checks it
against the assets' MAJOR. **Unset counts as 1** (so that an `e2e-cli.sh` generated before this
mechanism is not rejected).

#### When a rebuild is needed

**Do not measure again.** The old `e2e-cli.sh` is itself the result of the previous measurement, so carry its values over and rewrite it.

1. Read the old `e2e-cli.sh` and **write out every export that has a value**, such as `E2E_ID` / `E2E_NETWORK` /
   `E2E_NODE_MODULES_VOLUME` / `E2E_SRC` / `*_BASE_URL` / `E2E_TEST_DIR` / `E2E_BUILD_MODE` / `E2E_CONNECT_TO`
2. Fill those values into the new `e2e-cli.sh.template`. For variables that need translating,
   **the "### 移行（N.x → M.x）" (migration) section has an old → new table** (a MAJOR bump always
   comes with this section)
3. **Show the diff against the old file and get approval.** Check that the removed and added lines are
   only those translations
4. Check that the generated `CLAUDE.md` section and `.worktrees/.gitignore` match the new contract's assumptions
5. Measure again with `references/step2-measure.md` only when the environment itself may have changed

The migration section is written in this form (an obligation of whoever raises MAJOR).

```markdown
### 移行（1.x → 2.x）

| 旧 | 新 | 移し替え方 |
|---|---|---|
| `E2E_OLD` | `E2E_NEW` | 値をそのまま。意味は変わらない |
| `E2E_GONE` | （消えた） | 落とす。代わりに … |
```

(Columns: old, new, how to carry it over. "値をそのまま。意味は変わらない" = keep the value; the meaning does not change. "（消えた） / 落とす。代わりに …" = (removed) / drop it; instead …)

### Required

| Variable | Meaning |
|---|---|
| `E2E_ID` | An identifier unique to this script. Also the key `clean` narrows by |
| `E2E_PROJECT` | The compose project name. Change it per copy if you run them in parallel |
| `E2E_NETWORK` | The existing network to piggyback on (its real name, including the project prefix) |
| `E2E_NODE_MODULES_VOLUME` | The existing volume to piggyback on (same) |
| `E2E_NAME_PREFIX` | The prefix of `container_name`. Change it per copy if you run them in parallel. **End it with `-<E2E_ID>`** (the default of `E2E_VIEWER_PREFIX` is derived from it) |
| `E2E_NODE_IMAGE` | The image for the app under test (e.g. `node:24-alpine`) |
| `E2E_IMAGE` | The Playwright image (the tag `init` built) |
| `E2E_SRC` | The **absolute path** of the app's tree (the bind mount source) |
| `E2E_WORKDIR` | The working directory inside the container (e.g. `/work/e2e`) |
| `E2E_BASE_URL` | Playwright's baseURL |
| `E2E_BUILD_CMD` | The command that builds dist (a string, split into argv) |
| `E2E_PREVIEW_CMD` | The command that serves dist (same) |
| `E2E_ASSETS` | The absolute path of this assets directory |

**All required variables are needed when compose loads the file, regardless of `profiles`.**
Interpolation runs before profiles are filtered, so even a setup that only uses `--profile test`
fails with 7 errors without `E2E_NODE_IMAGE` / `E2E_BUILD_CMD` / `E2E_PREVIEW_CMD` / `E2E_NODE_MODULES_VOLUME` /
`E2E_ASSETS` (measured). **Give them values even in a setup that does not use build mode**
(they cannot be omitted even with `E2E_BUILD_MODE=0`).

`E2E_NODE_MODULES_VOLUME` and `E2E_ASSETS` only need a *value*; **the volume does not have to
exist** (with only `--profile test`, it starts even if the volume was never created; measured).

### Optional (with defaults)

`E2E_PORT`(9323) / `E2E_TEST_DIR`(./tests) / `E2E_OUTPUT_DIR`(./test-results) /
`E2E_REPORT_DIR`(./playwright-report) / `E2E_PREVIEW_HOST`(preview.test) /
`E2E_PREVIEW_PORT`(4173) / `E2E_UID`(1000) / `E2E_GID`(1000) / `E2E_FILTER_LISTENING`(empty) /
`E2E_CONNECT_TO`(empty) / `E2E_CHECK_COPY`(empty) / `E2E_BUILD_MODE`(1) /
`E2E_VIEWER_PORT`(9323) / `E2E_VIEWER_PREFIX`(`E2E_NAME_PREFIX` with the trailing `-<E2E_ID>`
dropped) / `E2E_VIEWER_NAME`(`<E2E_VIEWER_PREFIX>-e2e-viewer`) /
`E2E_VIEWER_IMAGE`(`caddy:2-alpine`) / `E2E_VNC`(empty)

#### Namespace of docker labels (changed in 1.5.2)

The labels the assets put on containers are now `e2e-cli.ephemeral` / `e2e-cli.id` / `e2e-cli.viewer` /
`e2e-cli.viewer-conf`. No variables were added (implementation only), so `e2e-cli.sh` need not change.

- **Containers labeled by old assets are not removed by the new `clean`.** `clean` narrows by label.
  Run `clean --all` with the old assets before updating (the procedure in `references/update-assets.md`).
  If you forgot, check containers named `<E2E_VIEWER_PREFIX>` with `docker ps -a` and remove them
- **Restart the viewer.** A running viewer lacks the new labels, so `ensure_viewer` warns that it is
  outdated. After checking that no other `E2E_ID` is using it, run `clean --viewer` (it removes by name,
  so it works even though the labels changed)

#### noVNC panel inside UI mode (added in 1.5.1)

With `ui --vnc`, a noVNC panel floats at the bottom right of UI mode. No variables were added
(implementation only), so `e2e-cli.sh` need not change. The separate tab from 1.5.0
(`<E2E_ID>.vnc.e2e.localhost`) is still there and opens from the panel's ↗.

- **The panel inside UI mode is embedded in `uiMode.html` inside the image.** At build time, the `Dockerfile`
  inserts `vnc-panel.js` before `</body>` (if it cannot, the build stops).
  Move the panel by its title bar, resize it from the bottom-right corner, and collapse it. Its position
  and size are kept in the browser. noVNC is fetched from `<E2E_ID>.ui.e2e.localhost/__e2e/vnc/`
  (the same origin as UI mode)
- **If playwright is in the host's `node_modules`, the panel does not appear.** `npx` finds the
  playwright-core in the bind mount first, and `uiMode.html` without the embedding is served (measured).
  `ui --vnc` warns about it at startup; in that case, use noVNC in the separate tab
- **After replacing the assets, restart the viewer.** The `/__e2e/vnc/` route was added to
  `Caddyfile.viewer`. As in 1.5.0, `ensure_viewer` warns that it is outdated

#### `ui --vnc` (added in 1.5.0)

Run tests chosen and started in UI mode **in a headed browser, and watch it through noVNC**.
`e2e-cli.sh` need not change (`common.sh` sets `E2E_VNC` only for `ui --vnc`;
it is not something the user exports).

```
http://<E2E_ID>.ui.e2e.localhost:<port>/   UI mode (choose and run specs)
http://<E2E_ID>.vnc.e2e.localhost:<port>/  noVNC (watch that browser; view only)
```

- **Headed is decided at startup.** UI mode in 1.61.1 and 1.63.0 has no "Show browser"
  toggle, and the `--headed` given at startup carries over to each run (measured). `--vnc` passes it
- **There is one display.** Running in parallel overlaps the windows, so turn on "Single worker"
  in UI mode's Testing Options
- Inside the `ui` container, `Xvfb :99` → `x11vnc` (127.0.0.1:5900, `-viewonly`) →
  `websockify` + noVNC (:6080) start (`entrypoint.sh`). The viewer points at `.ui:6080`
- **After replacing the assets with 1.5.0, restart the viewer.** A running viewer keeps the
  `Caddyfile.viewer` it started with and does not know the vnc route. `ensure_viewer` warns that it is
  outdated (it keeps the hash of the startup `Caddyfile.viewer` in the label `e2e-cli.viewer-conf`).
  After checking that no other `E2E_ID` is using it, run `clean --viewer`
- `x11vnc` / `novnc` / `websockify` go into the image. The `Dockerfile` is part of the tag's hash,
  so the first run after replacing the assets rebuilds automatically
- **In the same version, the assets stopped carrying the Playwright version.** `init` reads the
  `@playwright/test` version from the target repository's `package-lock.json` and passes it with
  `--build-arg` as the base image tag. Replacing the assets keeps the target repository's version,
  and raising it is just a matter of raising the target's lock (the lock is part of the tag's hash,
  so the next run rebuilds)

#### Shared viewer (added in 1.4.0)

The `report` and `ui` screens **do not expose ports on the host**. Instead, a Caddy (the viewer),
**one per repository**, gathers them on one host port and **routes by host name**.

```
http://<E2E_ID>.e2e.localhost:<port>/     the latest HTML report (report)
http://<E2E_ID>.ui.e2e.localhost:<port>/  UI mode (ui)
http://<E2E_ID>.vnc.e2e.localhost:<port>/ noVNC (ui --vnc; added in 1.5.0)
```

- **No need to remember the port.** It starts at 9323 (the default of Playwright's `show-report` /
  UI mode), and goes up to 9324, 9325 if taken. The port actually taken appears in `status` and the startup banner
- **Neither `/etc/hosts` nor DNS is needed.** Both curl and Chromium resolve `*.localhost` to loopback
  without DNS, per RFC 6761 (measured). Browsers treat `*.localhost` as a secure context,
  so there is no certificate warning even without TLS
- **Published only on the host's loopback (127.0.0.1) (changed in 1.5.3).** Earlier it was published
  without an IP and reachable from the LAN. The viewer only picks a destination by the Host header and has
  no authentication, so anyone who could reach it could operate UI mode and read traces. `*.localhost`
  resolves to loopback, so how you open it does not change. A viewer started with assets 1.5.2 or older
  keeps the old publishing until it is taken down, and `run` / `ui` / `report` warn about it.
  Take it down with `clean --viewer`, and the next start publishes on 127.0.0.1
- **Upstreams are looked up by container name.** A container from `docker compose run` gets **no
  alias for its service name** (measured; one started with `up` does), so the caller adds
  `run --name <E2E_VIEWER_PREFIX>-<E2E_ID>.report`, and that name becomes the alias
- **The user or the agent takes it down.** Another `E2E_ID` in the same repository may be using it,
  so it is not taken down when `run` / `ui` / `report` end. By default `clean` leaves it too
  (it has no `e2e-cli.ephemeral` label, so even `clean --all` leaves it).
  Remove it with `clean --viewer`
- The configuration is `Caddyfile.viewer`. **The domains are written as fixed values** — making them
  environment variables would shift N in `{labels.N}` along with the number of labels

#### `E2E_BUILD_MODE` (added in 1.3.0)

Setting it to `0` gives **a setup that does not use build mode (`--build`) or `check` / `result`**.
Set it when the target app does not take the form "build dist and serve it from one container"
(apps that need an app server and a database, such as Laravel, Rails, or Django). The decision is made
by the cut-off in `references/step1-target.md`.

- `--build` / `check` / `result` stop at the entry point with exit code 2 (they stop with the reason,
  rather than failing to start for no visible reason)
- `status` no longer shows the node_modules volume line. **This is the real purpose** — a red
  `(無い)` (missing) for an unused volume would send the agent's self-diagnosis the wrong signal to fix it

#### `E2E_CHECK_COPY` (added in 1.2.0)

Files `check` copies into the commit's snapshot. Paths relative to the repository root,
separated by spaces (paths containing spaces cannot be written). The snapshot is a `git worktree`, so
`.gitignore`d files are not in it. List here what the build needs (`.env.e2e`, etc.).

`check` also needs the following.

- `.worktrees/.gitignore` (containing `*` and `!.gitignore`). It stops if the snapshot is not ignored
- `E2E_SRC` and `E2E_DEPS_DIR` inside the repository, so they can be re-pointed to the snapshot
- `flock` (util-linux). It takes a lock so that `run` / `ui` / `check` do not run at the same time

#### `E2E_CONNECT_TO` (added in 1.1.0)

`HOST1:PORT1:HOST2:PORT2`, the same as curl's `--connect-to`. Keeps the URL's host name (Host / SNI)
and replaces only the connection target. **Needed for `*.localhost` URLs** — curl (measured with 8.22)
and Chromium both resolve them to loopback without DNS, so they never reach the service on the network.
Adding a network alias does not help either.

- `common.sh`'s readiness wait (curl) uses it for `--connect-to`
- `compose.yml` passes it to the Playwright container. **The assets do not handle the Chromium side** —
  `playwright.config.ts` must turn it into `--host-resolver-rules=MAP HOST1 HOST2` and put it in
  `launchOptions.args` (without it, only the tests fail with `ERR_CONNECTION_REFUSED`)
