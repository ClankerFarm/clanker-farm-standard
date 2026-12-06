# CLAUDE.md

<!-- Template from ClankerFarm/clanker-farm-standard. Fill in and delete the comments. -->

- Language: <!-- e.g. Python 3.12 -->
- Formatter: <!-- e.g. `ruff format .` -->
- Linter: <!-- e.g. `ruff check .` -->
- Tests: <!-- e.g. `pytest` -->

Follow the ClankerFarm standard. The `clanker-workflow` plugin loads the working habits at the start of
every session:
https://github.com/ClankerFarm/clanker-farm-standard/blob/main/plugins/clanker-workflow/working-habits.md

In short:
- Ask before a push to `main`, a merge, a deletion, a change of settings and publishing.
- Commit and push only when asked to; create a branch first if you are on `main`.
- Everything that ends up on GitHub is in English: code, comments, docs, PRs, issues and `notes/`.
- Never secrets or real personal data in the repo, in commands or in replies. Test data is made up.
- Read the state back after a change.
