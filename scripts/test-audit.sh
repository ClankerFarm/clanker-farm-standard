#!/usr/bin/env bash
# Tester audit-repo.sh og apply-repo.sh mot en falsk `gh` med oppdiktede repoer (A1–A4, U1).
# Ingen nettverk: den falske gh svarer fra filer og logger hvert kall.
# Bruk: scripts/test-audit.sh
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"

# Falsk gh: `gh api [flagg] ENDEPUNKT`. GET svarer med $FIXTURES/<endepunkt>, eller 404.
# Skrivekall (-X/--method annet enn GET, -f/-F/--input uten --method GET) logges som WRITE.
cat >"$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
set -uo pipefail
[[ ${1:-} == api ]] || { echo "falsk gh: bare 'api' støttes" >&2; exit 2; }
shift
method="" endpoint="" jqf="" silent=0 has_fields=0 input=""
while (($#)); do
  case $1 in
    -X|--method) method=$2; shift 2 ;;
    --jq|-q) jqf=$2; shift 2 ;;
    --silent) silent=1; shift ;;
    -H|--header) shift 2 ;;
    --input) has_fields=1; input=$2; shift 2 ;;
    -f|-F|--raw-field|--field) has_fields=1; echo "FIELD $2" >>"$GH_LOG"; shift 2 ;;
    -*) shift ;;
    *) endpoint=$1; shift ;;
  esac
done
[[ -z $method ]] && { ((has_fields)) && method=POST || method=GET; }
echo "$method $endpoint" >>"$GH_LOG"
if [[ $method != GET ]]; then
  echo "WRITE $method $endpoint" >>"$GH_LOG"
  if [[ $input == - ]]; then
    body=$(cat)
    echo "BODY $(jq -r '.name // empty' <<<"$body")" >>"$GH_LOG"
    # Ruleset: regeltypene og merge-metodene i PR-regelen, så testene ser hva som skrives.
    jq -r 'select(.rules) | "RULES \(.name): \([.rules[].type] | join(",")) merge=\(
      [.rules[] | select(.type == "pull_request") | .parameters.allowed_merge_methods[]] | join(","))"' \
      <<<"$body" >>"$GH_LOG"
  fi
  exit 0
fi
f="$FIXTURES/$(printf '%s' "$endpoint" | sed 's|/|__|g; s|?|_Q_|g')"
if [[ ! -f $f ]]; then echo '{"message":"Not Found","status":"404"}'; exit 1; fi
# En fixture med __NETTFEIL__ later som forbindelsen brøt: ingen svar, exit 1.
if grep -qx __NETTFEIL__ "$f"; then echo 'read: connection reset by peer' >&2; exit 1; fi
((silent)) && exit 0
if [[ -n $jqf ]]; then jq -r "$jqf" <"$f"; else cat "$f"; fi
EOF
chmod +x "$tmp/bin/gh"
export PATH="$tmp/bin:$PATH"

fail=0
fx() { # scenario endepunkt [innhold fra stdin]
  local d="$tmp/fx/$1"; mkdir -p "$d"
  cat >"$d/$(printf '%s' "$2" | sed 's|/|__|g; s|?|_Q_|g')"
}
assert() { # beskrivelse betingelse...
  local what=$1; shift
  if "$@"; then printf 'ok    %s\n' "$what"; else printf 'FEIL  %s\n' "$what"; fail=1; fi
}
# Kalles gjennom assert "$@"; shellcheck ser ikke det.
# shellcheck disable=SC2329
has() { grep -qF -- "$1" "$out"; }
# shellcheck disable=SC2329
hasnt() { ! grep -qF -- "$1" "$out"; }
# shellcheck disable=SC2329
hasnt_write() { ! grep -q '^WRITE' "$GH_LOG"; }
run_audit() { # scenario repo
  export FIXTURES="$tmp/fx/$1" GH_LOG="$tmp/$1.log"; : >"$GH_LOG"
  out="$tmp/$1.out"
  set +e; "$root/scripts/audit-repo.sh" "$2" >"$out" 2>&1; code=$?; set -e
}

# Felles for alle scenarier: innstillinger som er i orden.
common() { # scenario repo synlighet
  local s=$1 r=$2
  jq -n --arg v "$3" --arg r "$r" '{full_name:$r, visibility:$v, default_branch:"main", allow_squash_merge:true,
    allow_merge_commit:false, allow_rebase_merge:false, delete_branch_on_merge:true,
    allow_update_branch:true, squash_merge_commit_title:"PR_TITLE",
    squash_merge_commit_message:"PR_BODY", license:{key:"other"},
    security_and_analysis:{secret_scanning:{status:"enabled"},
      secret_scanning_push_protection:{status:"enabled"}}}' | fx "$s" "repos/$r"
  echo '{"default_workflow_permissions":"read","can_approve_pull_request_reviews":false}' \
    | fx "$s" "repos/$r/actions/permissions/workflow"
  echo '' | fx "$s" "repos/$r/vulnerability-alerts"
  echo '{"enabled":true}' | fx "$s" "repos/$r/automated-security-fixes"
  echo '{"enabled":true}' | fx "$s" "repos/$r/private-vulnerability-reporting"
  echo '{"two_factor_requirement_enabled":true}' | fx "$s" "orgs/${r%%/*}"
  for f in README.md .gitignore CLAUDE.md SECURITY.md .github/dependabot.yml; do
    echo "oppdiktet" | fx "$s" "repos/$r/contents/$f"
  done
  printf 'name: ci\njobs:\n  ci:\n    runs-on: ubuntu-latest\n    steps:\n      - name: grennavn\n' | fx "$s" "repos/$r/contents/.github/workflows/ci.yml"
}
pr_squash='{"type":"pull_request","parameters":{"allowed_merge_methods":["squash"]}}'
pr_both='{"type":"pull_request","parameters":{"allowed_merge_methods":["squash","merge"]}}'
rules_all='[{"type":"deletion"},{"type":"non_fast_forward"},{"type":"required_linear_history"},'"$pr_squash"',{"type":"required_status_checks"}]'

# En workflow-fil som tekst; ${{ }} skal ikke utvides.
# shellcheck disable=SC2016
good_release_yml='name: release
on:
  push:
    branches: [main, beta]
permissions: {}
jobs:
  build:
    runs-on: macos-15
    environment: release
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          persist-credentials: false
      - name: Version
        env:
          REF_NAME: ${{ github.ref_name }}
        run: |
          echo "$REF_NAME"
'

# --- A1: app som før slice 3: releaser og beta, men uten beta-ruleset, environment og immutable.
s=app-foer r=Oppdiktet/app
common $s $r public
echo "$rules_all" | fx $s "repos/$r/rules/branches/main"
echo '[{"type":"deletion"}]' | fx $s "repos/$r/rules/branches/beta"
echo '{"name":"beta"}' | fx $s "repos/$r/branches/beta"
echo '[{"id":1}]' | fx $s "repos/$r/releases?per_page=1"
echo '{"enabled":false}' | fx $s "repos/$r/immutable-releases"
fx $s "repos/$r/contents/.github/workflows/release.yml" <<'EOF'
name: release
on:
  push:
    branches: [main]
  workflow_dispatch:
jobs:
  build:
    runs-on: macos-15
    steps:
      - uses: actions/checkout@v4
      - name: Publish
        run: gh release create "v${{ github.run_number }}"
EOF
run_audit $s $r
assert "A1 avslutter med 1" test "$code" -eq 1
assert "A1 ruleset beta mangler" has "AVVIK   ruleset beta: pull_request"
assert "A1 environment release mangler" has "AVVIK   environment release"
assert "A1 immutable releases av" has "AVVIK   immutable releases"
assert "A1 release.yml workflow_dispatch" has "AVVIK   release.yml: ingen workflow_dispatch"
assert "A1 release.yml upinnet action" has "AVVIK   release.yml: actions pinnet til full SHA"
assert "A1 release.yml persist-credentials" has "AVVIK   release.yml: persist-credentials: false"
assert "A1 release.yml \${{ }} i run" has "AVVIK   release.yml: ingen \${{ }} i run:"
assert "A1 release.yml environment" has "AVVIK   release.yml: environment: release"
assert "A1 dependabot.yml kreves for app med releaser" has "OK      fil .github/dependabot.yml"

# --- A2: samme app etter slice 3–4: alt på plass.
s=app-etter
common $s $r public
echo "$rules_all" | fx $s "repos/$r/rules/branches/main"
echo "$rules_all" | fx $s "repos/$r/rules/branches/beta"
echo '{"name":"beta"}' | fx $s "repos/$r/branches/beta"
echo '[{"id":1}]' | fx $s "repos/$r/releases?per_page=1"
echo '{"enabled":true}' | fx $s "repos/$r/immutable-releases"
echo '{"deployment_branch_policy":{"protected_branches":false,"custom_branch_policies":true}}' \
  | fx $s "repos/$r/environments/release"
echo '{"branch_policies":[{"name":"beta","type":"branch"},{"name":"main","type":"branch"}]}' \
  | fx $s "repos/$r/environments/release/deployment-branch-policies"
printf '%s' "$good_release_yml" | fx $s "repos/$r/contents/.github/workflows/release.yml"
run_audit $s $r
assert "A2 0 avvik" test "$code" -eq 0
assert "A2 ingen AVVIK-linje" hasnt "AVVIK"
assert "A2 environment sjekket" has "OK      environment release: bare main, beta"
assert "A2 2FA sjekket" has "OK      2FA kreves i organisasjonen"

# 2FA av i org gir avvik også når repoet er i orden.
echo '{"two_factor_requirement_enabled":false}' | fx $s "orgs/Oppdiktet"
run_audit $s $r
assert "2FA av gir avvik" has "AVVIK   2FA kreves i organisasjonen"

# Environment som tillater en annen gren.
echo '{"two_factor_requirement_enabled":true}' | fx $s "orgs/Oppdiktet"
echo '{"branch_policies":[{"name":"main","type":"branch"},{"name":"*","type":"branch"}]}' \
  | fx $s "repos/$r/environments/release/deployment-branch-policies"
run_audit $s $r
assert "environment med ekstra gren gir avvik" has "AVVIK   environment release: bare main, beta"

# --- A3: privat forskningsrepo uten releaser.
s=forskning r=Oppdiktet/forskning-x
common $s $r private
rm "$tmp/fx/$s/repos__Oppdiktet__forskning-x__contents__.github__dependabot.yml"
fx $s "repos/$r/contents/.github/workflows/ci.yml" <<'EOF'
name: ci
jobs:
  ci:
    runs-on: ubuntu-latest
    steps:
      - name: grennavn
  gitleaks:
    runs-on: ubuntu-latest
    steps:
      - name: gitleaks
        run: "$RUNNER_TEMP/gitleaks" git --redact --no-banner .
EOF
run_audit $s $r
assert "A3 0 avvik" test "$code" -eq 0
assert "A3 hopper over ruleset med melding" has "HOPPER  secret scanning, push protection, ruleset"
assert "A3 gitleaks-jobb sjekket" has "OK      gitleaks-jobb i ci.yml"
assert "A3 .gitignore sjekket" has "OK      fil .gitignore"
assert "A3 ingen releaser: ingen release-sjekker" hasnt "environment release"
assert "A3 dependabot.yml ikke påkrevd uten releaser" hasnt "AVVIK   fil .github/dependabot.yml"
assert "A3 grennavn-steget sjekket" has "OK      ci sjekker grennavn"

printf 'name: ci\njobs:\n  ci:\n    runs-on: ubuntu-latest\n' | fx $s "repos/$r/contents/.github/workflows/ci.yml"
run_audit $s $r
assert "A3 privat uten gitleaks gir avvik" has "AVVIK   gitleaks-jobb i ci.yml"
assert "A3 ci uten grennavn gir avvik" has "AVVIK   ci sjekker grennavn"

printf 'name: ci\n# TODO: gitleaks\njobs:\n  ci:\n    runs-on: ubuntu-latest\n' \
  | fx $s "repos/$r/contents/.github/workflows/ci.yml"
run_audit $s $r
assert "A3 gitleaks bare i en kommentar gir avvik" has "AVVIK   gitleaks-jobb i ci.yml"

# --- Nettfeil gir exit 2 og ingen grønn audit (fail closed). Funn fra trial og review av PR #5.
s=app-etter r=Oppdiktet/app
echo __NETTFEIL__ | fx $s "orgs/Oppdiktet"
run_audit $s $r
assert "nettfeil på 2FA gir exit 2" test "$code" -eq 2
assert "nettfeil på 2FA hoppes ikke over" hasnt "HOPPER  2FA"
assert "nettfeil sier hva som ikke kunne leses" has "FEIL    kunne ikke lese orgs/Oppdiktet"
echo '{"two_factor_requirement_enabled":true}' | fx $s "orgs/Oppdiktet"
echo '{"branch_policies":[{"name":"beta","type":"branch"},{"name":"main","type":"branch"}]}' \
  | fx $s "repos/$r/environments/release/deployment-branch-policies"
for e in "repos/$r/releases?per_page=1" "repos/$r/branches/beta" \
         "repos/$r/contents/.github/workflows/release.yml" "repos/$r/vulnerability-alerts"; do
  f="$tmp/fx/$s/$(printf '%s' "$e" | sed 's|/|__|g; s|?|_Q_|g')"
  cp "$f" "$f.bak"; echo __NETTFEIL__ >"$f"
  run_audit $s $r
  assert "nettfeil på $e gir exit 2" test "$code" -eq 2
  mv "$f.bak" "$f"
done
run_audit $s $r
assert "uten nettfeil igjen 0 avvik" test "$code" -eq 0

# Releaser finnes, men ingen release.yml: kriterium 4 kan ikke sjekkes, så avvik.
f="$tmp/fx/$s/repos__Oppdiktet__app__contents__.github__workflows__release.yml"
mv "$f" "$f.bak"
run_audit $s $r
assert "releaser uten release.yml gir avvik" has "AVVIK   release.yml"
mv "$f.bak" "$f"

# --- U1: kopi av andres prosjekt (upstream-kopi): standardgren master, merge-commit tillatt,
# ingen lineær historikk. Lista leses fra UPSTREAM_KOPIER.
export UPSTREAM_KOPIER="$tmp/upstream-kopier.txt"
printf '# oppdiktet\nOppdiktet/kopi\n' >"$UPSTREAM_KOPIER"
s=kopi r=Oppdiktet/kopi
common $s $r public
jq '.default_branch = "master" | .allow_merge_commit = true' "$tmp/fx/$s/repos__Oppdiktet__kopi" \
  >"$tmp/repo.json" && mv "$tmp/repo.json" "$tmp/fx/$s/repos__Oppdiktet__kopi"
rules_kopi='[{"type":"deletion"},{"type":"non_fast_forward"},'"$pr_both"',{"type":"required_status_checks"}]'
echo "$rules_kopi" | fx $s "repos/$r/rules/branches/master"
run_audit $s $r
assert "U1 upstream-kopi i orden gir 0 avvik" test "$code" -eq 0
assert "U1 merge-metodene squash og merge godtas" has "OK      ruleset: merge-metoder i PR-regelen"

# Lista sammenlignes med navnet fra GitHub, uten å skille store og små bokstaver.
printf '# oppdiktet\noppdiktet/KOPI\n' >"$UPSTREAM_KOPIER"
run_audit $s $r
assert "U1 lista godtar andre store og små bokstaver" test "$code" -eq 0
printf '# Oppdiktet/kopi står bare i en kommentar\n' >"$UPSTREAM_KOPIER"
run_audit $s $r
assert "U1 navn i en kommentar gir ikke unntaket" has "AVVIK   merge commit av"
printf '# oppdiktet\nOppdiktet/kopi\n' >"$UPSTREAM_KOPIER"

# Ruleset som fortsatt bare tillater squash: merge-commit fra upstream ville blitt stoppet.
echo '[{"type":"deletion"},{"type":"non_fast_forward"},'"$pr_squash"',{"type":"required_status_checks"}]' \
  | fx $s "repos/$r/rules/branches/master"
run_audit $s $r
assert "U1 bare squash i PR-regelen gir avvik" has "AVVIK   ruleset: merge-metoder i PR-regelen (er: squash, skal: merge,squash)"

# Mangler lista, stopper skriptene i stedet for å behandle repoet som vanlig.
mv "$UPSTREAM_KOPIER" "$UPSTREAM_KOPIER.bak"
run_audit $s $r
assert "U1 audit uten liste gir exit 2" test "$code" -eq 2
export FIXTURES="$tmp/fx/$s" GH_LOG="$tmp/apply-uten-liste.log"; : >"$GH_LOG"
set +e; "$root/scripts/apply-repo.sh" $r --yes >"$tmp/apply-uten-liste.out" 2>&1; code=$?; set -e
assert "U1 apply uten liste gir exit 2" test "$code" -eq 2
assert "U1 apply uten liste skriver ingenting" hasnt_write
mv "$UPSTREAM_KOPIER.bak" "$UPSTREAM_KOPIER"
echo "$rules_kopi" | fx $s "repos/$r/rules/branches/master"
run_audit $s $r
assert "U1 sier at repoet er upstream-kopi" has "Upstream-kopi:"
assert "U1 standardgren fra upstream godtas" has "OK      standardgren fra upstream (master)"
assert "U1 merge-commit på godtas" has "OK      merge commit på (upstream-kopi)"
assert "U1 ingen lineær historikk godtas" has "OK      ruleset: ingen required_linear_history (upstream-kopi)"

echo "$rules_all" | fx $s "repos/$r/rules/branches/master"
run_audit $s $r
assert "U1 lineær historikk på upstream-kopi gir avvik" has "AVVIK   ruleset: ingen required_linear_history (upstream-kopi)"

jq '.allow_merge_commit = false' "$tmp/fx/$s/repos__Oppdiktet__kopi" >"$tmp/repo.json" \
  && mv "$tmp/repo.json" "$tmp/fx/$s/repos__Oppdiktet__kopi"
run_audit $s $r
assert "U1 merge-commit av på upstream-kopi gir avvik" has "AVVIK   merge commit på (upstream-kopi)"

echo '[{"type":"deletion"},{"type":"non_fast_forward"},{"type":"required_status_checks"}]' \
  | fx $s "repos/$r/rules/branches/master"
run_audit $s $r
assert "U1 upstream-kopi uten PR-krav gir avvik" has "AVVIK   ruleset: pull_request"

# Et vanlig repo som ikke står i lista, får ikke unntaket.
jq '.default_branch = "master" | .allow_merge_commit = true' "$tmp/fx/app-etter/repos__Oppdiktet__app" \
  | fx vanlig "repos/Oppdiktet/vanlig"
run_audit vanlig Oppdiktet/vanlig
assert "U1 repo utenfor lista: master gir avvik" has "AVVIK   standardgren (er: master, skal: main)"
assert "U1 repo utenfor lista: merge-commit gir avvik" has "AVVIK   merge commit av"

# apply-repo.sh på upstream-kopien: merge-commit på, ruleset uten lineær historikk.
echo '{"total_count":1}' | fx $s "repos/$r/actions/workflows/ci.yml/runs?per_page=1"
export FIXTURES="$tmp/fx/$s" GH_LOG="$tmp/apply-kopi.log"; : >"$GH_LOG"
out="$tmp/apply-kopi.out"
"$root/scripts/apply-repo.sh" $r >"$out" 2>&1
assert "U1 apply-planen nevner unntaket" has "upstream-kopi: squash og merge-commit tillatt"
assert "U1 apply-planen ber ikke om å bytte standardgren" hasnt "standardgren er 'master'"
assert "U1 apply uten --yes skriver ingenting" hasnt_write
: >"$GH_LOG"
"$root/scripts/apply-repo.sh" $r --yes >"$out" 2>&1 || true
assert "U1 apply setter merge-commit på" grep -qx "FIELD allow_merge_commit=true" "$GH_LOG"
assert "U1 apply lager ruleset uten lineær historikk, med squash og merge" \
  grep -qx "RULES main: deletion,non_fast_forward,pull_request,required_status_checks merge=squash,merge" "$GH_LOG"
unset UPSTREAM_KOPIER

# --- A4: apply-repo.sh uten --yes endrer ingenting.
export FIXTURES="$tmp/fx/app-foer" GH_LOG="$tmp/apply.log"; : >"$GH_LOG"
out="$tmp/apply.out"
"$root/scripts/apply-repo.sh" Oppdiktet/app >"$out" 2>&1
assert "A4 ingen skrivekall uten --yes" hasnt_write
assert "A4 sier at ingenting er endret" has "Ingenting er endret"
assert "A4 planen nevner beta-ruleset" has "ruleset 'beta'"
assert "A4 planen nevner environment release" has "environment 'release'"
assert "A4 planen nevner immutable releases" has "immutable releases"

# Med --yes: de nye innstillingene skrives, og org-innstillinger røres ikke.
: >"$GH_LOG"
"$root/scripts/apply-repo.sh" Oppdiktet/app --yes >"$out" 2>&1 || true
# shellcheck disable=SC2329
w() { grep -qF "WRITE $1" "$GH_LOG"; }
assert "--yes lager beta-ruleset" grep -qx "BODY beta" "$GH_LOG"
assert "--yes setter environment release" w "PUT repos/Oppdiktet/app/environments/release"
assert "--yes legger til grenregler" w "POST repos/Oppdiktet/app/environments/release/deployment-branch-policies"
assert "--yes slår på immutable releases" w "PUT repos/Oppdiktet/app/immutable-releases"
assert "--yes endrer ikke org" bash -c "! grep -q 'WRITE .* orgs/' '$GH_LOG'"
assert "--yes slår av merge-commit på vanlig repo" grep -qx "FIELD allow_merge_commit=false" "$GH_LOG"
assert "--yes lager main-ruleset med lineær historikk og bare squash" grep -qx \
  "RULES main: deletion,non_fast_forward,required_linear_history,pull_request merge=squash" "$GH_LOG"

# Nettfeil når rulesets leses: ingen skrivekall, heller ikke med --yes (ellers et ruleset til).
echo __NETTFEIL__ | fx app-foer "repos/Oppdiktet/app/rulesets"
: >"$GH_LOG"
set +e; "$root/scripts/apply-repo.sh" Oppdiktet/app --yes >"$out" 2>&1; code=$?; set -e
assert "apply: nettfeil gir exit 2" test "$code" -eq 2
assert "apply: nettfeil gir ingen skrivekall" hasnt_write

exit "$fail"
