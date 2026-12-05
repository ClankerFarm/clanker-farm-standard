#!/usr/bin/env bash
# SessionStart-hook: legger ClankerFarm-arbeidsvanene inn som kontekst i hver økt,
# også etter /clear og komprimering. Det som skrives til stdout, leser Claude.
set -euo pipefail

printf '%s\n\n' "ClankerFarm-standarden gjelder i denne økten. Reglene under er krav, ikke forslag. Repoets egen CLAUDE.md kommer i tillegg og går foran ved konflikt."
cat "${CLAUDE_PLUGIN_ROOT:?}/arbeidsvaner.md"
