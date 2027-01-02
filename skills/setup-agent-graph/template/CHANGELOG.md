# Changelog of the run-agent-graph template

The reader is Claude Code taking in an update in a deployed repository (the procedure is in [`UPDATE.md`](UPDATE.md)).

Every deployed repository may have its own changes, so a diff between old and new files cannot tell "changes upstream" from "changes
specific to the repository". **This record is the only grounds for telling them apart.** A section says which file changed, what changed,
and how to apply it.

Entries up to 1.1.0 are in Japanese: only deployments made in Japanese need them.

## How versions are numbered

The semver in `run-agent-graph/VERSION`. When the template changes, raise VERSION and add a section here (newest on top).

- **MAJOR** ... applying this record is not enough to take it in
- **MINOR** ... added files, changed procedures or rules. Can be taken in by following this record
- **PATCH** ... fixed typos and wording. The behavior does not change

## 1.2.0 (2027-01-02)

The instructions are now in English, and questions and reports are written in the conversation language. A large feature can be split into
parts and taken in turn, and work that stopped midway can be picked up task by task.

**Do not take in the translation.** A deployment made before this version is in Japanese, and it keeps working as it is. Apply only the
items below, writing what you add in Japanese. Only if the user asks for English, replace the files with the new ones and redo what
`ADAPTATIONS.md` lists.

If there is a `.agent-work/setup.md`, it was written without the languages the repository uses. Look them up (code comments, test names,
documents, notes, commit messages) and add them to it, or `integrator` stops at the last stage for want of them.

- `workflow-map` ... a new section "Language" at the top: reports in the report language the orchestrator gives, what stays in the
  repository in the repository's own language, and a table of the Japanese words. A Japanese copy needs the first two rules but not the table
- `workflow-map` ... procedure that only the orchestrator carries out was removed, because every role loads the map and
  `orchestrator.md` has the same rules. A Japanese copy may stay as it is, except for one line that differs: delete the item in
  「差し戻し」 on what to redo after a fix. The rule in `orchestrator.md` (「やり直し」) is the wider one
- `workflow-map` "Notes" (「覚書」) ... the notes may live in a separate git repository laid over the same working tree. Added one item
- `run-agent-graph/SKILL.md` "Before starting" (「始める前」) ... looks for `.agent-work/` first, so that calling it without a request offers to go on with a
  feature that is not finished. Replace the whole list
- `run-agent-graph/SKILL.md` ... a paragraph on the conversation language near the top, and "Feedback on the skill itself" at the end. The
  paragraph on the starting file for notes now points to `references/notes-template/`
- `run-agent-graph/references/orchestrator.md` ... a new section "Language"; "What to pass when launching" (「起動するときに渡すもの」) has the
  report language, and passes where `questions.md`, `checks.md`, and the new `changes.diff` are instead of their content; "When a report
  arrives" (「報告を受け取ったら」) continues the same agent for a small point; "Order" (「進める順番」) says which roles may run at the same
  time; "Records" (「記録」) names the exclude file with `git rev-parse --git-path info/exclude` (`.git/info/exclude` does not exist in
  a worktree) and adds `changes.diff`, the report language in `status.md`, and the date and commit in `setup.md`
- `run-agent-graph/references/snapshot.sh` ... new; copy it. It prints an id for the working tree as it is, new files included. `orchestrator.md`
  has a new section "Snapshots", and uses it where it said "git diff" and hashes: `git diff` does not show new files, and it took the user's own
  uncommitted changes for those of a role. Replace those items in 「報告を受け取ったら」「合否の決め方」「記録」 too, and the one on hashes in
  `agents/integrator.md`. `changes.diff` is made from snapshots, once after `implementer` and again after `verifier`
- `run-agent-graph/references/orchestrator.md` ... new sections, which can be added as they are:
  - "Before implementation" ... asks the user to commit or stash changes that are not from this feature
  - "Committing in place of `integrator`" ... what the orchestrator does when the skill for committing needs the user's OK. `agents/integrator.md`
    has the conclusion "ready to commit" (「コミット待ち」) for it, and "Go on when" of integration asks for the ids of the commits
  - "Splitting a large feature" ... when to look at it, what to propose, and how to go on with the parts. The measure is in `workflow-map`
    "Splitting a feature", and `agents/designer.md` looks at it after design and has "Proposal to split" in its report. "Go on when" of research
    asks for the result of looking at it
  - "Going on from "partly done"" ... launching `implementer` again for the tasks that are left
- `run-agent-graph/references/orchestrator.md` "Records" (「記録」) ... `status.md` has the user's request word for word, the state of each task, the ids of the snapshots, and the parts
  of a split feature, and is written each time something changes. `agents/implementer.md` writes its report before the first task and after each one, and says what is left
- `run-agent-graph/references/` ... `self-feedback.md` and `feedback-check.sh` are new; copy them. The starting file for notes moved to
  `notes-template/ja.md` and `en.md`; copy the directory and delete the old file, which has the same content as `ja.md`
- `agents/*.md` `description` ... shortened, and says that only run-agent-graph launches the role. The old ones were loaded into every session
  of the repository and read as if the roles were for general use
- `agents/designer.md` and `agents/spec-security.md` ... `tools` has `Edit`, so that a report can be revised without writing all of it again
- `agents/implementer.md` "What you receive" (「受け取るもの」) ... has the languages and the place for notes from preparation.
  `agents/spec-researcher.md` has the results of preparation
- `agents/impact-researcher.md` "What you receive" (「受け取るもの」) and `agents/verifier.md` preparation item 9 ... the place for notes is looked
  for in CLAUDE.md, `.claude/rules/`, skills for writing notes, and folders of markdown files, without naming a particular directory
- `agents/verifier.md` ... preparation items 3 (use the command for E2E that CLAUDE.md or a document names) and 10 (notes in a separate
  repository, and where they may be mentioned) have more to check. A new item 14 asks for the languages the repository uses, and the old 14
  became 15. The report has a section for the languages
- `agents/integrator.md` ... makes the proposal for the commits by the rules of the skill for committing. It receives the languages and the rules for notes, and has one more item under "Way of working" (「進め方」) on notes
  in a separate repository

## 1.1.0

軽い流れを1回通して見つかった点を直した。どれも、ここにある文を展開先の同じ場所へ写す。

- `workflow-map`「報告の書き方」: 変更前からある「中」「低」の問題は統合を止めず、「残った課題」に載せる。まだ直っていない「重大」「高」の問題は、コミット、覚書、説明文には概要だけを書く。この2段落を足した
- `workflow-map`「差し戻し」: 人が直すか見送るかを決める「中」「低」を、今回の変更が原因のものに限った
- `run-agent-graph/references/orchestrator.md`「進める順番」の検証の行: 同じく、今回の変更が原因のものに限った
- `run-agent-graph/references/orchestrator.md`「合否の決め方」: 検査の記録にコマンドそのものと終了コードの意味を書く。通った検査をやり直すのは、その検査が見るファイルが変わったときだけにした
- `agents/integrator.md`: 始めない条件の「中」「低」を、今回の変更が原因のものに限った。コミットのスキルが人のOKを必要とするときは、案までを作り、呼び出し元がコミットする(「進め方」と「完了条件」)
- `agents/verifier.md`「進め方」: 合格条件の番号をテストのファイルに書かず、報告で対応させる

## 1.0.0

最初の版。11役の定義、全体図、`run-agent-graph`。
