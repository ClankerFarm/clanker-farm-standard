#!/usr/bin/env bash
# Leser innstillingene til et repo og lister avvik fra docs/github-standard.md.
# Endrer ingenting. Avslutter med 1 hvis det finnes avvik, og med 2 hvis GitHub ikke kunne
# leses (nettverk, rettigheter): da er resultatet ukjent, ikke grønt.
# Bruk: scripts/audit-repo.sh OWNER/REPO
set -euo pipefail

repo=${1:?Bruk: audit-repo.sh OWNER/REPO}
root=$(cd "$(dirname "$0")/.." && pwd)
fail=0

ok()   { printf 'OK      %s\n' "$1"; }
bad()  { printf 'AVVIK   %s (er: %s, skal: %s)\n' "$1" "$2" "$3"; fail=1; }
skip() { printf 'HOPPER  %s (%s)\n' "$1" "$2"; }
check() { if [[ "$2" == "$3" ]]; then ok "$1"; else bad "$1" "$2" "$3"; fi; }
# fetch VAR STANDARD gh-api-argumenter: svaret i VAR, eller STANDARD ved 404 (finnes ikke).
# Alle andre feil stopper skriptet, så en nettfeil aldri ser ut som «av» eller «finnes ikke».
# gh skriver feilsvaret, med "status":"404", til stdout også med --jq.
fetch() {
  local var=$1 d=$2 out; shift 2
  if out=$(gh api "$@" 2>/dev/null); then printf -v "$var" '%s' "$out"; return 0; fi
  if [[ $out == *'"status":"404"'* ]]; then printf -v "$var" '%s' "$d"; return 0; fi
  printf 'FEIL    kunne ikke lese %s (ikke 404: nettverk, rettigheter eller GitHub). Kjør på nytt.\n' "$1" >&2
  exit 2
}
exists() { local x; fetch x __nei "repos/$repo/contents/$1"; [[ $x != __nei ]]; }
# Variabler som fetch setter (shellcheck ser ikke printf -v).
x='' n_releases='' twofa='' w='' rules='' methods='' env='' names='' yml='' ci=''
raw() { fetch "$1" __nei -H "Accept: application/vnd.github.raw+json" "repos/$repo/contents/$2"; }

fetch r '' "repos/$repo"
[[ -n $r ]] || { echo "FEIL    fant ikke repoet $repo" >&2; exit 2; }
get() { jq -r "$1" <<<"$r"; }
visibility=$(get .visibility)
default_branch=$(get .default_branch)
echo "Repo: $repo ($visibility)"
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
$upstream && echo "Upstream-kopi: standardgren og lisens fra upstream, merge-commit tillatt"

has_beta=false
fetch x __nei "repos/$repo/branches/beta" --jq .name
[[ $x != __nei ]] && has_beta=true
# Repoer med releaser (eller en release-workflow) er apper med brukere: strengere regler.
has_releases=false
fetch n_releases 0 "repos/$repo/releases?per_page=1" --jq length
if exists .github/workflows/release.yml || ((n_releases > 0)); then
  has_releases=true
fi

# Organisasjonen: 2FA kreves. Feltet er null for den som ikke er eier, og mangler for brukerkontoer.
fetch twofa null "orgs/${repo%%/*}" --jq '.two_factor_requirement_enabled'
if [[ "$twofa" == null ]]; then
  skip "2FA kreves i organisasjonen" "ikke en organisasjon, eller krever eierrettigheter"
else
  check "2FA kreves i organisasjonen" "$twofa" true
fi

# Repoinnstillinger
if $upstream; then
  ok "standardgren fra upstream ($default_branch)"
  check "merge commit på (upstream-kopi)" "$(get .allow_merge_commit)" true
else
  check "standardgren" "$default_branch" main
  check "merge commit av" "$(get .allow_merge_commit)" false
fi
check "squash merge tillatt" "$(get .allow_squash_merge)" true
check "rebase merge av" "$(get .allow_rebase_merge)" false
check "slett gren etter merge" "$(get .delete_branch_on_merge)" true
check "foreslå oppdatering av PR-gren" "$(get .allow_update_branch)" true
check "squash-tittel fra PR-tittel" "$(get .squash_merge_commit_title)" PR_TITLE
check "squash-tekst fra PR-beskrivelse" "$(get .squash_merge_commit_message)" PR_BODY

# Actions
fetch w '{}' "repos/$repo/actions/permissions/workflow"
check "GITHUB_TOKEN kun lesing" "$(jq -r .default_workflow_permissions <<<"$w")" read
check "Actions kan ikke godkjenne PR" "$(jq -r .can_approve_pull_request_reviews <<<"$w")" false

# Dependabot
fetch x __av "repos/$repo/vulnerability-alerts"
if [[ $x != __av ]]; then
  ok "Dependabot alerts"
else
  bad "Dependabot alerts" av på
fi
fetch x false "repos/$repo/automated-security-fixes" --jq .enabled
check "Dependabot security updates" "$x" true

# Bare offentlige repoer på Free
if [[ "$visibility" == public ]]; then
  check "secret scanning" "$(get '.security_and_analysis.secret_scanning.status // "ukjent"')" enabled
  check "push protection" "$(get '.security_and_analysis.secret_scanning_push_protection.status // "ukjent"')" enabled
  fetch x false "repos/$repo/private-vulnerability-reporting" --jq .enabled
  check "private vulnerability reporting" "$x" true
  # Reglene som faktisk gjelder for grenen, fra alle aktive rulesets. `beta` får samme regler.
  branches=("$default_branch"); $has_beta && branches+=(beta)
  for b in "${branches[@]}"; do
    label="ruleset"; [[ $b == beta ]] && label="ruleset beta"
    fetch rules '' "repos/$repo/rules/branches/$b" --jq '[.[].type] | unique | join(",")'
    want_rules=(deletion non_fast_forward pull_request required_status_checks)
    $upstream || want_rules+=(required_linear_history)
    for t in "${want_rules[@]}"; do
      if [[ ",$rules," == *",$t,"* ]]; then ok "$label: $t"; else bad "$label: $t" mangler aktiv; fi
    done
    # Merge-metodene PR-regelen tillater: bare squash, og for upstream-kopier også merge-commit.
    if [[ ",$rules," == *",pull_request,"* ]]; then
      fetch methods '' "repos/$repo/rules/branches/$b" \
        --jq '[.[] | select(.type == "pull_request") | .parameters.allowed_merge_methods[]?] | unique | join(",")'
      want_methods=squash; $upstream && want_methods=merge,squash
      check "$label: merge-metoder i PR-regelen" "${methods:-ingen}" "$want_methods"
    fi
    # Lineær historikk stopper merge-commiten som henter endringer fra upstream.
    if $upstream; then
      if [[ ",$rules," == *",required_linear_history,"* ]]; then
        bad "$label: ingen required_linear_history (upstream-kopi)" aktiv av
      else ok "$label: ingen required_linear_history (upstream-kopi)"; fi
    fi
  done
else
  skip "secret scanning, push protection, ruleset" "krever offentlig repo på Free"
fi

# Release-kanalen: bare Actions lager releaser, fra main og beta, og de kan ikke endres etterpå.
if $has_releases; then
  want="main"; $has_beta && want="beta,main"
  label="environment release: bare ${want/beta,main/main, beta}"
  fetch env '' "repos/$repo/environments/release"
  if [[ -z "$env" ]]; then
    bad "$label" mangler finnes
  else
    custom=$(jq -r '.deployment_branch_policy | "\(.custom_branch_policies // false),\(.protected_branches // false)"' <<<"$env")
    fetch names '' "repos/$repo/environments/release/deployment-branch-policies" \
      --jq '[.branch_policies[] | select((.type // "branch") == "branch") | .name] | sort | join(",")'
    if [[ "$custom" == true,false && "$names" == "$want" ]]; then ok "$label"
    else bad "$label" "${names:-ingen grenregler} (egne regler: ${custom%%,*})" "$want"; fi
  fi
  fetch x false "repos/$repo/immutable-releases" --jq .enabled
  check "immutable releases" "$x" true

  raw yml .github/workflows/release.yml
  if [[ $yml == __nei ]]; then
    bad "release.yml (kriterium 4 sjekkes i den)" mangler "finnes, når repoet har releaser"
  else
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
raw ci .github/workflows/ci.yml
if grep -q 'name: grennavn' <<<"$ci"; then ok "ci sjekker grennavn"; else bad "ci sjekker grennavn" mangler finnes; fi
# Private repoer har ikke secret scanning på Free; gitleaks i CI erstatter den.
if [[ "$visibility" != public ]]; then
  # Et steg som kjører gitleaks, ikke bare ordet (en kommentar teller ikke).
  if grep -vE '^[[:space:]]*#' <<<"$ci" | grep -qE 'gitleaks"?[[:space:]]+(git|detect|dir|protect)([[:space:]]|$)|uses:[[:space:]]*gitleaks/gitleaks-action'; then
    ok "gitleaks-jobb i ci.yml"
  else bad "gitleaks-jobb i ci.yml" mangler finnes; fi
fi
if [[ "$visibility" == public ]]; then
  check "lisens" "$(get 'if .license then "ja" else "nei" end')" ja
  if exists SECURITY.md || exists .github/SECURITY.md; then ok "fil SECURITY.md"; else bad "fil SECURITY.md" mangler finnes; fi
fi

exit "$fail"
