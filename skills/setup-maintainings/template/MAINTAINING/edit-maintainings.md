# Design decisions of edit-maintainings

The design record of the skill itself (`../edit-maintainings/`).
The rules of this place (read before changing, add afterwards, never point here from files read at run time) are in
[`README.md`](README.md).

## Deployed from the template on @GENERATED_DATE@ (template version @GENERATED_VERSION@)

Deployed with the setup-maintainings skill (`/setup-maintainings`).
The layout (standard or layered) is on the first line of `../edit-maintainings/references/layout.md`.
It is chosen at deployment and does not change afterwards.
Adapting to the repository happens here, independently. Improvements to the template arrive in
`../edit-maintainings/_version-<version>/` when the same skill is called again, and are taken in by following the
`UPDATE.md` inside (they are never overwritten mechanically). The version taken in is in
`../edit-maintainings/VERSION`, and the record of taking it in is added to this section.
The original design was made in another repository on 2026-09-27.

### To adapt to this repository after deploying (delete when done)

- [ ] Add the guardrail to the guardrail file
      (section 2 of `../edit-maintainings/references/new-app-template.md`; which file depends on the layout)
- [ ] Decide where `MAINTAININGS/` goes, and start it with new-app-template.md if there is none
- [ ] Set up enforcement of the reference discipline (section 3 of new-app-template.md)
- [ ] Check that the conventions the check script assumes (references in the form `](file.md), "..."` or
      `](file.md) の「…」`, and a section for open items named "Not yet decided" or 「まだ決まっていないこと」) match how
      this repository writes. To change them, change the script and step2 / step3 together
- [ ] If `../edit-maintainings/references/layout.md` has an "After deploying" section, do it last
      (it depends on the layout; one of its steps is to delete this checklist before committing)

## Design decisions the template brings

Decisions from the original repository. When changing one, overwrite it here with the reason.

- **The main reader is an AI agent.** The rules in step2 (self-contained sections, search keys verbatim in the text,
  symptoms written alongside) come from this premise. Agents do not read straight through; they read only the sections
  that rg finds
- **Division of work with CLAUDE.md.** A skill has no effect unless it is called. Guardrails that should always apply
  ("read before removing", "refer to the notes only from CLAUDE.md") go in CLAUDE.md, and only the writer's procedure goes
  in the skill. Moving the guardrail into the skill means it does not fire at the moment it matters most: when someone who
  knows nothing is about to delete a setting
- **A test is the strongest net** (reference discipline). The skill's checks look only at what tests do not (the list,
  links, quotations, the order of sections). Do not duplicate the test
- **The layout is chosen at deployment (1.5.0).** The layered layout was added from the requirement that a public repo
  should still be able to share notes within the team. It also suits a repository that is not public but should not be
  touched (you do not want to, or cannot, add note files and commits) (added in 1.7.0).
  A repo whose notes may be in the same history as the code can stay in the standard layout.
  "Public side" in the documents of the layered layout means the original repository the notes are overlaid on; it is
  called this even when it is not public
- **The template is distributed with the setup-maintainings skill (1.6.0).** `/setup-maintainings` became the one entry for
  deploying and updating. Before that, the deployment script was run by hand and its instructions were pasted into Claude
  Code. That skill goes in the user's home (`npx skills add … -g`), and only what it deploys (this skill) goes in the
  repository
- **The end of a run reports feedback on the skill itself (1.7.0).** Friction is visible only to the run that hit it; unless
  it is said then, the next run gets stuck in the same place. It goes to the form of the template's maintainer, who decides
  whether to change the template (the skill's files are not edited along the way).
  The format is split into `references/self-feedback.md`, and SKILL.md keeps only the rule for whether to report, because
  the skill is read every time notes are written and most runs have no feedback.
  What is known to come from this repository's own changes (adapt) is left out: the template's maintainer cannot fix it.
  Anything that identifies the repository or the user is left out whatever the disclosure (feedback leaves the repository).
  Instructions alone leave behind what is hard to recognize as a proper noun, such as an absolute path or a branch name
  mixed into an error message, so the draft is checked with `references/feedback-check.sh` before it is shown.
  The check only picks things up and does not rewrite: how to mask depends on the context, and what cannot identify anyone
  when read by outsiders (`http://localhost`, etc.) may stay.
  For values that look like secrets, though, the output masks the value (1.9.0), so that it is not copied to the screen and
  the conversation once more; the line number and the name are enough to tell what to mask.
  One item is three paragraphs (where to fix / what happened / how to fix) because what happened and how to fix often do not
  fit on one line
- **The disclosure changes which words may be written in the notes (1.6.0).** In a public repository, identifying terms
  (names of customers, partners, internal projects and hosts, people, etc.) are not written in the notes either, and are
  replaced with general ones. If it is not public, the original wording is kept because it serves as a search key.
  This is a separate axis from the layout: even in the layered layout, which keeps the notes in a private repo, a public
  repository avoids identifying terms.
  The user is asked at deployment, and the deployment script's `--public` / `--private` puts the matching paragraph from
  `disclosure/` into "What not to write" in step2. It is not determined from settings such as GitHub's, because that misses
  circumstances not in the settings yet, such as "it will be made public".
  The script inserts the paragraph rather than having Claude write it, because forgetting it would lose the whole rule and
  no check would notice.
  The disclosure can change later, so it is not burned into the record of origin; it is only in that one paragraph of step2.
  Secrets (passwords, tokens, private keys) are never written, whatever the disclosure
- **The instructions are in English only, and the language of the notes is chosen at deployment (1.11.0).** The skill's
  instructions are read by an agent, so one language is enough, and two sets of the template would have to be kept in step on
  every change. The notes, however, are read by the people of the repository. So only what goes into their documents exists
  per language, in `notes-lang/`: the skeleton of `MAINTAININGS/README.md`, the guardrail text, and the rules that depend on
  the language (the form of references and the name of the section for open items).
  The deployment script inserts the chosen ones (`--notes-lang`), for the same reason as the disclosure: forgetting them
  would go unnoticed. The language is proposed from the existing CLAUDE.md and README and confirmed by the user.
  The pre-commit hooks print both languages, because the person committing sees their messages directly
- **A translation is not taken in as an update (1.11.0).** A deployment made before 1.11.0 is in Japanese and keeps working.
  Its files have been adapted, so replacing the wording would lose the adaptations, and the behavior is the same. So the
  version was raised as MINOR, not MAJOR (MAJOR stops the update procedure at every deployment)
- **Rules that change with the layout are confined to one file, `references/layout.md` (1.5.0).**
  The template holds the version for the standard layout, and deploying the layered layout replaces it with
  `layer/layout.md`. Branches such as "in the layered layout, ..." in the text would make every run read both and determine
  the layout. Leaving it to adaptation after deployment gives a different rewrite per repo, and collides with the adaptation
  on every template update.
  Three things change: which file may point to the notes, how the reference discipline is enforced, and how notes are
  committed. "Rules go in CLAUDE.md" does not depend on the layout. What to do after deploying and after updating also
  depends on it, so those are sections of layout.md, and the checklist and UPDATE.md only say "if there is such a section, do it".
  The skill placed in the inbox (`_version-<version>/`) is also in the same layout as the deployed one, so that whoever takes
  it in does not have to determine the layout. The layout is marked in two places: the first line of layout.md, and whether
  the notes layer's git dir exists, which the deployment script looks at (it is not burned into the record of origin)
- **The checklist after deployment holds only what is done before the first commit (1.8.0).**
  The checklist is inside this file, which the notes layer owns in the layered layout, so it goes into the first commit.
  "After deploying" in layout.md used to be in the order first commit → push, so either the commit still had the items, or
  deleting them after the push took another commit and push.
  So the order became add the remote → delete the checklist → first commit, and pushing and telling the team were taken out of
  the checklist and are listed in the deployment report as work left for the user.
  In the checklist, too, the item that points to that section comes last
- **Bring the notes layer up to date with its remote before writing (1.8.0).** The notes layer is a separate repo, so pulling
  the public side does not update it. When notes have been pushed from another environment, writing while behind means deciding
  from old guardrails and notes, repeating fixes the remote already has, and noticing only when `git mt push` is rejected as
  non-fast-forward (it happened in a deployed run). The procedure depends on the layout, so it is in "Before writing" in
  layout.md, and SKILL.md only says "if there is such a section, do it".
  `pull --rebase --autostash` is used so that it works with unpushed commits and uncommitted drafts.
  When fetching fails, it does not stop but reports it: not being able to write notes does more harm
- **A layer means one working tree shared by two git dirs (1.5.0).**
  It is the same technique as managing dotfiles with a bare repo. The notes are inside the working tree to keep them where an
  agent's rg finds them, and to keep "the nearest MAINTAININGS" next to the code. A nested repo (making `MAINTAININGS/` itself
  a separate repo) can hold only one subtree, so one repo could not hold the guardrail file at the root and each
  application's `MAINTAININGS/`
- **The notes layer's git dir is inside the public side's `.git/` (`.git/layers/maintainings.git`).**
  It does not appear in the working tree, so it needs no exclude, `git clean` does not delete it, and it goes away with the clone.
  Only `layer/attach.sh` knows the location, and the deployment script asks with `attach.sh --layer-dir`
  (so that when the location changes, the deployment script is not left behind, silently misjudging the layout)
- **`attach.sh` names the first branch, but only prints a note about the author (1.12.0).** Without `init.defaultBranch`, git's
  fallback is `master`; with the notes repo's default at `main`, a member's clone checked out nothing (measured). The user's
  `init.defaultBranch` comes first. The author is not copied into the notes layer's config: whether to write it there is the user's
  call, and a copy would go stale when the public side's changes. The first commit passes it on the command line instead.
  Asking the user first was tried, and the deployment stopped just before the commit they had already asked for
- **A worktree's notes layer is `.git/layers/worktrees/<name>.git` (1.5.0).** Under the worktree's git dir
  (`.git/worktrees/<name>/`), `git worktree remove` would delete it along with unpushed notes.
  The public side sees the notes as ignored, so the worktree looks clean and not even `--force` is needed (measured).
  The worktree's location is kept as an absolute path, so `attach.sh` sets `core.worktree` again every time it runs
  (after `git worktree move`, `--init` fixes it)
- **The layout is determined as a property of the repo (1.5.0).** Looking at each working tree, the deployment script would
  deploy the standard layout in a worktree without the notes layer (the public side's `info/exclude` is shared, so neither
  side would own what was placed), and with `--layer` would create an empty notes layer separate from the team's (measured).
  `attach.sh --repo-layered` answers whether the notes layer exists anywhere in the repo, and in that case the deployment script
  and `attach.sh --init` stop and point to the attach procedure.
  A member whose clone of the public side has no notes layer yet has no clue at hand, so this cannot be told
  (no trace can be left on the public side). As a procedure, members use attach, not the deployment script
- **There is one list of owned files, in `layer/attach.sh` (1.5.0).** It is in the form written to the public side's
  `info/exclude`, and the notes layer's exclude (`*` / `!*/` / `!**/MAINTAININGS/**` ...) and the `info/owned` its hook reads
  are made from it.
  In this form, a new `MAINTAININGS/` shows as untracked from the notes layer at any depth (measured)
- **The notes layer has a pre-commit hook too (1.5.0).** Negated patterns in the public side's `.gitignore`
  (`!.env.example`, `!.gitignore` in `storage/*/.gitignore`, etc.) are stronger than `*` in the notes layer's `info/exclude`
  (a `.gitignore` in the working tree beats `info/exclude`). Files tracked on the public side look untracked from the notes
  layer, and `git mt add .` takes them in (measured). Git has no setting to ignore the `.gitignore` files in the working tree,
  and excludes cannot prevent it, so the notes layer's hook stops commits of paths not in the list of owned files
  (`info/owned`). It is the counterpart of the public side's hook.
  The notes layer cannot stop them from showing in `git mt status`, so `attach.sh` prints a note
  (even with `*` in `info/exclude`, `git mt check-ignore -v --no-index` returns the line of the public side's negated pattern; measured).
  If the negated pattern is there only to bring back a file the public side already tracks, deleting that line on the public
  side makes it disappear. Git does not ignore tracked files, so it stays tracked, and the contents of the directory stay ignored
  (measured; adding the same thing anew needs `git add -f`). The note and "Committing notes" in `references/layout.md` say so
  (1.8.0). It becomes a commit on the public side, and the documentation of an imported asset may ask for that line, so the user
  is asked whether to delete it
- **Another pre-commit hook is not touched; the copy goes next to it, and it is called with one line (1.12.0).** Before that, the
  copy was not placed at all, and every deployment worked out its own way to call it. A copy placed by hand is not updated by
  `attach.sh --init`, although the note about an old copy says to run it. The line is written so that it can go into a hook the public
  side tracks: it does not have the word `maintainings`, and passes where there is no copy
- **When a hook's copy is out of date, only say so (1.5.0).** `git mt pull` does not replace the copies.
  The hook compares itself with the version in the working tree and prints a note on every commit if they differ. It does not
  replace itself: a hook that rewrites itself makes it hard for readers to see what runs. Nor does it stop (an old copy is still a net)
- **The guardrail file of the layered layout is `.claude/rules/maintainings.md` (1.5.0).**
  `CLAUDE.local.md` is meant as a personal untracked file, so for a member who has their own it would be overwritten by the notes
  layer's checkout and vice versa. In the public side's CLAUDE.md, writing the pointer already reveals the notes. Claude Code
  loads `.claude/rules/` as project instructions (confirmed from the strings in the 2.1.332 binary)
- **Notes are brought back for rg with `.rgignore` (1.5.0).** Notes excluded with `info/exclude` are no longer searched by `rg`
  from the root (measured), which breaks the premise that agents read the sections rg finds. `!MAINTAININGS/` in `.rgignore`
  brings them back (measured). It is not `.ignore`, because the public side may have its own
  (one path cannot be held by both layers). fd does not read `.rgignore` (measured), so fd does not list the notes
- **The reference discipline of the layered layout is "zero" (1.5.0).** `maintainings` (in any case) must not appear once in the
  paths or contents of files tracked on the public side. A test would hold the string it looks for, so it cannot be on the
  public side; a pre-commit hook stops it. The allowlist is empty, so it looks at the whole index, not just the changes
  (existing violations are found too).
  Every owned file has the word in its path or contents, so the hook looks only for the word and holds no list. Copying the list
  would mean keeping it in step with `attach.sh` by hand. Keep this property when adding an owned file.
  `attach.sh` also runs the same hook with `--worktree` before overlaying, and stops both on tracked owned files (a migration)
  and on existing mentions.
  The hook is a copy, not a symlink to the file in the working tree: a worktree without the notes has no such file, and a symlink
  would let everything through without looking
- **Check 8 does not determine the layout (1.5.0).** It looks at all that exist of the neighboring CLAUDE.md and
  `.claude/rules/*.md` at the repository's root. Claude Code reads both as instructions, and the name of the guardrail file
  (`maintainings.md`) is not written in the script. Giving the script the layout or the name would spread knowledge of the
  layout outside `references/layout.md`
- **Adding a team member takes one `layer/attach.sh` (1.5.0).** The deployment script calls the same one with `--init` (one
  implementation). Members are assumed not to have the deployment script, so attach.sh comes with the notes layer. It is run from
  a clone of the notes repo so that one clone gives both the script and the source of the notes
- **model / effort are not set.** The skill is called in the middle of working sessions, so switching to a model other than the
  session's invalidates the prompt cache, and the whole conversation is reread twice: on the invoking turn and on the next turn,
  back on the session's model. That costs more than the price difference.
  **Condition for going back**: if it comes to be called in short dedicated sessions, pinning pays off again
- **disable-model-invocation is not set.** It should fire the moment Claude itself decides to write a record while working
- **The description also lists everyday requests that do not name MAINTAININGS.**
  The real entry is something like "keep what we learned" or "put it in the notes"; with only the exact name, it does not fire
  when it should (skills tend to undertrigger). The examples are in English and Japanese, because the instructions being in English
  does not mean the requests are (1.11.0)
- **Write is allowed.** Creating a file for a new area and starting MAINTAININGS/ are part of the job
- **The checks use only grep, not rg.** They look only at the named directories, so there is no need to care about .gitignore, and
  they work where rg is missing
- **The check script avoids GNU extensions too.** Deployed repositories may be used on macOS. `find -printf` is missing in BSD find,
  so files are listed with a glob, and the locale is not fixed to `C.UTF-8` but set to a UTF-8 name that exists
- **Quotations are matched against "anywhere in the target file", not "in a heading".**
  Limited to headings in the original repository, live quotations of open items and of the text became false positives (measured).
  The invariant to keep is "the quoted text matches in rg at the target"
- **『』 is turned back into 「」.** By convention a quotation inside a Japanese quotation becomes 『』, so without this, live nested
  references become false positives (measured in the original repository)
- **The Japanese and English forms are both looked at, always, without determining the language (1.10.0).**
  When only the Japanese forms (`](file.md) の「…」`, 「まだ決まっていないこと」) were looked at, broken references and a wrong order of
  sections in notes written in English printed nothing at all, which could not be told from passing (measured).
  Choosing the language by a setting would cause the same for references written in the other language.
  The English form is `](file.md), "..."` because it reads naturally in an English sentence and a regular expression catches it reliably.
  For `"` inside a heading, no replacement like the Japanese 『』 was defined; the writer quotes only a part without it
  (matching is by substring, and `'` could not be told from an apostrophe)
- **A reference to its own file is matched after removing the reference itself (1.10.0).** Before that, even when the heading was
  gone, the quoted text matched the line of the reference, and a broken one was not reported (measured).
  Only link references with the same quotation are removed. If the same words also appear quoted in the prose, it still passes
  (quoting a passage of the text is allowed, so it cannot be narrowed to headings)
- **Links in the anchor form (`](file.md#...)`) are rejected as a form.** Anchors for non-ASCII headings vary between renderers, and
  when they break, neither the link check (which excludes `#`) nor the quotation check catches them. Allowing a form that cannot be
  matched leaves a hole in the net
- **The list in README is read only from the first code fence.** A `.md` in a later fence is not taken for the list
- **Checks 2 to 4 do not look inside code (1.8.0).** Link forms inside code describe the form or are examples, not references.
  They used to be picked up, and a README.md copied as is from the skeleton in new-app-template.md was reported as having a broken
  link right after it was started, because it said "write it as a link (`[<area>.md](<area>.md)`)"
  (it happened in a deployed run; the example in the skeleton was also changed to `[README.md](README.md)`).
  Only what is in code fences and code spans containing `](` are removed. Removing every span breaks the matching of references that
  quote headings with code spans ("Handling `--force`", etc.).
  Spans are paired as closed by the same number of backquotes as the opening (as in CommonMark).
  Removing them with a single regular expression takes a closing backquote for the opening of the next span and deletes real links
- **The core of condensing is "rewrite first" (1.1.0).** It comes from measurements of squashing notes in a dotfiles repository, but
  those are read straight through (the whole text enters the context during maintenance), and the motive was the cost of reading.
  Readers of MAINTAININGS `rg` by section, so the motive becomes "the poison of an old conclusion left in the present tense":
  a reader by section believes the old one without knowing the new section exists. The report of line counts
  (check 6; the threshold of 300 is a choice) triggers condensing and is not a failure
  (keep printing findings that cannot be fixed, and readers start to ignore all of them)
- **The length of CLAUDE.md is reported too (1.3.0; the threshold of 100 is a choice).** Its poison differs from that of MAINTAININGS:
  a tax loaded into the context every session, and a dilution where each rule weakens as rules are added.
  As with the line counts of MAINTAININGS, it is not a failure (for the same reason)
- **Pointers from the neighboring CLAUDE.md are matched too (1.4.0).** "The reason is in `MAINTAININGS/x.md`, "heading"" in CLAUDE.md
  is the entry for "read before removing", and when it breaks, the entry silently disappears. Not all of CLAUDE.md is looked at, only
  the form written from `MAINTAININGS/`, to lean on a form that can be matched and make the net reliable (step2 defines the form).
  It is limited to the CLAUDE.md in the parent of MAINTAININGS, because how other CLAUDE.md files would write a relative path is not
  defined. For those, the `rg -F` on a rename is the net
- **What was moved is checked by matching identifiers (1.4.0).** Whether prose is the same cannot be seen by a machine, but
  identifiers (words in backquotes) keep their spelling when moved, and dropping one removes an entry for searching. So what most needs
  protecting is what a machine can see. It is taken from the diff against HEAD so that it works even without a copy from before the move
- **What goes to CLAUDE.md is decided by "does it change what the reader (Claude) does next?" (1.2.0).**
  It pairs with the question for the README (would the specification become unclear without it?). If there is both a rule and its
  grounds, they are split: CLAUDE.md is loaded every session, so history written there is a permanent tax
- **Documents that are neither notes nor specification are not put under `MAINTAININGS/`; the user is asked where they go (1.8.0).**
  In the layered layout, a draft article describing the implementation at some point was asked to be put "somewhere in the notes", and
  the gate had no destination for it (it happened in a deployed run; that time a directory for drafts was made under `MAINTAININGS/`
  and taken out of the search with `.rgignore`).
  Notes are read as circumstances of the current implementation, so an agent reads an old description as the current one.
  A subdirectory is also outside the list check (check 1).
  **Rejected: defining a place for drafts under `MAINTAININGS/`.** It would need a new exception to "only four kinds", rules for the
  `.rgignore` shared by the team, and how the checks and the list treat it

## Rejected (decisions in the original repository)

- **Tests for the check script itself** (golden tests with inputs and expected outputs). Add them if needed once the script is stable
- **Reformatting existing files all at once** (converting to one sentence per line). It dirties the history. Fix sections as they are touched
- **One file per open item.** Managing them costs more, and numbered file names only create add/add conflicts. When it becomes
  painful, the way out is an issue tracker, not splitting files

Rejected when deciding on the layered layout (1.5.0).

- **Keeping the notes outside the working tree** (cloning the notes repo elsewhere and having Claude Code read it through
  `additionalDirectories`). An agent's rg does not find them, and neither "the nearest MAINTAININGS" nor relative links to the code work
- **A submodule.** `.gitmodules` would hold the notes repo's URL and reveal it, and cloning would fail for people without access to it
- **git-crypt** (keeping them encrypted in the same repo). File names, sizes, and history are public
- **Overlaying with overlayfs / mergerfs.** Writes go to the upper layer, so even edits to the code would land on the notes side, and
  every member would have to reproduce the same mount
- **vcsh** (an existing tool that wraps this technique). The difference is not worth one more dependency for the members
- **Existing tools that overlay a second git dir on the same working tree (compared on 2026-11-30).** None is adopted.
  The layered layout works with git alone (another git dir, `core.worktree`, `.git/info/exclude`, an alias, pre-commit hooks), and
  members can join without installing anything but git and bash. Adopting a tool would make everyone install a binary
  - **git-dupe**: almost the same mechanism (a second git dir in `.git/dupe`, hidden by its own section in `.git/info/exclude`).
    What it protects differs: it keeps your own files from being sent to the public side's remote, but has no protection against the
    notes being revealed in the public side's tracked files (a hook that stops commits on the public side). A worktree's git dir
    disappears with `git worktree remove`, the opposite of the design here, which keeps it so as not to lose unpushed notes. It is
    mainly for one person with one clone; teams go through the remote
  - **git-side**: puts a bare repository outside the project (`~/.local/share/git-side/<SHA of the first commit>/`) and does not touch
    the public side's exclude (it assumes the files are already gitignored). Push and pull are forced (local wins / remote wins), which
    does not suit notes a team writes together
  - **GitOne**: removes `.git` from the root, puts every repository in `.gitone/repositories/`, and operates through `gitone`.
    Its ownership check on push is strong, but tools that expect `.git` (editors, an agent's git operations) can no longer use plain git.
    Writing a private repository in the public side's `.gitone.yml` reveals that it exists
- **Moving from the standard to the layered layout.** The notes stay in the public history, so moving them would not hide them.
  `attach.sh` stops when the public side tracks files the notes layer owns
- **An allowlist for the pre-commit hook.** In a repo where `maintainings` legitimately appears on the public side (such as the one this
  skill is developed in), the check for the word does not pass as it is. An allowlist outside the hook's copy (as a file of the notes
  layer, etc.) could not be read in worktrees without the notes, and since the hook looks at the whole index, every commit would stop.
  Repos that need it adapt `layer/pre-commit.sh` and write the exception into it (it goes into the copy, so it works in worktrees too).
  A general mechanism can be considered when more repos have the same need
- **A cache so that pre-commit looks only at the difference from the last checked tree.** Reading every blob in the index on each commit
  can take seconds in a large repo, but keeping the cache's state is more complex than that is worth. Add it when slowness becomes a problem
- **Fixing the owner of `.claude/skills/MAINTAINING/README.md`.** Now the public side owns it if it tracks it, otherwise the notes layer
  does, and that condition stays in `attach.sh` and the deployment script. Moving the design records under the skill would remove the
  condition, but would change their place in the standard layout too
- **Resolving every pointer from the base of the guardrail file in check 8.** Resolving every `[path/]MAINTAININGS/f.md` from the base
  (its own directory for CLAUDE.md, the root for `.claude/rules/`) would remove both the passing of the path and the special case "leave it
  out if the character just before is part of a path", and `../other/MAINTAININGS/` would be matched too.
  But it adds findings in deployments of the standard layout (a change in behavior), so it was not put in 1.5.0
