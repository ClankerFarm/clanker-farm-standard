# CLAUDE.md

This repo is ClankerFarm's standard: documentation, templates, scripts and a Claude Code plugin.

- Scripts: bash with `set -euo pipefail`, need `gh` and `jq`. Check with `shellcheck scripts/*.sh`.
- `audit-repo.sh` must never change anything. `apply-repo.sh` must never change anything without `--yes`.
- If you change a rule, update `docs/github-standard.md`, `plugins/clanker-workflow/working-habits.md` and the scripts where the rule appears.
- Follow [plugins/clanker-workflow/working-habits.md](plugins/clanker-workflow/working-habits.md). The plugin's `SessionStart` hook loads it into every session.
- If you change the plugin, bump `version` in `plugins/clanker-workflow/.claude-plugin/plugin.json`.
