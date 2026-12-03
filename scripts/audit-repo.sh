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
raw() { gh api -H "Accept: application/vnd.github.raw+json" "repos/$repo/contents/$1" 2>/dev/null; }

r=$(gh api "repos/$repo")
get() { jq -r "$1" <<<"$r"; }
visibility=$(get .visibility)
default_branch=$(get .default_branch)
echo "Repo: $repo ($visibility)"

has_beta=false
gh api "repos/$repo/branches/beta" --silent 2>/dev/null && has_beta=true
# Repoer med releaser (eller en release-workflow) er apper med brukere: strengere regler.
has_releases=false
if exists .github/workflows/release.yml || [[ $(try 0 "repos/$repo/releases?per_page=1" --jq length) -gt 0 ]]; then
  has_releases=true
fi

# Organisasjonen: 2FA kreves. Feltet er null for den som ikke er eier, og mangler for brukerkontoer.
twofa=$(try null "orgs/${repo%%/*}" --jq '.two_factor_requirement_enabled')
if [[ "$twofa" == null ]]; then
  skip "2FA kreves i organisasjonen" "ikke en organisasjon, eller krever eierrettigheter"
else
  check "2FA kreves i organisasjonen" "$twofa" true
fi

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
  # Reglene som faktisk gjelder for grenen, fra alle aktive rulesets. `beta` får samme regler.
  branches=("$default_branch"); $has_beta && branches+=(beta)
  for b in "${branches[@]}"; do
    label="ruleset"; [[ $b == beta ]] && label="ruleset beta"
    rules=$(try '' "repos/$repo/rules/branches/$b" --jq '[.[].type] | unique | join(",")')
    for t in deletion non_fast_forward required_linear_history pull_request required_status_checks; do
      if [[ ",$rules," == *",$t,"* ]]; then ok "$label: $t"; else bad "$label: $t" mangler aktiv; fi
    done
  done
else
  skip "secret scanning, push protection, ruleset" "krever offentlig repo på Free"
fi

# Release-kanalen: bare Actions lager releaser, fra main og beta, og de kan ikke endres etterpå.
if $has_releases; then
  want="main"; $has_beta && want="beta,main"
  label="environment release: bare ${want/beta,main/main, beta}"
  env=$(try '' "repos/$repo/environments/release")
  if [[ -z "$env" ]]; then
    bad "$label" mangler finnes
  else
    custom=$(jq -r '.deployment_branch_policy | "\(.custom_branch_policies // false),\(.protected_branches // false)"' <<<"$env")
    names=$(try '' "repos/$repo/environments/release/deployment-branch-policies" \
      --jq '[.branch_policies[] | select((.type // "branch") == "branch") | .name] | sort | join(",")')
    if [[ "$custom" == true,false && "$names" == "$want" ]]; then ok "$label"
    else bad "$label" "${names:-ingen grenregler} (egne regler: ${custom%%,*})" "$want"; fi
  fi
  check "immutable releases" "$(try false "repos/$repo/immutable-releases" --jq .enabled)" true

  if yml=$(raw .github/workflows/release.yml); then
    if grep -q 'workflow_dispatch' <<<"$yml"; then bad "release.yml: ingen workflow_dispatch" finnes fjernet
    else ok "release.yml: ingen workflow_dispatch"; fi
    unpinned=$(grep -E '^[[:space:]-]*uses:' <<<"$yml" | grep -vE '@[0-9a-f]{40}([[:space:]]|$)' \
      | grep -vE 'uses:[[:space:]]*\./' | sed -E 's/.*uses:[[:space:]]*//; s/[[:space:]].*//' | paste -sd, - || true)
    if [[ -z "$unpinned" ]]; then ok "release.yml: actions pinnet til full SHA"
    else bad "release.yml: actions pinnet til full SHA" "$unpinned" "@<40 tegn SHA>"; fi
    n_checkout=$(grep -cE 'uses:[[:space:]]*actions/checkout@' <<<"$yml" || true)
    n_persist=$(grep -cE 'persist-credentials:[[:space:]]*false' <<<"$yml" || true)
    check "release.yml: persist-credentials: false" "$n_persist av $n_checkout checkout" "$n_checkout av $n_checkout checkout"
    # ${{ }} rett i et run:-skript kan sette inn kode; verdier skal gå via env:.
    injected=$(awk '
      function ind(s) { match(s, /^ */); return RLENGTH }
      inrun && (/^[[:space:]]*$/ || ind($0) > runind) { if (index($0, "${{")) print NR; next }
      { inrun = 0 }
      /^[[:space:]]*(- )?run:/ {
        i = ind($0); if ($0 ~ /^[[:space:]]*- /) i += 2
        rest = $0; sub(/^[[:space:]]*(- )?run:[[:space:]]*/, "", rest)
        if (rest ~ /^[|>]/) { inrun = 1; runind = i } else if (index(rest, "${{")) print NR
      }' <<<"$yml" | paste -sd, -)
    # ${{ }} er teksten som skal stå i meldingen, ikke en variabel.
    # shellcheck disable=SC2016
    if [[ -z "$injected" ]]; then ok 'release.yml: ingen ${{ }} i run:'
    else bad 'release.yml: ingen ${{ }} i run:' "linje $injected" 'verdier via env:'; fi
    if grep -qE '^[[:space:]]+environment:[[:space:]]*release[[:space:]]*$' <<<"$yml"; then
      ok "release.yml: environment: release"
    else bad "release.yml: environment: release" mangler finnes; fi
  fi
fi

# Filer
for f in README.md .gitignore CLAUDE.md .github/workflows/ci.yml; do
  if exists "$f"; then ok "fil $f"; else bad "fil $f" mangler finnes; fi
done
# Ukentlige versjonsoppdateringer bare for apper med brukere; alerts gjelder alle (over).
if $has_releases; then
  if exists .github/dependabot.yml; then ok "fil .github/dependabot.yml"; else bad "fil .github/dependabot.yml" mangler finnes; fi
fi
# Private repoer har ikke secret scanning på Free; gitleaks i CI erstatter den.
if [[ "$visibility" != public ]]; then
  if raw .github/workflows/ci.yml | grep -q 'gitleaks'; then ok "gitleaks-jobb i ci.yml"
  else bad "gitleaks-jobb i ci.yml" mangler finnes; fi
fi
if [[ "$visibility" == public ]]; then
  check "lisens" "$(get 'if .license then "ja" else "nei" end')" ja
  if exists SECURITY.md || exists .github/SECURITY.md; then ok "fil SECURITY.md"; else bad "fil SECURITY.md" mangler finnes; fi
fi

exit "$fail"
