# Prompting /simplify and /code-review

After committing, if unpushed changes have piled up, it prints one line at the end of the reply to prompt `/simplify`.

```
6 unpushed commits (4 after simplify): code +348 lines / docs +40 lines → /simplify a1b2c3d..HEAD
```

It only counts; it never runs `/simplify` on its own. You can pass the range shown on the line as is.

## How it counts

- It prints the line **if unpushed code additions reach 300 lines or more**.
  The line count can be changed in the repository's CLAUDE.md, and 0 means never print it ([Matching the repository](./repo-style))
- Unpushed means "commits that are on no remote". Whether an upstream is set is not considered
- Only added lines are counted. Deleted lines are not (deleted code is nothing to review).
  Rewritten lines count as additions
- Docs (`.md` `.org` `.txt` `.rst` `.adoc`) are counted separately and not included in the threshold
- Lock files and binaries are not counted
- In a repository with no remotes at all, nothing is printed

## The mark

When the result of `/simplify` or `/code-review` is committed, it places a mark (`refs/simplify/last`) at that position.

| What was committed | What it does |
|---|---|
| The result of `/simplify` | Places a mark (`refs/simplify/last`) on HEAD and prompts `/code-review` for the same range |
| The result of `/code-review` | Places a mark on HEAD and prints nothing. The lines of those fixes do not prompt `/simplify` |

- If there is a mark, only changes after the mark are counted. So that what `/simplify` already covered is not counted again
- The mark disappears when it is pushed, or when amend or rebase takes it out of HEAD's ancestry.
  Then all unpushed changes are counted again
- The mark is a local-only ref and is not sent by `git push` by default

## Counting rewritten history

Before history is rewritten and force pushed, the rewritten commits also count as "unpushed".
Counting them as is would count again content that is already on the remote.

So if there is a remote-tracking ref corresponding to the history before the rewrite, it also counts from that ref's content and uses whichever gives fewer additions as the starting point.
The range shown when prompting `/code-review` comes from the same starting point.
