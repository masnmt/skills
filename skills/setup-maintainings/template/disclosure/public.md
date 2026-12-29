**This repository is public. Do not write identifying terms in the notes either; replace them with general ones.**
Identifying terms are words that reveal circumstances outside this repository: names of customers, partners, internal
organizations and projects, and people; internal host names, URLs, account IDs, etc.
Rephrase by role (another internal project → "another repository", a partner's service name → "the integrated API").
The same applies when the notes are kept in a separate private repo.
Notes are read while working on the public side, and words seen there easily carry over into code comments, commit
messages, and PRs. Once noticed, they already stay in the public history.
When a search key such as an error message contains an identifying term, mask only that word (`<partner host>`) and copy
the rest verbatim (keep the part that matches in `rg`).
