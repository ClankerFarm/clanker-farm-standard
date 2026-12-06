#!/usr/bin/env bash
# Creates a new public app repo in ClankerFarm by the standard: the files in templates/app/,
# the first push to main, and the settings via apply-repo.sh (which reads them back afterwards).
# Without --yes the script only shows the plan.
# Usage: scripts/new-repo.sh NAME [--yes]
set -euo pipefail

name=${1:?Usage: new-repo.sh NAME [--yes]}
confirm=${2:-}
org=ClankerFarm
repo="$org/$name"
root=$(cd "$(dirname "$0")/.." && pwd)

if [[ ! "$name" =~ ^[A-Za-z0-9._-]+$ ]]; then
  echo "Invalid name: $name" >&2
  exit 1
fi
if gh api "repos/$repo" --silent 2>/dev/null; then
  echo "$repo already exists. Use apply-repo.sh to fix its settings." >&2
  exit 1
fi

echo "Plan for $repo:"
echo "  - create a public repo"
echo "  - first commit on main: the contents of templates/app/ and a README.md"
echo "  - settings and ruleset with apply-repo.sh"
echo
echo "Remember: new projects should, as a rule, be a folder in $org/prosjekter."
echo "A repo of its own only when something is bound to the repo (see docs/github-standard.md)."

if [[ "$confirm" != --yes ]]; then
  echo
  echo "Nothing was changed. Run with --yes to create the repo."
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

gh repo create "$repo" --public
gh repo clone "$repo" "$tmp/$name" -- --quiet
cd "$tmp/$name"
git checkout -q -B main
cp -R "$root/templates/app/." .
printf '# %s\n\n<!-- What it is, how to build, test and run it, and which formatter. -->\n' "$name" > README.md
git add -A
git commit -q -m "Start from the ClankerFarm standard"
git push -q -u origin main

if ! "$root/scripts/apply-repo.sh" "$repo" --yes; then
  echo
  echo "The deviations above must be fixed. The repo is created and the templates are pushed."
fi

echo
echo "Next step, in the first PR: fill in CLAUDE.md and README.md, and adapt"
echo ".github/workflows/ci.yml and .github/dependabot.yml to the language. The template is for Python."
echo "If ci was not in the ruleset above, run apply-repo.sh again once ci has run once."
