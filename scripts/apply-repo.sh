#!/usr/bin/env bash
# Setter innstillingene i docs/github-standard.md på et repo.
# Uten --yes viser skriptet bare hva det vil gjøre. Etterpå kjøres audit-repo.sh,
# slik at innstillingene leses tilbake.
# Bruk: scripts/apply-repo.sh OWNER/REPO [--yes]
set -euo pipefail

repo=${1:?Bruk: apply-repo.sh OWNER/REPO [--yes]}
confirm=${2:-}
root=$(cd "$(dirname "$0")/.." && pwd)

r=$(gh api "repos/$repo")
visibility=$(jq -r .visibility <<<"$r")
default_branch=$(jq -r .default_branch <<<"$r")

# gh skriver feilsvaret til stdout også ved 404, så bruk utfallet, ikke `|| echo`.
try() { local out; if out=$(gh api "$@" 2>/dev/null); then echo "$out"; fi; }

ci_runs=$(try "repos/$repo/actions/workflows/ci.yml/runs?per_page=1" --jq .total_count)
has_ci=false
[[ "${ci_runs:-0}" -gt 0 ]] && has_ci=true

ruleset_id=$(try "repos/$repo/rulesets" --jq '.[] | select(.name == "main") | .id')
beta_ruleset_id=$(try "repos/$repo/rulesets" --jq '.[] | select(.name == "beta") | .id')

has_beta=false
gh api "repos/$repo/branches/beta" --silent 2>/dev/null && has_beta=true
has_releases=false
if gh api "repos/$repo/contents/.github/workflows/release.yml" --silent 2>/dev/null ||
   [[ $(try "repos/$repo/releases?per_page=1" --jq length) -gt 0 ]]; then
  has_releases=true
fi
release_branches=(main); $has_beta && release_branches+=(beta)
twofa=$(try "orgs/${repo%%/*}" --jq '.two_factor_requirement_enabled')

echo "Plan for $repo ($visibility):"
echo "  - merge-innstillinger: bare squash, PR-tittel/-tekst, slett gren, foreslå oppdatering"
echo "  - Actions: GITHUB_TOKEN kun lesing, kan ikke godkjenne PR"
echo "  - Dependabot alerts og security updates på"
if [[ "$visibility" == public ]]; then
  echo "  - secret scanning, push protection og private vulnerability reporting på"
  echo "  - ruleset 'main' $([[ -n "$ruleset_id" ]] && echo "oppdateres (id $ruleset_id)" || echo opprettes)" \
       "$($has_ci && echo "med statussjekk ci" || echo "uten statussjekk ci (workflowen har ikke kjørt)")"
  if $has_beta; then
    echo "  - ruleset 'beta' $([[ -n "$beta_ruleset_id" ]] && echo "oppdateres (id $beta_ruleset_id)" || echo opprettes), samme regler som 'main'"
  fi
else
  echo "  - hopper over secret scanning og ruleset: krever offentlig repo på Free"
fi
if $has_releases; then
  echo "  - environment 'release' som bare ${release_branches[*]} kan bruke; andre grenregler fjernes"
  echo "  - immutable releases på"
fi
[[ "$twofa" == true ]] || echo "  ! 2FA kreves ikke i organisasjonen. En eier slår det på i innstillingene," \
  "når 'orgs/${repo%%/*}/members?filter=2fa_disabled' er tom. Skriptet endrer ikke organisasjonen."
[[ "$default_branch" == main ]] || echo "  ! standardgren er '$default_branch'. Gi den nytt navn for hånd; skriptet gjør det ikke."

if [[ "$confirm" != --yes ]]; then
  echo
  echo "Ingenting er endret. Kjør med --yes for å gjøre endringene."
  exit 0
fi

gh api -X PATCH "repos/$repo" --silent \
  -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
  -F delete_branch_on_merge=true -F allow_update_branch=true \
  -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=PR_BODY

gh api -X PUT "repos/$repo/actions/permissions/workflow" --silent \
  -f default_workflow_permissions=read -F can_approve_pull_request_reviews=false

gh api -X PUT "repos/$repo/vulnerability-alerts" --silent
gh api -X PUT "repos/$repo/automated-security-fixes" --silent

if [[ "$visibility" == public ]]; then
  gh api -X PATCH "repos/$repo" --silent --input - <<'EOF'
{"security_and_analysis": {
  "secret_scanning": {"status": "enabled"},
  "secret_scanning_push_protection": {"status": "enabled"}}}
EOF
  gh api -X PUT "repos/$repo/private-vulnerability-reporting" --silent

  body=$(jq --argjson ci "$has_ci" \
    'if $ci then . else .rules |= map(select(.type != "required_status_checks")) end' \
    "$root/rulesets/main.json")
  if [[ -n "$ruleset_id" ]]; then
    gh api -X PUT "repos/$repo/rulesets/$ruleset_id" --silent --input - <<<"$body"
  else
    gh api -X POST "repos/$repo/rulesets" --silent --input - <<<"$body"
  fi
  if $has_beta; then
    beta_body=$(jq '.name = "beta" | .conditions.ref_name.include = ["refs/heads/beta"]' <<<"$body")
    if [[ -n "$beta_ruleset_id" ]]; then
      gh api -X PUT "repos/$repo/rulesets/$beta_ruleset_id" --silent --input - <<<"$beta_body"
    else
      gh api -X POST "repos/$repo/rulesets" --silent --input - <<<"$beta_body"
    fi
  fi
fi

if $has_releases; then
  gh api -X PUT "repos/$repo/environments/release" --silent --input - \
    <<<'{"deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}'
  policies=$(try "repos/$repo/environments/release/deployment-branch-policies" \
    --jq '.branch_policies[] | "\(.id) \(.type // "branch") \(.name)"')
  for b in "${release_branches[@]}"; do
    grep -q " branch $b\$" <<<"$policies" ||
      gh api -X POST "repos/$repo/environments/release/deployment-branch-policies" --silent \
        -f name="$b" -f type=branch
  done
  while read -r id type name; do
    [[ -z "$id" ]] && continue
    [[ $type == branch && " ${release_branches[*]} " == *" $name "* ]] && continue
    gh api -X DELETE "repos/$repo/environments/release/deployment-branch-policies/$id" --silent
  done <<<"$policies"
  gh api -X PUT "repos/$repo/immutable-releases" --silent
fi

echo
echo "Leser tilbake:"
"$root/scripts/audit-repo.sh" "$repo"
