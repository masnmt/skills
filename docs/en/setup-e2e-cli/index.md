# E2E skill

**A skill for anyone who wants Claude Code to run Playwright E2E tests reliably, with the same steps every time.**

It sets up a Docker-based environment in your repository, along with e2e-cli.sh to run it.

This skill's reports and the files it places in your repository are in Japanese.

In this documentation, setup-e2e-cli and the E2E setup it generates in a repository are together called the "**E2E skill**".
What it generates is `e2e-cli.sh`, a CLI that runs the E2E tests, and the assets it loads (Docker configuration and scripts placed in `e2e/lib/`, identical in every repository).

## Common pain points

- **The agent assembles `docker compose -f … --profile … run --rm …` every time and gets network or volume names wrong.**
- **The first-time E2E setup is heavy.** You wait for `npm install` and browser downloads every time a container is recreated
- **Waiting for the full E2E suite is painful, so in the end nobody runs it before committing.**
- **Opening UI mode or the report in a browser is a hassle.** You can't keep the port numbers in your head, and on WSL you don't even know whether you can open them from the Windows side
- **You want to see how the tests the agent wrote actually behave in a headed browser.**

## What you get

**E2E operations collapse into a single `e2e-cli.sh` subcommand.**

```sh
./e2e/e2e-cli.sh run member-payment     # run only the specs related to the change
./e2e/e2e-cli.sh check HEAD             # after committing, run everything in the background
./e2e/e2e-cli.sh result HEAD            # before pushing, look at that result
./e2e/e2e-cli.sh ui --vnc               # UI mode plus the screen of the running browser (viewed with noVNC)
```

- **Repository-specific values are measured and baked into `e2e-cli.sh`.** Network names, volume names, and the dev server URL are fixed to their actual names, not guesses
- **An image with the dependencies baked in means no first-time setup.** It is rebuilt only when the dependencies (lock) or the assets change
- **How Claude Code should run E2E goes into CLAUDE.md.** Claude follows the same flow every time: only the related specs before committing, `check` in the background after committing, and a look at `result` before pushing ([Running E2E with Claude Code](./with-claude))
- **Screens open at names like `http://<ID>.e2e.localhost:9323/`.** The host name decides where a request goes, so you don't have to remember ports. Even with Docker inside WSL, you can open them from a Windows browser ([Shared viewer and ui --vnc](./viewer))
- **You can run several E2E setups side by side in the same repository, per endpoint or per purpose.** Give each `e2e-cli.sh` a different name (`E2E_ID`), and its containers, lock, and destinations are all kept separate
- **You can later update the assets to a new version with the same skill.** If you have edited them, it stops and tells you ([Updating the assets](./update))

## Combining with the notes skill

Install it together with the [notes skill](/en/setup-maintainings/), and the benefits multiply as time goes on.
Pitfalls found when E2E fails are recorded in the notes, and the notes make the next fix faster ([Using them together](/en/guide/combine)).

## What to read next

- [Usage](./usage) — installation, how to invoke it, what it places
- [Installation](/en/guide/install)
