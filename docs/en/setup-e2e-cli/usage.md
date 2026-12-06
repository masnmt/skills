# Usage

This skill sets up, in your repository, an environment that runs Playwright E2E tests in Docker, along with `e2e-cli.sh` to run it.
It folds the practice of calling compose directly into a single subcommand, and removes the first-time setup with an image that has the dependencies baked in.

## Installation

The steps for installing all five skills at once are in [Installation](/en/guide/install). To install only this skill:

```sh
npx skills add masnmt/skills --skill setup-e2e-cli -g
```

Add `-g` to install it in your home directory. This skill places its setup in other repositories, so if you install it into a project, the skill itself becomes a tracked file of the repository it was installed into.

## How to invoke

Call `/setup-e2e-cli` in the repository where you want to run E2E tests. **It runs only when you call it.**
Arguments you add become instructions for that run (the target repository, the endpoint name, where to put the assets, and so on).
If the repository already has E2E tests running on compose, it reads them first and then migrates them.

## What it places

| Item | Nature |
|---|---|
| Assets (`compose.yml`, `Dockerfile`, `common.sh`, `Caddyfile`, etc. in `lib/`) | The same in every repository. Differences come in through environment variables |
| `e2e-cli.sh` | Specific to the repository. A thin file that only exports values and loads the assets |
| `README.md` next to `e2e-cli.sh` | Instructions for people to read |
| A section added to the root `CLAUDE.md` | Instructions telling Claude how to run E2E ([Running E2E with Claude Code](./with-claude)) |
| `.worktrees/.gitignore` | Hides from git the place where `check` creates commit snapshots (only in setups that use build mode) |
| `.gitignore` in the test directory | Hides from git the container's `HOME` (npm and Chromium caches) and the test outputs |
| An E2E-only dev service and per-mode env files | Only in setups that use mocks (MSW, etc.). Added to the existing compose and app |
| An E2E-only dev stack | Only in setups with no compose to piggyback on. Designed on the spot and added to the repository |

The assets are copied without changes. Per-repository differences come in through environment variables in `e2e-cli.sh` ([Environment variable contract](./contract)).

## Two modes

| Mode | Commands | Applies to |
|---|---|---|
| dev mode | `run` / `ui` / `report` | Any app. Hits the running dev server |
| build mode | `--build`, and `check` built on top of it | Apps that build a dist and serve it from a single container (Vite SPAs) |

For apps that need an app server or a database (Laravel, Rails, Django, etc.), set `E2E_BUILD_MODE=0` for a dev-mode-only setup.
Which case applies is determined at the start of generation ([Initial generation](./generate)).

## Updating and adding a second one

- **Calling it in a repository that already has the assets updates the assets** (when `e2e/lib/VERSION` exists).
  It does not regenerate anything ([Updating the assets](./update))
- You can also add a second `e2e-cli.sh` (per endpoint or per purpose). The assets are shared

## Details

- [Initial generation](./generate)
- [e2e-cli.sh commands](./commands)
- [Running E2E with Claude Code](./with-claude)
- [Shared viewer and ui --vnc](./viewer)
- [--build and check](./build-mode)
- [Updating the assets](./update)
- [Environment variable contract](./contract)
