# Installation

This page shows how to handle all three skills together with the [skills](https://github.com/vercel-labs/skills) CLI.
How to install each skill is on its "Usage" page
([Commit skill](/en/gen-commit-message/usage), [Notes skill](/en/setup-maintainings/usage), [E2E skill](/en/setup-e2e-cli/usage)).

## Install

```sh
npx skills add masnmt/skills --skill '*' -g
```

- `--skill '*'` installs all the skills in this repository
- **When asked which agents to install to, choose Claude Code.** The skills do not work in other agents ([Requirements](./requirements))
- With `-g`, they are installed in your home directory and are available in every project.
  If you choose only Claude Code, they are placed in `~/.claude/skills/`. If you choose other agents too, they are placed in `~/.agents/skills/` and linked from each agent's directory
- **Install the notes skill and the E2E skill with `-g`.** Both place a setup in other repositories, and if you install them in a project, the skill itself becomes a tracked file of the repository it places the setup in.
  The commit skill can also be installed in a single project only

After installing, start a new session and check that the skill's name, like `/gen-commit-message`, appears in completion.

### Installing a pinned version

Each version of a skill has a tag `<skill-name>-v<version>` (e.g. `gen-commit-message-v1.5.0`).
Add the tag after `#` to install that version.

```sh
npx skills add 'masnmt/skills#gen-commit-message-v1.5.0' --skill gen-commit-message
```

- **Write `#`, not `@`.** `masnmt/skills@gen-commit-message-v1.5.0` looks for a skill named `gen-commit-message-v1.5.0`.
  The skills CLI reads what follows `@` as a tag only when it has the form `v1.2.3`
- In zsh, `#` may be read as a special character, so quote the whole argument
- **A skill installed at a pinned version does not move up when you update.** The CLI remembers the tag it was installed with and fetches the same tag on update.
  To move up, reinstall with a new tag, or without a tag

## Update

```sh
npx skills update gen-commit-message setup-maintainings setup-e2e-cli -g
```

- Skills installed without a tag move up to the head of main
- Each skill's versions and changes are in the GitHub [Releases](https://github.com/masnmt/skills/releases) and in `CHANGELOG.md` in the skill's directory
- For the notes skill and the E2E skill, the skill also updates the setup it placed in a repository.
  Update the skill first, then call it again in the repository where it placed the setup
  ([Taking in updates for the notes skill](/en/setup-maintainings/update), [Updating the E2E skill's assets](/en/setup-e2e-cli/update))

## Uninstall

```sh
npx skills remove gen-commit-message setup-maintainings setup-e2e-cli -g
```

Removing the skills leaves what the notes skill and the E2E skill placed in your repositories.
What they placed belongs to that repository, so if you do not need it, remove it on the repository's side.
