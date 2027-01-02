# skills

English | [日本語](README.ja.md)

Reusable skills for AI agents in software development workflows, built for Claude Code.
Detailed usage is in the [documentation](https://masnmt.github.io/skills/en/).
The notes skill and the E2E skill multiply each other's effect when installed together
([Using them together](https://masnmt.github.io/skills/en/guide/combine)).

## Skills

### gen-commit-message (commit skill)

Compares the working tree with HEAD, writes a commit message in the repository's language and style, and commits after you confirm.
It proposes splitting changes into commits that are easy to revert, and proposes amend when a change continues the previous commit.
→ [Documentation](https://masnmt.github.io/skills/en/gen-commit-message/)

### gen-pr-message (PR skill)

Reads the commits and diff since the base branch, writes a pull request title and description, and pushes and opens the pull request on GitHub after you confirm.
It compares against the latest base on the remote, not the local one, and follows the repository's pull request template when there is one.
It takes the "why" from the conversation and commit messages, and does not fill in guesses.
Its reports, titles, and descriptions are in Japanese.
→ [Documentation](https://masnmt.github.io/skills/en/gen-pr-message/)

### setup-maintainings (notes skill)

Sets up a place in your repository to record the "why" behind the code.
For people who leave long-term maintenance to an agent and have been hurt when "why is it like this" got lost.
It deploys a skill that writes these notes, asks about the layout, the disclosure, and the language of the notes, and goes on to adapt it to the repository.
For the layout, you choose whether the notes live in the same repository as the code, or in a separate private repo layered on the same working tree.
The layered layout suits public repositories, or existing ones you do not want to clutter.
The notes are written in English or Japanese, whichever you choose.
→ [Documentation](https://masnmt.github.io/skills/en/setup-maintainings/)

### setup-e2e-cli (E2E skill)

Sets up an environment that runs Playwright E2E tests in Docker, and an `e2e-cli.sh` that drives it.
It measures your existing compose setup before placing the assets.
E2E runs through `run` / `ui` / `report`, plus `check`, which runs in the background after a commit.
Its reports and the files it generates are in Japanese.
→ [Documentation](https://masnmt.github.io/skills/en/setup-e2e-cli/)

### setup-local-https (HTTPS skill)

Makes your local development environment open over HTTPS, without warnings.
It issues a certificate with mkcert on the host and generates, in your repository, the smallest setup that meets your requirements, with Caddy in Docker terminating TLS.
It can serve static files, an app's server running on the host, or PHP (with Apache when `.htaccess` is needed). On WSL2, it guides you through making the Windows browser trust the certificate authority.
Its reports and the files it generates are in Japanese.
→ [Documentation](https://masnmt.github.io/skills/en/setup-local-https/)

### setup-agent-graph (graph engineering skill)

Sets up in your repository a way to add features with 11 agents, divided into research, design, implementation, verification, and integration.
After deploying it, call `/run-agent-graph <what to make>`. The role that builds and the role that checks are separate, and pass or fail is decided from exit codes.
It asks you about what has no rule to be found, starts implementation after you approve the design, and stops at the commits and the pull request description.
One run launches many agents, so it uses a lot of your quota; small changes have a light flow with six launches.
Questions and reports are in the language of the conversation.
→ [Documentation](https://masnmt.github.io/skills/en/setup-agent-graph/)

## Background

The commit skill, the notes skill, and the E2E skill were grown by the author through daily work and moved here from a personal dotfiles repository.
gen-commit-message started in April 2026 as a Claude Code custom command (`commands/`) and has been managed as a skill in dotfiles since June.
The E2E skill and the notes skill have been in use in work repositories since September 2026.
gen-pr-message was started as a skill in dotfiles in September 2026 and moved here in December.
The HTTPS skill was started in December 2026 from an environment built by hand in a repository.
The graph engineering skill was written in January 2027 and fixed after taking it once through a small sample store.
What they ran into and fixed before going public is in the "前史" (pre-public history) section at the end of each skill's changelog, in Japanese
([gen-commit-message](skills/gen-commit-message/CHANGELOG.md), [gen-pr-message](skills/gen-pr-message/CHANGELOG.md), [setup-maintainings](skills/setup-maintainings/CHANGELOG.md), [setup-e2e-cli](skills/setup-e2e-cli/CHANGELOG.md), [setup-local-https](skills/setup-local-https/CHANGELOG.md), [setup-agent-graph](skills/setup-agent-graph/CHANGELOG.md)).

## Installation

Install each skill by name with the [skills](https://github.com/vercel-labs/skills) CLI.

```sh
npx skills add masnmt/skills --skill gen-commit-message
npx skills add masnmt/skills --skill gen-pr-message
npx skills add masnmt/skills --skill setup-maintainings -g
npx skills add masnmt/skills --skill setup-e2e-cli -g
npx skills add masnmt/skills --skill setup-local-https -g
npx skills add masnmt/skills --skill setup-agent-graph -g
```

When asked which agent to install for, choose Claude Code.
Updating and uninstalling are covered in [Installation](https://masnmt.github.io/skills/en/guide/install).

## Requirements

Claude Code v2.1.69 or later, git, and bash 3.2 or later (works with the bash that ships with macOS). gen-pr-message also needs gh (GitHub CLI), setup-e2e-cli and setup-local-https need Docker (Compose v2), and setup-local-https needs mkcert.
Works on Linux and macOS. On Windows, use it inside WSL2.
Details are in [Requirements](https://masnmt.github.io/skills/en/guide/requirements).

## Feedback

When a run gets stuck somewhere, each skill ends its report with feedback on the skill itself.
Paste it as is into the [form](https://forms.gle/2Eny2q2nKpQ6o8TZ6), choosing the skill.
The skills are told not to include anything that identifies your repository or you, and they check before showing it.
Please read it once before sending ([Feedback](https://masnmt.github.io/skills/en/guide/feedback)).

## Development

How to change a skill, version it, and run the tests is in [CONTRIBUTING.md](CONTRIBUTING.md) (in Japanese).

## License

[MIT](LICENSE)
