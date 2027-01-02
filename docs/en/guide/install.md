# Installation

This page shows how to handle all the skills together with the [skills](https://github.com/vercel-labs/skills) CLI.
How to install each skill is on its "Usage" page
([Commit skill](/en/gen-commit-message/usage), [PR skill](/en/gen-pr-message/usage), [Notes skill](/en/setup-maintainings/usage), [E2E skill](/en/setup-e2e-cli/usage), [HTTPS skill](/en/setup-local-https/usage), [Graph engineering skill](/en/setup-agent-graph/usage)).

## Install

```sh
npx skills add masnmt/skills --skill '*' -g
```

- `--skill '*'` installs all the skills in this repository
- **When asked which agents to install to, choose Claude Code.** The skills do not work in other agents ([Requirements](./requirements))
- With `-g`, they are installed in your home directory and are available in every project.
  If you choose only Claude Code, they are placed in `~/.claude/skills/`. If you choose other agents too, they are placed in `~/.agents/skills/` and linked from each agent's directory
- **Install the skills whose names start with `setup-` with `-g`.** All of them place a setup in other repositories, and if you install them in a project, the skill itself becomes a tracked file of the repository it places the setup in.
  The commit skill and the PR skill can also be installed in a single project only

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
npx skills update gen-commit-message gen-pr-message setup-maintainings setup-e2e-cli setup-local-https setup-agent-graph -g
```

- Skills installed without a tag move up to the head of main
- Each skill's versions and changes are in the GitHub [Releases](https://github.com/masnmt/skills/releases) and in `CHANGELOG.md` in the skill's directory
- For the notes skill, the E2E skill, and the graph engineering skill, the skill also updates the setup it placed in a repository.
  Update the skill first, then call it again in the repository where it placed the setup
  ([Taking in updates for the notes skill](/en/setup-maintainings/update), [Updating the E2E skill's assets](/en/setup-e2e-cli/update), [Updating the graph engineering skill](/en/setup-agent-graph/usage#updating))
- The files the HTTPS skill generates belong to the repository. Updating the skill does not change them.
  Called again in the repository it generated into, it looks at the existing environment and asks whether to fix it ([Usage](/en/setup-local-https/usage))

### Getting notified of updates

The skills CLI does not tell you when a new version of a skill comes out.
If a Claude Code SessionStart hook runs `npx skills check -g` once a week, Claude Code tells you at startup when there are updates.
Setting this up is optional.

Place the following script at `~/.claude/hooks/skills-update-check.sh`.

<<< @/en/guide/skills-update-check.sh

Add the following hook to `~/.claude/settings.json`.
If you already have other hooks, add it to the `SessionStart` array inside `hooks`.
It is called with `bash`, so the script does not need execute permission.

```json
{
  "hooks": {
    "SessionStart": [
      {
        "matcher": "startup",
        "hooks": [
          { "type": "command", "command": "bash \"$HOME/.claude/hooks/skills-update-check.sh\"" }
        ]
      }
    ]
  }
}
```

- It checks only when you start a new session (not on `--resume` or `/clear`).
  If less than 7 days have passed since the last check, it does nothing. It keeps its records in `~/.cache/skills-update-check/`
- The check runs in the background, so startup does not wait.
  In exchange, the updates are reported at the startup after the check. They are reported only once, and if you do not update, again the next week
- If a skill whose name starts with `setup-` has an update, the message also says that calling it in the repositories it set up updates what it placed there too.
  It goes by the name alone, so it says this for skills starting with `setup-` from other repositories too
- It looks at all skills installed with `-g`, including skills installed from other repositories.
  It does not look at skills installed in a project, so run `npx skills check -p` in that project
- Skills installed at a pinned version are not reported even when a new version comes out. `skills check` compares against the tag they were installed with
- Without `npx` (Node.js), it does nothing. The skills CLI's usage reporting is turned off with `DISABLE_TELEMETRY=1`
- To stop, remove the hook from `settings.json`, and delete the script and `~/.cache/skills-update-check/`

## Uninstall

```sh
npx skills remove gen-commit-message gen-pr-message setup-maintainings setup-e2e-cli setup-local-https setup-agent-graph -g
```

Removing the skills leaves what the skills whose names start with `setup-` placed in your repositories.
What they placed belongs to that repository, so if you do not need it, remove it on the repository's side.
