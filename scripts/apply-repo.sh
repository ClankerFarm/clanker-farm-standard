#!/usr/bin/env bash
# Setter innstillingene i docs/github-standard.md på et repo.
# Uten --yes viser skriptet bare hva det vil gjøre. Etterpå kjøres audit-repo.sh,
# slik at innstillingene leses tilbake.
# Bruk: scripts/apply-repo.sh OWNER/REPO [--yes]
set -euo pipefail

repo=${1:?Bruk: apply-repo.sh OWNER/REPO [--yes]}
confirm=${2:-}
root=$(cd "$(dirname "$0")/.." && pwd)

# fetch VAR STANDARD gh-api-argumenter: svaret i VAR, eller STANDARD ved 404 (finnes ikke).
# Alle andre feil stopper skriptet, så en nettfeil aldri ser ut som «finnes ikke»
# (da ville --yes laget et ruleset til i stedet for å oppdatere det som finnes).
# gh skriver feilsvaret, med "status":"404", til stdout også med --jq.
fetch() {
  local var=$1 d=$2 out; shift 2
  if out=$(gh api "$@" 2>/dev/null); then printf -v "$var" '%s' "$out"; return 0; fi
  if [[ $out == *'"status":"404"'* ]]; then printf -v "$var" '%s' "$d"; return 0; fi
  printf 'FEIL    kunne ikke lese %s (ikke 404: nettverk, rettigheter eller GitHub). Ingenting er endret i dette steget; kjør på nytt.\n' "$1" >&2
  exit 2
}
# Variabler som fetch setter (shellcheck ser ikke printf -v).
r='' x='' ci_runs='' n_releases='' twofa='' policies=''

fetch r '' "repos/$repo"
[[ -n $r ]] || { echo "FEIL    fant ikke repoet $repo" >&2; exit 2; }
visibility=$(jq -r .visibility <<<"$r")
default_branch=$(jq -r .default_branch <<<"$r")
# Kopier av andres prosjekt (unntaket i docs/github-standard.md): lista i rulesets/.
# Navnet slik GitHub skriver det, og uten å skille store og små bokstaver, som GitHub.
# Mangler lista, stopper skriptet: ellers ville unntaket stille falle bort.
kopier=${UPSTREAM_KOPIER:-$root/rulesets/upstream-kopier.txt}
[[ -r $kopier ]] || { echo "FEIL    fant ikke lista over upstream-kopier: $kopier" >&2; exit 2; }
full_name=$(jq -r '.full_name // empty' <<<"$r"); full_name=${full_name:-$repo}
upstream=false
if grep -vE '^[[:space:]]*(#|$)' "$kopier" | grep -qixF "$full_name"; then
  upstream=true
fi

fetch ci_runs 0 "repos/$repo/actions/workflows/ci.yml/runs?per_page=1" --jq .total_count
has_ci=false
[[ "${ci_runs:-0}" -gt 0 ]] && has_ci=true

# Rulesets brukes bare på offentlige repoer (Free); private kan svare 403 her.
ruleset_id='' beta_ruleset_id=''
if [[ "$visibility" == public ]]; then
  fetch ruleset_id '' "repos/$repo/rulesets" --jq '.[] | select(.name == "main") | .id'
  fetch beta_ruleset_id '' "repos/$repo/rulesets" --jq '.[] | select(.name == "beta") | .id'
fi

has_beta=false
fetch x __nei "repos/$repo/branches/beta" --jq .name
[[ $x != __nei ]] && has_beta=true
has_releases=false
fetch x __nei "repos/$repo/contents/.github/workflows/release.yml"
fetch n_releases 0 "repos/$repo/releases?per_page=1" --jq length
if [[ $x != __nei ]] || ((n_releases > 0)); then
  has_releases=true
fi
release_branches=(main); $has_beta && release_branches+=(beta)
fetch twofa null "orgs/${repo%%/*}" --jq '.two_factor_requirement_enabled'

echo "Plan for $repo ($visibility):"
if $upstream; then
  echo "  - upstream-kopi: squash og merge-commit tillatt, ingen krav om lineær historikk"
  echo "  - merge-innstillinger: PR-tittel/-tekst ved squash, slett gren, foreslå oppdatering"
else
  echo "  - merge-innstillinger: bare squash, PR-tittel/-tekst, slett gren, foreslå oppdatering"
fi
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
$upstream || [[ "$default_branch" == main ]] || echo "  ! standardgren er '$default_branch'. Gi den nytt navn for hånd; skriptet gjør det ikke."

if [[ "$confirm" != --yes ]]; then
  echo
  echo "Ingenting er endret. Kjør med --yes for å gjøre endringene."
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
echo "Leser tilbake:"
"$root/scripts/audit-repo.sh" "$repo"
