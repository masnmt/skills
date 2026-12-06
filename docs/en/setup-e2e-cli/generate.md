# Initial generation

When you call `/setup-e2e-cli` in a repository that has no assets yet, it generates the setup in four stages.

## Stages

| Stage | What it does |
|---|---|
| 1. Check the target and prerequisites | Where to place things, and whether build mode and dev mode can work |
| 2. Measure the existing setup | Network names, volume names, the dev server URL, and so on |
| 3. Place the assets and write `e2e-cli.sh` | Also adds the README and the CLAUDE.md section |
| 4. Verify by actually running it | Exit codes, Ctrl+C, the viewer, and so on. Finally reports what it noticed |

### 1. Check the target and prerequisites

Before loading the assets, it determines the following two things (an early cutoff). Noticing them later would mean redoing the work after getting as far as stage 3.

**Whether build mode works.** Build mode takes the form "build a dist → serve it from a single container → terminate HTTPS", and assumes a Vite SPA.
If any of the following applies, it sets `E2E_BUILD_MODE=0` for a dev-mode-only setup.

- Serving needs an app server (php-fpm, puma, gunicorn, etc.)
- Serving needs separate services such as a database or a cache
- Building and serving need different images

It does not work around this by adding compose services to the assets, because they would be overwritten the next time the assets are updated. If something is missing, it tells you, along with what is needed.

**Whether there is a compose to piggyback on.** If the dev server just runs on the host and there is no compose, it designs and adds an E2E-only dev stack (compose and Dockerfile) on the spot. The assets have no template for it.

**Whether dev mode can piggyback on the existing dev server.** In a setup that uses mocks (MSW, etc.), if the dev server points at the real API, only E2E fails, on CORS.
In that case it leaves the existing dev server alone and adds an E2E-only dev service plus a per-mode env that empties the API base URL.

### 2. Measure the existing setup

Network and volume names are fixed to their **actual names**, including the compose project name prefix.
Names written from guesses make E2E fail, because it cannot find what it piggybacks on.

It also looks at the dev server URL, where `node_modules` sits inside the volume, `.gitignore`d files that the build reads, whether `@smoke` tags exist, and so on.
If the app uses APIs available only in a secure context (`crypto.randomUUID`, Service Worker, etc.), dev mode also uses HTTPS (it puts Caddy in front of the dev server).

### 3. Place the assets and write `e2e-cli.sh`

- Copies all assets except `*.template` without changes
- Exports the measured values in `e2e-cli.sh`
- Writes a README next to `e2e-cli.sh`. The usage list is taken from the output of `help`
- Adds a section on how to run E2E to the root `CLAUDE.md`. **Before writing it, it shows you the diff and gets your approval**
- Places a `.gitignore` in the test directory (npm and Chromium caches, test outputs)
- Places `.worktrees/.gitignore` if build mode is used

If you point it at a location inside an existing E2E environment, it does not rewrite anything and only shows the diff.

### 4. Verify by actually running it

It checks things like the following by actually running them.

- A deliberately failing spec gives a nonzero exit code
- Generated files come out owned by the user on the host
- Stopping `ui` with Ctrl+C leaves no containers behind
- Requests reach the shared viewer and are routed by host name

If it migrated existing E2E tests, it checks that they give the same results as before the migration.
For specs that were already failing before the migration, it confirms through the old path that the migration is not the cause before reporting them.

## A second `e2e-cli.sh`

Calling it again in the same repository adds a second `e2e-cli.sh`.
It is written so that changing `E2E_ID` splits off the project name, container names, lock, and viewer destination all together.
The CLAUDE.md section is not duplicated; the command examples are listed side by side in the same section.
