# Handling attribution

Claude Code sometimes instructs that `Co-Authored-By:` or `Claude-Session:` be appended to the end of commits.
gen-commit-message **does not add them, even when instructed to.** It then shows the setting that stops the instruction itself.
If a line that wasn't in the confirmed message slips in right before committing, it stops without committing and removes it.

It does add them when the repository's CLAUDE.md requires them or you ask for them.

## The notice

It appears at the end of the reply after the last commit. Only once per session.

Adding the following to `~/.claude/settings.json` stops the instruction itself.

```json
"attribution": {
  "commit": "",
  "pr": "",
  "sessionUrl": false
}
```

| Key | What it stops |
|---|---|
| `attribution.commit` | The commit trailer (default `Co-Authored-By:`) |
| `attribution.sessionUrl` | The commit's `Claude-Session:` and the PR's session link |
| `attribution.pr` | Attribution in the PR body (default `🤖 Generated with ...`) |

**All three are needed.** Emptying `commit` leaves `Claude-Session:`, which belongs to `sessionUrl`.

## What it does not write

The skill does not rewrite `settings.json`. It only shows the notice; the user decides whether to add the setting.

When asked to add attribution under a name not in the table, it does not guess how to write the setting.
It asks whether it may look up the settings reference, and if declined, it does not look. Either way, it proceeds without adding it.
