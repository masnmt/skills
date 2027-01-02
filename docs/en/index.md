---
layout: home

hero:
  name: masnmt/skills
  text: <span class="nowrap">Skills for</span><wbr><span class="nowrap">Claude Code</span>
  tagline: <span class="nowrap">Leave an agent in charge</span><wbr><span class="nowrap">for the long haul,</span><wbr><span class="nowrap">and still keep the "why"</span><wbr><span class="nowrap">and the "not broken"</span>

features:
  - title: Commit skill (gen-commit-message)
    details: For people who want to leave commits to Claude Code, but are stuck with messages that only say "what was done" and leave no way to trace the reasons later.
    link: /en/gen-commit-message/
    linkText: Overview
  - title: PR skill (gen-pr-message)
    details: For people who want to leave pull requests to Claude Code, but are stuck with descriptions that only list the changes and leave reviewers no way to trace the "why".
    link: /en/gen-pr-message/
    linkText: Overview
  - title: Notes skill (setup-maintainings)
    details: For people who leave long-term maintenance to an agent and have lost track of "why things are the way they are".
    link: /en/setup-maintainings/
    linkText: Overview
  - title: E2E skill (setup-e2e-cli)
    details: For people who want Claude Code to run Playwright E2E tests reliably, the same way every time.
    link: /en/setup-e2e-cli/
    linkText: Overview
  - title: HTTPS skill (setup-local-https)
    details: For people who want to open their local development environment over HTTPS, without warnings.
    link: /en/setup-local-https/
    linkText: Overview
  - title: Graph engineering skill (setup-agent-graph)
    details: For people who want to leave adding features to Claude Code, but have been hurt when researching, deciding, building, and checking ran together and the gaps showed up only afterwards.
    link: /en/setup-agent-graph/
    linkText: Overview
---

## Names

The names are hard to say, so this documentation calls them as follows.

- **Commit skill** — gen-commit-message
- **PR skill** — gen-pr-message
- **Notes skill** — setup-maintainings together with the skill it deploys into a repository to write notes
- **E2E skill** — setup-e2e-cli together with the E2E setup it generates (`e2e-cli.sh` and its assets)
- **HTTPS skill** — setup-local-https
- **Graph engineering skill** — setup-agent-graph together with the run-agent-graph it deploys into a repository

## Using them together

Install both the notes skill and the E2E skill, and the traps found when E2E fails are kept in the notes, and the notes make the next fix faster and more correct.
The longer you use them, the more the effects multiply ([Using them together](/en/guide/combine)).

If you don't yet have the Docker environment the E2E skill needs, create one with the HTTPS skill first. The E2E skill can piggyback on the compose that the HTTPS skill creates (setups for PHP sites or static files).

## Update notifications

The skills CLI has no automatic updates, so see [Getting notified of updates](/en/guide/install#getting-notified-of-updates) for how to get notified when an update is available.
