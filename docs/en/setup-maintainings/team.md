# Team members and worktrees

In a repository with the layered layout, the notes are in a separate private repo.
A newly cloned working tree, or one created with `git worktree add`, has no notes.
These are the steps to overlay the notes onto it.

## Overlaying with /setup-maintainings

Call `/setup-maintainings` in a working tree without the notes and choose "Join the team's notes repo."
In a worktree, it takes this path automatically.

1. You are asked for the URL of the notes repo
2. It clones the notes repo into a temporary directory
3. It runs `.claude/skills/edit-maintainings/layer/attach.sh` in the clone (the script that overlays the notes layer on a working tree), passing the working tree's root
4. It deletes the temporary directory

**It doesn't run the deployment script.** Creating an empty notes layer would give you something separate from the team's notes.
It uses the attach.sh in the clone, not the one in this skill's template, so that it matches the version the team has taken in.

## Overlaying by hand

Team members who can read and write the notes repo can also overlay it without the skill.

```sh
git clone <notes repo> /tmp/memo
/tmp/memo/.claude/skills/edit-maintainings/layer/attach.sh <working tree root>
rm -rf /tmp/memo
```

If a file with the same path already exists in the working tree of the original repository (the public side), attach.sh stops without changing anything.

## Worktree cautions

- A worktree's notes layer is placed in `.git/layers/worktrees/<worktree name>.git`
- `git worktree remove` doesn't delete it, so that unpushed notes aren't lost. Delete it by hand when you no longer need it.
  If you recreate a worktree with the same name, it picks the layer up again
- After `git worktree move`, run `.claude/skills/edit-maintainings/layer/attach.sh --init .` at the new location
