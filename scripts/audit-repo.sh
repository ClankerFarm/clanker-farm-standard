#!/usr/bin/env bash
# Reads a repo's settings and lists deviations from docs/github-standard.md.
# Changes nothing. Exits with 1 if there are deviations, and with 2 if GitHub could not be
# read (network, permissions): then the result is unknown, not green.
# Usage: scripts/audit-repo.sh OWNER/REPO
set -euo pipefail

repo=${1:?Usage: audit-repo.sh OWNER/REPO}
root=$(cd "$(dirname "$0")/.." && pwd)
fail=0

ok()   { printf 'OK      %s\n' "$1"; }
bad()  { printf 'FAIL    %s (is: %s, want: %s)\n' "$1" "$2" "$3"; fail=1; }
skip() { printf 'SKIP    %s (%s)\n' "$1" "$2"; }
check() { if [[ "$2" == "$3" ]]; then ok "$1"; else bad "$1" "$2" "$3"; fi; }
# fetch VAR DEFAULT gh-api-arguments: the response in VAR, or DEFAULT on 404 (does not exist).
# Every other error stops the script, so a network error never looks like "off" or "does not exist".
# gh writes the error response, with "status":"404", to stdout even with --jq.
fetch() {
  local var=$1 d=$2 out; shift 2
  if out=$(gh api "$@" 2>/dev/null); then printf -v "$var" '%s' "$out"; return 0; fi
  if [[ $out == *'"status":"404"'* ]]; then printf -v "$var" '%s' "$d"; return 0; fi
  printf 'ERROR   could not read %s (not 404: network, permissions or GitHub). Run again.\n' "$1" >&2
  exit 2
}
exists() { local x; fetch x __none "repos/$repo/contents/$1"; [[ $x != __none ]]; }
# Variables that fetch sets (shellcheck does not see printf -v).
x='' n_releases='' twofa='' w='' rules='' methods='' env='' names='' yml='' ci=''
raw() { fetch "$1" __none -H "Accept: application/vnd.github.raw+json" "repos/$repo/contents/$2"; }

fetch r '' "repos/$repo"
[[ -n $r ]] || { echo "ERROR   repo not found: $repo" >&2; exit 2; }
get() { jq -r "$1" <<<"$r"; }
visibility=$(get .visibility)
default_branch=$(get .default_branch)
echo "Repo: $repo ($visibility)"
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
$upstream && echo "Upstream copy: default branch and license from upstream, merge commit allowed"

has_beta=false
fetch x __none "repos/$repo/branches/beta" --jq .name
[[ $x != __none ]] && has_beta=true
# Repos with releases (or a release workflow) are apps with users: stricter rules.
has_releases=false
fetch n_releases 0 "repos/$repo/releases?per_page=1" --jq length
if exists .github/workflows/release.yml || ((n_releases > 0)); then
  has_releases=true
fi

# The organization: 2FA required. The field is null for non-owners, and missing for user accounts.
fetch twofa null "orgs/${repo%%/*}" --jq '.two_factor_requirement_enabled'
if [[ "$twofa" == null ]]; then
  skip "2FA required in the organization" "not an organization, or needs owner rights"
else
  check "2FA required in the organization" "$twofa" true
fi

# Repo settings
if $upstream; then
  ok "default branch from upstream ($default_branch)"
  check "merge commit on (upstream copy)" "$(get .allow_merge_commit)" true
else
  check "default branch" "$default_branch" main
  check "merge commit off" "$(get .allow_merge_commit)" false
fi
check "squash merge allowed" "$(get .allow_squash_merge)" true
check "rebase merge off" "$(get .allow_rebase_merge)" false
check "delete branch after merge" "$(get .delete_branch_on_merge)" true
check "suggest updating PR branch" "$(get .allow_update_branch)" true
check "squash title from PR title" "$(get .squash_merge_commit_title)" PR_TITLE
check "squash message from PR description" "$(get .squash_merge_commit_message)" PR_BODY

# Actions
fetch w '{}' "repos/$repo/actions/permissions/workflow"
check "GITHUB_TOKEN read-only" "$(jq -r .default_workflow_permissions <<<"$w")" read
check "Actions cannot approve PRs" "$(jq -r .can_approve_pull_request_reviews <<<"$w")" false

# Dependabot
fetch x __off "repos/$repo/vulnerability-alerts"
if [[ $x != __off ]]; then
  ok "Dependabot alerts"
else
  bad "Dependabot alerts" off on
fi
fetch x false "repos/$repo/automated-security-fixes" --jq .enabled
check "Dependabot security updates" "$x" true

# Public repos on Free only
if [[ "$visibility" == public ]]; then
  check "secret scanning" "$(get '.security_and_analysis.secret_scanning.status // "unknown"')" enabled
  check "push protection" "$(get '.security_and_analysis.secret_scanning_push_protection.status // "unknown"')" enabled
  fetch x false "repos/$repo/private-vulnerability-reporting" --jq .enabled
  check "private vulnerability reporting" "$x" true
  # The rules that actually apply to the branch, from all active rulesets. `beta` gets the same rules.
  branches=("$default_branch"); $has_beta && branches+=(beta)
  for b in "${branches[@]}"; do
    label="ruleset"; [[ $b == beta ]] && label="ruleset beta"
    fetch rules '' "repos/$repo/rules/branches/$b" --jq '[.[].type] | unique | join(",")'
    want_rules=(deletion non_fast_forward pull_request required_status_checks)
    $upstream || want_rules+=(required_linear_history)
    for t in "${want_rules[@]}"; do
      if [[ ",$rules," == *",$t,"* ]]; then ok "$label: $t"; else bad "$label: $t" missing active; fi
    done
    # The merge methods the PR rule allows: squash only, and for upstream copies also merge commit.
    if [[ ",$rules," == *",pull_request,"* ]]; then
      fetch methods '' "repos/$repo/rules/branches/$b" \
        --jq '[.[] | select(.type == "pull_request") | .parameters.allowed_merge_methods[]?] | unique | join(",")'
      want_methods=squash; $upstream && want_methods=merge,squash
      check "$label: merge methods in PR rule" "${methods:-none}" "$want_methods"
    fi
    # Linear history stops the merge commit that brings in changes from upstream.
    if $upstream; then
      if [[ ",$rules," == *",required_linear_history,"* ]]; then
        bad "$label: no required_linear_history (upstream copy)" active off
      else ok "$label: no required_linear_history (upstream copy)"; fi
    fi
  done
else
  skip "secret scanning, push protection, ruleset" "needs a public repo on Free"
fi

# The release channel: only Actions makes releases, from main and beta, and they cannot be changed afterwards.
if $has_releases; then
  want="main"; $has_beta && want="beta,main"
  label="environment release: only ${want/beta,main/main, beta}"
  fetch env '' "repos/$repo/environments/release"
  if [[ -z "$env" ]]; then
    bad "$label" missing exists
  else
    custom=$(jq -r '.deployment_branch_policy | "\(.custom_branch_policies // false),\(.protected_branches // false)"' <<<"$env")
    fetch names '' "repos/$repo/environments/release/deployment-branch-policies" \
      --jq '[.branch_policies[] | select((.type // "branch") == "branch") | .name] | sort | join(",")'
    if [[ "$custom" == true,false && "$names" == "$want" ]]; then ok "$label"
    else bad "$label" "${names:-no branch rules} (custom rules: ${custom%%,*})" "$want"; fi
  fi
  fetch x false "repos/$repo/immutable-releases" --jq .enabled
  check "immutable releases" "$x" true

  raw yml .github/workflows/release.yml
  if [[ $yml == __none ]]; then
    bad "release.yml (criterion 4 is checked in it)" missing "exists, when the repo has releases"
  else
    if grep -q 'workflow_dispatch' <<<"$yml"; then bad "release.yml: no workflow_dispatch" exists removed
    else ok "release.yml: no workflow_dispatch"; fi
    unpinned=$(grep -E '^[[:space:]-]*uses:' <<<"$yml" | grep -vE '@[0-9a-f]{40}([[:space:]]|$)' \
      | grep -vE 'uses:[[:space:]]*\./' | sed -E 's/.*uses:[[:space:]]*//; s/[[:space:]].*//' | paste -sd, - || true)
    if [[ -z "$unpinned" ]]; then ok "release.yml: actions pinned to full SHA"
    else bad "release.yml: actions pinned to full SHA" "$unpinned" "@<40-char SHA>"; fi
    n_checkout=$(grep -cE 'uses:[[:space:]]*actions/checkout@' <<<"$yml" || true)
    n_persist=$(grep -cE 'persist-credentials:[[:space:]]*false' <<<"$yml" || true)
    check "release.yml: persist-credentials: false" "$n_persist of $n_checkout checkout" "$n_checkout of $n_checkout checkout"
    # ${{ }} directly in a run: script can inject code; values go through env:.
    injected=$(awk '
      function ind(s) { match(s, /^ */); return RLENGTH }
      inrun && (/^[[:space:]]*$/ || ind($0) > runind) { if (index($0, "${{")) print NR; next }
      { inrun = 0 }
      /^[[:space:]]*(- )?run:/ {
        i = ind($0); if ($0 ~ /^[[:space:]]*- /) i += 2
        rest = $0; sub(/^[[:space:]]*(- )?run:[[:space:]]*/, "", rest)
        if (rest ~ /^[|>]/) { inrun = 1; runind = i } else if (index(rest, "${{")) print NR
      }' <<<"$yml" | paste -sd, -)
    # ${{ }} is the text for the message, not a variable.
    # shellcheck disable=SC2016
    if [[ -z "$injected" ]]; then ok 'release.yml: no ${{ }} in run:'
    else bad 'release.yml: no ${{ }} in run:' "line $injected" 'values via env:'; fi
    if grep -qE '^[[:space:]]+environment:[[:space:]]*release[[:space:]]*$' <<<"$yml"; then
      ok "release.yml: environment: release"
    else bad "release.yml: environment: release" missing exists; fi
  fi
fi

# Files
for f in README.md .gitignore CLAUDE.md .github/workflows/ci.yml; do
  if exists "$f"; then ok "file $f"; else bad "file $f" missing exists; fi
done
# Weekly version updates only for apps with users; alerts apply to all (above).
if $has_releases; then
  if exists .github/dependabot.yml; then ok "file .github/dependabot.yml"; else bad "file .github/dependabot.yml" missing exists; fi
fi
raw ci .github/workflows/ci.yml
if grep -q 'name: grennavn' <<<"$ci"; then ok "ci checks branch name"; else bad "ci checks branch name" missing exists; fi
# Private repos do not have secret scanning on Free; gitleaks in CI replaces it.
if [[ "$visibility" != public ]]; then
  # A step that runs gitleaks, not just the word (a comment does not count).
  if grep -qE 'gitleaks"?[[:space:]]+(git|detect|dir|protect)([[:space:]]|$)|uses:[[:space:]]*gitleaks/gitleaks-action' < <(grep -vE '^[[:space:]]*#' <<<"$ci"); then
    ok "gitleaks job in ci.yml"
  else bad "gitleaks job in ci.yml" missing exists; fi
fi
if [[ "$visibility" == public ]]; then
  check "license" "$(get 'if .license then "yes" else "no" end')" yes
  if exists SECURITY.md || exists .github/SECURITY.md; then ok "file SECURITY.md"; else bad "file SECURITY.md" missing exists; fi
fi

exit "$fail"
