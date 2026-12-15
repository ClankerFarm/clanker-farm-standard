#!/usr/bin/env bash
# Sets the settings in docs/github-standard.md on a repo.
# Without --yes the script only shows what it would do. Afterwards audit-repo.sh runs,
# so the settings are read back.
# Usage: scripts/apply-repo.sh OWNER/REPO [--yes]
set -euo pipefail

repo=${1:?Usage: apply-repo.sh OWNER/REPO [--yes]}
confirm=${2:-}
root=$(cd "$(dirname "$0")/.." && pwd)

# fetch VAR DEFAULT gh-api-arguments: the response in VAR, or DEFAULT on 404 (does not exist).
# Every other error stops the script, so a network error never looks like "does not exist"
# (then --yes would create another ruleset instead of updating the existing one).
# gh writes the error response, with "status":"404", to stdout even with --jq.
fetch() {
  local var=$1 d=$2 out; shift 2
  if out=$(gh api "$@" 2>/dev/null); then printf -v "$var" '%s' "$out"; return 0; fi
  if [[ $out == *'"status":"404"'* ]]; then printf -v "$var" '%s' "$d"; return 0; fi
  printf 'ERROR   could not read %s (not 404: network, permissions or GitHub). Nothing was changed in this step; run again.\n' "$1" >&2
  exit 2
}
# Variables that fetch sets (shellcheck does not see printf -v).
r='' x='' ci_runs='' n_releases='' twofa='' policies=''

fetch r '' "repos/$repo"
[[ -n $r ]] || { echo "ERROR   repo not found: $repo" >&2; exit 2; }
visibility=$(jq -r .visibility <<<"$r")
default_branch=$(jq -r .default_branch <<<"$r")
# Copies of someone else's project (the exception in docs/github-standard.md): the list in rulesets/.
# The name as GitHub writes it, and case-insensitive, like GitHub.
# If the list is missing, the script stops: otherwise the exception would silently drop out.
copies=${UPSTREAM_COPIES:-$root/rulesets/upstream-copies.txt}
[[ -r $copies ]] || { echo "ERROR   list of upstream copies not found: $copies" >&2; exit 2; }
full_name=$(jq -r '.full_name // empty' <<<"$r"); full_name=${full_name:-$repo}
upstream=false
if grep -qixF "$full_name" < <(grep -vE '^[[:space:]]*(#|$)' "$copies"); then
  upstream=true
fi

fetch ci_runs 0 "repos/$repo/actions/workflows/ci.yml/runs?per_page=1" --jq .total_count
has_ci=false
[[ "${ci_runs:-0}" -gt 0 ]] && has_ci=true

# Rulesets are only used on public repos (Free); private ones may answer 403 here.
ruleset_id='' beta_ruleset_id=''
if [[ "$visibility" == public ]]; then
  fetch ruleset_id '' "repos/$repo/rulesets" --jq '.[] | select(.name == "main") | .id'
  fetch beta_ruleset_id '' "repos/$repo/rulesets" --jq '.[] | select(.name == "beta") | .id'
fi

has_beta=false
fetch x __none "repos/$repo/branches/beta" --jq .name
[[ $x != __none ]] && has_beta=true
has_releases=false
fetch x __none "repos/$repo/contents/.github/workflows/release.yml"
fetch n_releases 0 "repos/$repo/releases?per_page=1" --jq length
if [[ $x != __none ]] || ((n_releases > 0)); then
  has_releases=true
fi
release_branches=(main); $has_beta && release_branches+=(beta)
fetch twofa null "orgs/${repo%%/*}" --jq '.two_factor_requirement_enabled'

echo "Plan for $repo ($visibility):"
if $upstream; then
  echo "  - upstream copy: squash and merge commit allowed, no linear history required"
  echo "  - merge settings: PR title/description on squash, delete branch, suggest updating"
else
  echo "  - merge settings: squash only, PR title/description, delete branch, suggest updating"
fi
echo "  - Actions: GITHUB_TOKEN read-only, cannot approve PRs"
echo "  - Dependabot alerts and security updates on"
if [[ "$visibility" == public ]]; then
  echo "  - secret scanning, push protection and private vulnerability reporting on"
  echo "  - ruleset 'main' $([[ -n "$ruleset_id" ]] && echo "updated (id $ruleset_id)" || echo created)" \
       "$($has_ci && echo "with status check ci" || echo "without status check ci (the workflow has not run)")"
  if $has_beta; then
    echo "  - ruleset 'beta' $([[ -n "$beta_ruleset_id" ]] && echo "updated (id $beta_ruleset_id)" || echo created), same rules as 'main'"
  fi
else
  echo "  - skips secret scanning and ruleset: needs a public repo on Free"
fi
if $has_releases; then
  echo "  - environment 'release' that only ${release_branches[*]} can use; other branch rules removed"
  echo "  - immutable releases on"
fi
[[ "$twofa" == true ]] || echo "  ! 2FA is not required in the organization. An owner turns it on in the settings," \
  "when 'orgs/${repo%%/*}/members?filter=2fa_disabled' is empty. The script does not change the organization."
$upstream || [[ "$default_branch" == main ]] || echo "  ! default branch is '$default_branch'. Rename it by hand; the script does not."

if [[ "$confirm" != --yes ]]; then
  echo
  echo "Nothing was changed. Run with --yes to make the changes."
  exit 0
fi

gh api -X PATCH "repos/$repo" --silent \
  -F allow_squash_merge=true -F allow_merge_commit="$upstream" -F allow_rebase_merge=false \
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

  body=$(jq --argjson ci "$has_ci" --argjson up "$upstream" '
    (if $ci then . else .rules |= map(select(.type != "required_status_checks")) end)
    | if $up then
        .rules |= (map(select(.type != "required_linear_history"))
          | map(if .type == "pull_request"
                then .parameters.allowed_merge_methods = ["squash", "merge"] else . end))
      else . end' "$root/rulesets/main.json")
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
  fetch policies '' "repos/$repo/environments/release/deployment-branch-policies" \
    --jq '.branch_policies[] | "\(.id) \(.type // "branch") \(.name)"'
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
echo "Reading back:"
"$root/scripts/audit-repo.sh" "$repo"
