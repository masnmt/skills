# Requirements

## Common

- **Claude Code v2.1.69 or later.** The skills find their bundled scripts through `${CLAUDE_SKILL_DIR}`, so in agents that do not substitute this variable, the scripts cannot be found and the skills do not work
- git
- **bash 3.2 or later.** The bash that ships with macOS works as is. You do not need to install a newer bash with Homebrew

## OS

| OS | Support |
|---|---|
| Linux | Supported |
| macOS | Supported. The bundled scripts are tested in CI with the bash that ships with macOS and BSD commands |
| Windows | **Use them inside WSL2.** Run Claude Code inside WSL2 too. Native Windows (Git Bash) is not supported |

setup-e2e-cli and setup-local-https have not yet been run end to end with Docker Desktop on macOS.

## gen-commit-message

Works with only the common requirements above.

## gen-pr-message

- [gh (GitHub CLI)](https://cli.github.com/). Without it, the skill does not open the pull request and writes the title and description to `.git/PR_MESSAGE.txt`
- git 2.22 or later
- `origin` is a repository on GitHub

Retrying over HTTPS when SSH cannot push works only when `origin` is on github.com.
It assumes gh's credentials are registered with git (`gh auth setup-git`).

## setup-maintainings

- git 2.13 or later

## setup-e2e-cli

- Docker (Compose v2)
- git 2.31 or later
- `check` needs flock (util-linux). Without it, only `check` does not work.
  macOS does not have it, so install it with `brew install flock`

On WSL2, run it with the Docker Engine inside WSL2, and you can open `*.e2e.localhost` from a browser on Windows ([Shared viewer](/en/setup-e2e-cli/viewer)).

## setup-local-https

- Docker (Compose v2)
- mkcert. The skill guides you through making the browser trust its certificate authority ([Usage](/en/setup-local-https/usage))

The `proxy` setup (placed in front of an app's server running on the host) runs Caddy on the host network.
It has been checked with Docker on Linux (including the Docker Engine inside WSL2), but not yet with Docker Desktop (macOS and others) ([Choosing a setup](/en/setup-local-https/backends)).

## setup-agent-graph

Deploying works with only the common requirements above.
The deployed `/run-agent-graph` runs the repository's tests and E2E locally. If there is no tool for E2E, you are asked during preparation how to check instead.
