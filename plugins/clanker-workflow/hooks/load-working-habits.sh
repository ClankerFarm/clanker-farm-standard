#!/usr/bin/env bash
# SessionStart hook: adds the ClankerFarm working habits as context in every session,
# also after /clear and compaction. What is written to stdout, Claude reads.
set -euo pipefail

printf '%s\n\n' "The ClankerFarm standard applies in this session. The rules below are requirements, not suggestions. The repo's own CLAUDE.md comes in addition and takes precedence on conflict."
cat "${CLAUDE_PLUGIN_ROOT:?}/working-habits.md"
