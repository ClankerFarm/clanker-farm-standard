#!/usr/bin/env bash
# Kjører audit-repo.sh på alle repoer i organisasjonen som ikke er arkivert, og lister
# avvikene per repo. Endrer ingenting. Avslutter med 1 hvis noe repo har avvik.
# Bruk: scripts/audit-org.sh [ORG]
set -euo pipefail

org=${1:-ClankerFarm}
root=$(cd "$(dirname "$0")/.." && pwd)
fail=0

repos=$(gh api "orgs/$org/repos?per_page=100" --paginate \
  --jq '.[] | select(.archived | not) | .full_name' | sort)

for repo in $repos; do
  if out=$("$root/scripts/audit-repo.sh" "$repo" 2>&1); then
    printf 'OK      %s\n' "$repo"
  else
    fail=1
    printf 'AVVIK   %s\n' "$repo"
    grep -v '^OK\|^Repo:' <<<"$out" | sed 's/^/          /'
  fi
done

exit "$fail"
