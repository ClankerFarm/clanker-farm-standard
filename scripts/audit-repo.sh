#!/usr/bin/env bash
# Leser innstillingene til et repo og lister avvik fra docs/github-standard.md.
# Endrer ingenting. Avslutter med 1 hvis det finnes avvik.
# Bruk: scripts/audit-repo.sh OWNER/REPO
set -euo pipefail

repo=${1:?Bruk: audit-repo.sh OWNER/REPO}
fail=0

ok()   { printf 'OK      %s\n' "$1"; }
bad()  { printf 'AVVIK   %s (er: %s, skal: %s)\n' "$1" "$2" "$3"; fail=1; }
skip() { printf 'HOPPER  %s (%s)\n' "$1" "$2"; }
check() { if [[ "$2" == "$3" ]]; then ok "$1"; else bad "$1" "$2" "$3"; fi; }
# gh skriver feilsvaret til stdout også ved 404, så bruk utfallet, ikke `|| echo`.
try() { local d=$1 out; shift; if out=$(gh api "$@" 2>/dev/null); then echo "$out"; else echo "$d"; fi; }
exists() { gh api "repos/$repo/contents/$1" --silent 2>/dev/null; }

r=$(gh api "repos/$repo")
get() { jq -r "$1" <<<"$r"; }
visibility=$(get .visibility)
default_branch=$(get .default_branch)
echo "Repo: $repo ($visibility)"

# Repoinnstillinger
check "standardgren" "$default_branch" main
check "squash merge tillatt" "$(get .allow_squash_merge)" true
check "merge commit av" "$(get .allow_merge_commit)" false
check "rebase merge av" "$(get .allow_rebase_merge)" false
check "slett gren etter merge" "$(get .delete_branch_on_merge)" true
check "foreslå oppdatering av PR-gren" "$(get .allow_update_branch)" true
check "squash-tittel fra PR-tittel" "$(get .squash_merge_commit_title)" PR_TITLE
check "squash-tekst fra PR-beskrivelse" "$(get .squash_merge_commit_message)" PR_BODY

# Actions
w=$(gh api "repos/$repo/actions/permissions/workflow")
check "GITHUB_TOKEN kun lesing" "$(jq -r .default_workflow_permissions <<<"$w")" read
check "Actions kan ikke godkjenne PR" "$(jq -r .can_approve_pull_request_reviews <<<"$w")" false

# Dependabot
if gh api "repos/$repo/vulnerability-alerts" --silent 2>/dev/null; then
  ok "Dependabot alerts"
else
  bad "Dependabot alerts" av på
fi
check "Dependabot security updates" \
  "$(try false "repos/$repo/automated-security-fixes" --jq .enabled)" true

# Bare offentlige repoer på Free
if [[ "$visibility" == public ]]; then
  check "secret scanning" "$(get '.security_and_analysis.secret_scanning.status // "ukjent"')" enabled
  check "push protection" "$(get '.security_and_analysis.secret_scanning_push_protection.status // "ukjent"')" enabled
  check "private vulnerability reporting" \
    "$(try false "repos/$repo/private-vulnerability-reporting" --jq .enabled)" true
  # Reglene som faktisk gjelder for standardgrenen, fra alle aktive rulesets.
  rules=$(gh api "repos/$repo/rules/branches/$default_branch" --jq '[.[].type] | unique | join(",")')
  for t in deletion non_fast_forward required_linear_history pull_request required_status_checks; do
    if [[ ",$rules," == *",$t,"* ]]; then ok "ruleset: $t"; else bad "ruleset: $t" mangler aktiv; fi
  done
else
  skip "secret scanning, push protection, ruleset" "krever offentlig repo på Free"
fi

# Filer
for f in README.md .gitignore CLAUDE.md .github/dependabot.yml .github/workflows/ci.yml; do
  if exists "$f"; then ok "fil $f"; else bad "fil $f" mangler finnes; fi
done
ci_yml=$(try '' "repos/$repo/contents/.github/workflows/ci.yml" --jq .content | base64 -d 2>/dev/null || true)
if grep -q 'name: grennavn' <<<"$ci_yml"; then ok "ci sjekker grennavn"; else bad "ci sjekker grennavn" mangler finnes; fi
if [[ "$visibility" == public ]]; then
  check "lisens" "$(get 'if .license then "ja" else "nei" end')" ja
  if exists SECURITY.md || exists .github/SECURITY.md; then ok "fil SECURITY.md"; else bad "fil SECURITY.md" mangler finnes; fi
fi

exit "$fail"
