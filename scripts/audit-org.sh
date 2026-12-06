#!/usr/bin/env bash
# Runs audit-repo.sh on every repo in the organization that is not archived, and lists the
# deviations per repo. Changes nothing. Exits with 1 if any repo has deviations.
# Usage: scripts/audit-org.sh [ORG]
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
    printf 'FAIL    %s\n' "$repo"
    grep -v '^OK\|^Repo:' <<<"$out" | sed 's/^/          /'
  fi
done

exit "$fail"
