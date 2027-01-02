# Introduction

masnmt/skills is a collection of [Claude Code](https://code.claude.com/) skills for software development work.
A skill is a set of instructions that Claude Code reads (`SKILL.md`) and scripts called from those instructions.
With the [skills](https://github.com/vercel-labs/skills) CLI, you pick only the skills you want by name and install them.

## Skills

| Skill | What it does | How to call it |
|---|---|---|
| [Commit skill (gen-commit-message)](/en/gen-commit-message/) | Writes a commit message from the working tree's changes in the repository's language and style, and commits after you confirm | `/gen-commit-message`, or ask it to "commit this" |
| [PR skill (gen-pr-message)](/en/gen-pr-message/) | Writes a Japanese pull request title and description from the commits and diff since the base branch, and pushes and opens the pull request after you confirm | `/gen-pr-message`, or ask it to "open a PR" |
| [Notes skill (setup-maintainings)](/en/setup-maintainings/) | Sets up notes in a repository to record the "why" behind the code | `/setup-maintainings` (runs only when called) |
| [E2E skill (setup-e2e-cli)](/en/setup-e2e-cli/) | Sets up in a repository an environment that runs Playwright E2E tests in Docker, and `e2e-cli.sh` to run them | `/setup-e2e-cli` (runs only when called) |
| [HTTPS skill (setup-local-https)](/en/setup-local-https/) | Generates in a repository an environment that opens local development over HTTPS (Caddy in Docker, plus PHP and others only when needed) | `/setup-local-https` (runs only when called) |
| [Graph engineering skill (setup-agent-graph)](/en/setup-agent-graph/) | Sets up in a repository a way to add features with 11 agents, divided into research, design, implementation, verification, and integration | `/setup-agent-graph` (runs only when called). After that, `/run-agent-graph <what to make>` |

The names follow a rule.

- **`gen-*`** skills write text each time you use them (commit messages, pull request descriptions)
- **`setup-*`** skills place a setup in a repository, and later update it with the same skill

The names are hard to say, so this documentation calls gen-commit-message the "**commit skill**", gen-pr-message the "**PR skill**", setup-maintainings together with the skill it deploys into a repository to write notes the "**notes skill**", setup-e2e-cli together with the E2E setup it generates the "**E2E skill**", setup-local-https the "**HTTPS skill**", and setup-agent-graph together with the run-agent-graph it deploys the "**graph engineering skill**".

Calling any skill with an argument makes it an instruction for that run (`/gen-commit-message write it in English`, etc.).

**Install both the notes skill and the E2E skill, and their effects multiply** ([Using them together](./combine)).

## Prerequisites

- **Claude Code only.** The skills find their bundled scripts through `${CLAUDE_SKILL_DIR}`, so they do not work in agents that do not substitute this variable
- The commit skill, the notes skill, and the graph engineering skill give confirmations and reports in the conversation language. The commit skill writes messages in the repository's language, and the notes skill writes notes in the language chosen at deployment (English or Japanese). The E2E skill reports in Japanese. The PR skill reports in Japanese and writes the pull request title and description in Japanese too
- **Only the PR skill pushes.** It pushes to open the pull request when you enter OK at the confirmation. The commit skill stops at the commit

## What to read next

- [Using them together](./combine)
- [Installation](./install)
- [Requirements](./requirements)
- [Feedback](./feedback) — how to send the "feedback on the skill itself" that a skill outputs at the end of a run
- [Glossary](./glossary) — terms used in this documentation
