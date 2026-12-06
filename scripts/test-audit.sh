#!/usr/bin/env bash
# Tests audit-repo.sh and apply-repo.sh against a fake `gh` with made-up repos (A1–A4, U1).
# No network: the fake gh answers from files and logs every call.
# Usage: scripts/test-audit.sh
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"

# Fake gh: `gh api [flags] ENDPOINT`. GET answers with $FIXTURES/<endpoint>, or 404.
# Write calls (-X/--method other than GET, -f/-F/--input without --method GET) are logged as WRITE.
cat >"$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
set -uo pipefail
[[ ${1:-} == api ]] || { echo "fake gh: only 'api' is supported" >&2; exit 2; }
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
    # Ruleset: the rule types and the merge methods in the PR rule, so the tests see what is written.
    jq -r 'select(.rules) | "RULES \(.name): \([.rules[].type] | join(",")) merge=\(
      [.rules[] | select(.type == "pull_request") | .parameters.allowed_merge_methods[]] | join(","))"' \
      <<<"$body" >>"$GH_LOG"
  fi
  exit 0
fi
f="$FIXTURES/$(printf '%s' "$endpoint" | sed 's|/|__|g; s|?|_Q_|g')"
if [[ ! -f $f ]]; then echo '{"message":"Not Found","status":"404"}'; exit 1; fi
# A fixture with __NETWORK_ERROR__ pretends the connection broke: no response, exit 1.
if grep -qx __NETWORK_ERROR__ "$f"; then echo 'read: connection reset by peer' >&2; exit 1; fi
((silent)) && exit 0
if [[ -n $jqf ]]; then jq -r "$jqf" <"$f"; else cat "$f"; fi
EOF
chmod +x "$tmp/bin/gh"
export PATH="$tmp/bin:$PATH"

fail=0
fx() { # scenario endpoint [content from stdin]
  local d="$tmp/fx/$1"; mkdir -p "$d"
  cat >"$d/$(printf '%s' "$2" | sed 's|/|__|g; s|?|_Q_|g')"
}
assert() { # description condition...
  local what=$1; shift
  if "$@"; then printf 'ok    %s\n' "$what"; else printf 'FAIL  %s\n' "$what"; fail=1; fi
}
# Called through assert "$@"; shellcheck does not see that.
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

# Common to all scenarios: settings that are in order.
common() { # scenario repo visibility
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
    echo "made-up" | fx "$s" "repos/$r/contents/$f"
  done
  printf 'name: ci\njobs:\n  ci:\n    runs-on: ubuntu-latest\n    steps:\n      - name: grennavn\n' | fx "$s" "repos/$r/contents/.github/workflows/ci.yml"
}
pr_squash='{"type":"pull_request","parameters":{"allowed_merge_methods":["squash"]}}'
pr_both='{"type":"pull_request","parameters":{"allowed_merge_methods":["squash","merge"]}}'
rules_all='[{"type":"deletion"},{"type":"non_fast_forward"},{"type":"required_linear_history"},'"$pr_squash"',{"type":"required_status_checks"}]'

# A workflow file as text; ${{ }} must not be expanded.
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

# --- A1: app as before slice 3: releases and beta, but no beta ruleset, environment or immutable.
s=app-before r=Example/app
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
assert "A1 exits with 1" test "$code" -eq 1
assert "A1 ruleset beta missing" has "FAIL    ruleset beta: pull_request"
assert "A1 environment release missing" has "FAIL    environment release"
assert "A1 immutable releases off" has "FAIL    immutable releases"
assert "A1 release.yml workflow_dispatch" has "FAIL    release.yml: no workflow_dispatch"
assert "A1 release.yml unpinned action" has "FAIL    release.yml: actions pinned to full SHA"
assert "A1 release.yml persist-credentials" has "FAIL    release.yml: persist-credentials: false"
assert "A1 release.yml \${{ }} in run" has "FAIL    release.yml: no \${{ }} in run:"
assert "A1 release.yml environment" has "FAIL    release.yml: environment: release"
assert "A1 dependabot.yml required for app with releases" has "OK      file .github/dependabot.yml"

# --- A2: the same app after slices 3–4: everything in place.
s=app-after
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
assert "A2 0 deviations" test "$code" -eq 0
assert "A2 no FAIL line" hasnt "FAIL"
assert "A2 environment checked" has "OK      environment release: only main, beta"
assert "A2 2FA checked" has "OK      2FA required in the organization"

# 2FA off in the org is a deviation even when the repo is in order.
echo '{"two_factor_requirement_enabled":false}' | fx $s "orgs/Example"
run_audit $s $r
assert "2FA off is a deviation" has "FAIL    2FA required in the organization"

# Environment that allows another branch.
echo '{"two_factor_requirement_enabled":true}' | fx $s "orgs/Example"
echo '{"branch_policies":[{"name":"main","type":"branch"},{"name":"*","type":"branch"}]}' \
  | fx $s "repos/$r/environments/release/deployment-branch-policies"
run_audit $s $r
assert "environment with an extra branch is a deviation" has "FAIL    environment release: only main, beta"

# --- A3: private research repo without releases.
s=research r=Example/research-x
common $s $r private
rm "$tmp/fx/$s/repos__Example__research-x__contents__.github__dependabot.yml"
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
assert "A3 0 deviations" test "$code" -eq 0
assert "A3 skips ruleset with a message" has "SKIP    secret scanning, push protection, ruleset"
assert "A3 gitleaks job checked" has "OK      gitleaks job in ci.yml"
assert "A3 .gitignore checked" has "OK      file .gitignore"
assert "A3 no releases: no release checks" hasnt "environment release"
assert "A3 dependabot.yml not required without releases" hasnt "FAIL    file .github/dependabot.yml"
assert "A3 grennavn step checked" has "OK      ci checks branch name"

printf 'name: ci\njobs:\n  ci:\n    runs-on: ubuntu-latest\n' | fx $s "repos/$r/contents/.github/workflows/ci.yml"
run_audit $s $r
assert "A3 private without gitleaks is a deviation" has "FAIL    gitleaks job in ci.yml"
assert "A3 ci without grennavn is a deviation" has "FAIL    ci checks branch name"

printf 'name: ci\n# TODO: gitleaks\njobs:\n  ci:\n    runs-on: ubuntu-latest\n' \
  | fx $s "repos/$r/contents/.github/workflows/ci.yml"
run_audit $s $r
assert "A3 gitleaks only in a comment is a deviation" has "FAIL    gitleaks job in ci.yml"

# --- A network error gives exit 2 and no green audit (fail closed). Finding from the trial and review of PR #5.
s=app-after r=Example/app
echo __NETWORK_ERROR__ | fx $s "orgs/Example"
run_audit $s $r
assert "network error on 2FA gives exit 2" test "$code" -eq 2
assert "network error on 2FA is not skipped" hasnt "SKIP    2FA"
assert "network error says what could not be read" has "ERROR   could not read orgs/Example"
echo '{"two_factor_requirement_enabled":true}' | fx $s "orgs/Example"
echo '{"branch_policies":[{"name":"beta","type":"branch"},{"name":"main","type":"branch"}]}' \
  | fx $s "repos/$r/environments/release/deployment-branch-policies"
for e in "repos/$r/releases?per_page=1" "repos/$r/branches/beta" \
         "repos/$r/contents/.github/workflows/release.yml" "repos/$r/vulnerability-alerts"; do
  f="$tmp/fx/$s/$(printf '%s' "$e" | sed 's|/|__|g; s|?|_Q_|g')"
  cp "$f" "$f.bak"; echo __NETWORK_ERROR__ >"$f"
  run_audit $s $r
  assert "network error on $e gives exit 2" test "$code" -eq 2
  mv "$f.bak" "$f"
done
run_audit $s $r
assert "without network error again 0 deviations" test "$code" -eq 0

# Releases exist, but no release.yml: criterion 4 cannot be checked, so a deviation.
f="$tmp/fx/$s/repos__Example__app__contents__.github__workflows__release.yml"
mv "$f" "$f.bak"
run_audit $s $r
assert "releases without release.yml is a deviation" has "FAIL    release.yml"
mv "$f.bak" "$f"

# --- U1: copy of someone else's project (upstream copy): default branch master, merge commit allowed,
# no linear history. The list is read from UPSTREAM_COPIES.
export UPSTREAM_COPIES="$tmp/upstream-copies.txt"
printf '# made-up\nExample/copy\n' >"$UPSTREAM_COPIES"
s=copy r=Example/copy
common $s $r public
jq '.default_branch = "master" | .allow_merge_commit = true' "$tmp/fx/$s/repos__Example__copy" \
  >"$tmp/repo.json" && mv "$tmp/repo.json" "$tmp/fx/$s/repos__Example__copy"
rules_copy='[{"type":"deletion"},{"type":"non_fast_forward"},'"$pr_both"',{"type":"required_status_checks"}]'
echo "$rules_copy" | fx $s "repos/$r/rules/branches/master"
run_audit $s $r
assert "U1 upstream copy in order gives 0 deviations" test "$code" -eq 0
assert "U1 merge methods squash and merge accepted" has "OK      ruleset: merge methods in PR rule"

# The list is compared with the name from GitHub, case-insensitive.
printf '# made-up\nexample/COPY\n' >"$UPSTREAM_COPIES"
run_audit $s $r
assert "U1 the list accepts other letter case" test "$code" -eq 0
printf '# Example/copy is only in a comment\n' >"$UPSTREAM_COPIES"
run_audit $s $r
assert "U1 a name in a comment does not give the exception" has "FAIL    merge commit off"
printf '# made-up\nExample/copy\n' >"$UPSTREAM_COPIES"

# Ruleset that still allows only squash: a merge commit from upstream would be stopped.
echo '[{"type":"deletion"},{"type":"non_fast_forward"},'"$pr_squash"',{"type":"required_status_checks"}]' \
  | fx $s "repos/$r/rules/branches/master"
run_audit $s $r
assert "U1 only squash in the PR rule is a deviation" has "FAIL    ruleset: merge methods in PR rule (is: squash, want: merge,squash)"

# If the list is missing, the scripts stop instead of treating the repo as ordinary.
mv "$UPSTREAM_COPIES" "$UPSTREAM_COPIES.bak"
run_audit $s $r
assert "U1 audit without the list gives exit 2" test "$code" -eq 2
export FIXTURES="$tmp/fx/$s" GH_LOG="$tmp/apply-uten-liste.log"; : >"$GH_LOG"
set +e; "$root/scripts/apply-repo.sh" $r --yes >"$tmp/apply-uten-liste.out" 2>&1; code=$?; set -e
assert "U1 apply without the list gives exit 2" test "$code" -eq 2
assert "U1 apply without the list writes nothing" hasnt_write
mv "$UPSTREAM_COPIES.bak" "$UPSTREAM_COPIES"
echo "$rules_copy" | fx $s "repos/$r/rules/branches/master"
run_audit $s $r
assert "U1 says the repo is an upstream copy" has "Upstream copy:"
assert "U1 default branch from upstream accepted" has "OK      default branch from upstream (master)"
assert "U1 merge commit on accepted" has "OK      merge commit on (upstream copy)"
assert "U1 no linear history accepted" has "OK      ruleset: no required_linear_history (upstream copy)"

echo "$rules_all" | fx $s "repos/$r/rules/branches/master"
run_audit $s $r
assert "U1 linear history on an upstream copy is a deviation" has "FAIL    ruleset: no required_linear_history (upstream copy)"

jq '.allow_merge_commit = false' "$tmp/fx/$s/repos__Example__copy" >"$tmp/repo.json" \
  && mv "$tmp/repo.json" "$tmp/fx/$s/repos__Example__copy"
run_audit $s $r
assert "U1 merge commit off on an upstream copy is a deviation" has "FAIL    merge commit on (upstream copy)"

echo '[{"type":"deletion"},{"type":"non_fast_forward"},{"type":"required_status_checks"}]' \
  | fx $s "repos/$r/rules/branches/master"
run_audit $s $r
assert "U1 upstream copy without PR requirement is a deviation" has "FAIL    ruleset: pull_request"

# An ordinary repo that is not in the list does not get the exception.
jq '.default_branch = "master" | .allow_merge_commit = true' "$tmp/fx/app-after/repos__Example__app" \
  | fx vanlig "repos/Example/vanlig"
run_audit vanlig Example/vanlig
assert "U1 repo outside the list: master is a deviation" has "FAIL    default branch (is: master, want: main)"
assert "U1 repo outside the list: merge commit is a deviation" has "FAIL    merge commit off"

# apply-repo.sh on the upstream copy: merge commit on, ruleset without linear history.
echo '{"total_count":1}' | fx $s "repos/$r/actions/workflows/ci.yml/runs?per_page=1"
export FIXTURES="$tmp/fx/$s" GH_LOG="$tmp/apply-copy.log"; : >"$GH_LOG"
out="$tmp/apply-copy.out"
"$root/scripts/apply-repo.sh" $r >"$out" 2>&1
assert "U1 the apply plan names the exception" has "upstream copy: squash and merge commit allowed"
assert "U1 the apply plan does not ask to change the default branch" hasnt "default branch is 'master'"
assert "U1 apply without --yes writes nothing" hasnt_write
: >"$GH_LOG"
"$root/scripts/apply-repo.sh" $r --yes >"$out" 2>&1 || true
assert "U1 apply turns merge commit on" grep -qx "FIELD allow_merge_commit=true" "$GH_LOG"
assert "U1 apply creates a ruleset without linear history, with squash and merge" \
  grep -qx "RULES main: deletion,non_fast_forward,pull_request,required_status_checks merge=squash,merge" "$GH_LOG"
unset UPSTREAM_COPIES

# --- A4: apply-repo.sh without --yes changes nothing.
export FIXTURES="$tmp/fx/app-before" GH_LOG="$tmp/apply.log"; : >"$GH_LOG"
out="$tmp/apply.out"
"$root/scripts/apply-repo.sh" Example/app >"$out" 2>&1
assert "A4 no write calls without --yes" hasnt_write
assert "A4 says nothing was changed" has "Nothing was changed"
assert "A4 the plan names the beta ruleset" has "ruleset 'beta'"
assert "A4 the plan names environment release" has "environment 'release'"
assert "A4 the plan names immutable releases" has "immutable releases"

# With --yes: the new settings are written, and org settings are not touched.
: >"$GH_LOG"
"$root/scripts/apply-repo.sh" Example/app --yes >"$out" 2>&1 || true
# shellcheck disable=SC2329
w() { grep -qF "WRITE $1" "$GH_LOG"; }
assert "--yes creates the beta ruleset" grep -qx "BODY beta" "$GH_LOG"
assert "--yes sets environment release" w "PUT repos/Example/app/environments/release"
assert "--yes adds branch rules" w "POST repos/Example/app/environments/release/deployment-branch-policies"
assert "--yes turns on immutable releases" w "PUT repos/Example/app/immutable-releases"
assert "--yes does not change the org" bash -c "! grep -q 'WRITE .* orgs/' '$GH_LOG'"
assert "--yes turns merge commit off on an ordinary repo" grep -qx "FIELD allow_merge_commit=false" "$GH_LOG"
assert "--yes creates the main ruleset with linear history and squash only" grep -qx \
  "RULES main: deletion,non_fast_forward,required_linear_history,pull_request merge=squash" "$GH_LOG"

# Network error when rulesets are read: no write calls, not even with --yes (otherwise another ruleset).
echo __NETWORK_ERROR__ | fx app-before "repos/Example/app/rulesets"
: >"$GH_LOG"
set +e; "$root/scripts/apply-repo.sh" Example/app --yes >"$out" 2>&1; code=$?; set -e
assert "apply: network error gives exit 2" test "$code" -eq 2
assert "apply: network error gives no write calls" hasnt_write


exit "$fail"
