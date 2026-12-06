# CLAUDE.md

<!-- Template from ClankerFarm/clanker-farm-standard (templates/research). Fill in and delete the comments. -->

- Language: <!-- e.g. Python 3.12 -->
- Linter: <!-- e.g. `ruff check .` -->
- Tests: <!-- e.g. `pytest`, if any -->

Follow the ClankerFarm standard. The `clanker-workflow` plugin loads the working habits at the start of
every session:
https://github.com/ClankerFarm/clanker-farm-standard/blob/main/plugins/clanker-workflow/working-habits.md

In short:
- Research repo: pushing straight to `main` is fine. Ask before a deletion, a change of settings and
  publishing, and before the repo is made public.
- Never secrets or personal data in the repo, in commands or in replies. Test data is made up.
- Raw data in `data/raw/` must not be changed. Notebooks are committed without output (`nbstripout`).
- Everything that ends up on GitHub is in English: code, comments, docs, PRs, issues and `notes/`.
- Read the state back after a change.
