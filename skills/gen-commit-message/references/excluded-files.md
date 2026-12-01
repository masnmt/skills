# Files whose diff is not read

**Leave lock files out of `git diff HEAD`.** Their diff says nothing about the intent of the change,
and thousands of lines of noise bury the changes that should be read.

`package-lock.json` `yarn.lock` `pnpm-lock.yaml` `bun.lockb` `composer.lock`
`Gemfile.lock` `Cargo.lock` `poetry.lock` `uv.lock` `go.sum`, etc.

Binary files need not be excluded. `git diff` prints only one line, `Binary files ... differ`,
so they are not noise however many MB they are.

Exclude **only what actually appeared in `git diff HEAD --stat`.**
Listing paths that do not exist is pointless.

```bash
git diff HEAD -- ':(exclude)*package-lock.json' ':(exclude)*pnpm-lock.yaml'
```

**Do not drop the leading `*`.** Without it, only the top-level file matches, and nested ones such as
`frontend/package-lock.json` are not excluded (measured).
In a pathspec `*` also matches `/`, so this works at any depth.

**Exclude them only when reading the diff, not from the commit.**

Write the change details **from the change that caused it, not from the diff.**
"`package-lock.json` changed because dependencies were updated"; the lock file's contents are not the basis.
