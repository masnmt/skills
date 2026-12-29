# setup-maintainings

A skill that deploys **edit-maintainings**, a skill for writing notes about the code (`MAINTAININGS/`), into a repository.

The notes hold the "why" as circumstances of the implementation or its history, cautions against removing things, rejected
ideas, and things not yet decided. The specification stays readable from the README and the code, and is not copied into the notes.
Their main reader is an AI agent, and a guardrail tells it to read the notes before removing a setting or code, or putting it back
to its default.

edit-maintainings has the rules for writing the notes (how to choose where to write, one sentence per line, cross-references by
quoted heading, etc.) and machine checks for them (the list against the actual files, broken links and quotations, the order of
sections, etc.). Each repository adjusts it to fit, so it is not installed in the user's home; this skill deploys it into each
repository.

日本語の説明は [ドキュメント](https://masnmt.github.io/skills/setup-maintainings/) にあります。

## Installation

```sh
npx skills add masnmt/skills --skill setup-maintainings -g
```

**Add `-g` to install it in your home.** Installed in a project, `.claude/skills/setup-maintainings/` becomes tracked files of that
repository (in the layered layout, the pre-commit hook stops the commit).

## Usage

Call `/setup-maintainings` in the repository you want to deploy to. It looks at the state and does one of these.

- **First deployment**: asks for the layout, the disclosure, and the language of the notes (Japanese or English), places
  `.claude/skills/edit-maintainings/`, and goes on to fit it to the repository (the guardrail text, starting `MAINTAININGS/`, enforcing
  where the notes may be referred to)
- **Update**: if it is already deployed, places a newer version of the template in
  `.claude/skills/edit-maintainings/_version-<version>/` and takes it in by following the changelog. It never overwrites the
  repository's adjustments, and it does not translate a deployment made in Japanese
- **Overlaying the notes**: in a repository with the layered layout, overlays the notes from the notes repo on a clone or worktree that
  does not have them yet

The deployed skill's instructions are in English. Questions and reports come in the language of the conversation.

When this skill or the deployed edit-maintainings gets stuck during a run, it shows "Feedback on the skill itself" at the end of its
report and asks you to send it through the author's form. To send it somewhere else in a repository, rewrite the last line of the
deployed `.claude/skills/edit-maintainings/references/self-feedback.md`.

To receive a newer version of the template, update this skill first.

```sh
npx skills update setup-maintainings -g
```

## More

In the [notes skill section of the documentation][docs].

- [Disclosure][disclosure]: whether identifying terms may be written in the notes
- [Layouts][layouts]: the standard and the layered layout (`git mt`, hooks, how to keep it intact)
- [First deployment][deploy], [taking in updates][update], [team members and worktrees][team]
- [Writing notes][writing]: the rules and machine checks of the deployed edit-maintainings
- [Requirements][requirements]

[docs]: https://masnmt.github.io/skills/en/setup-maintainings/
[disclosure]: https://masnmt.github.io/skills/en/setup-maintainings/disclosure
[layouts]: https://masnmt.github.io/skills/en/setup-maintainings/layouts
[deploy]: https://masnmt.github.io/skills/en/setup-maintainings/deploy
[update]: https://masnmt.github.io/skills/en/setup-maintainings/update
[team]: https://masnmt.github.io/skills/en/setup-maintainings/team
[writing]: https://masnmt.github.io/skills/en/setup-maintainings/writing
[requirements]: https://masnmt.github.io/skills/en/guide/requirements
