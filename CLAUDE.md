# CLAUDE.md

Dette repoet er ClankerFarm sin standard: dokumentasjon, maler, skript og en Claude Code-plugin.

- Skript: bash med `set -euo pipefail`, krever `gh` og `jq`. Sjekk med `shellcheck scripts/*.sh`.
- `audit-repo.sh` skal aldri endre noe. `apply-repo.sh` skal aldri endre noe uten `--yes`.
- Endrer du en regel, oppdater både `docs/github-standard.md`, `plugins/clanker-workflow/arbeidsvaner.md` og skriptene der regelen står.
- Følg [plugins/clanker-workflow/arbeidsvaner.md](plugins/clanker-workflow/arbeidsvaner.md). Pluginens `SessionStart`-hook laster den inn i hver økt.
- Endrer du pluginen, øk `version` i `plugins/clanker-workflow/.claude-plugin/plugin.json`.
