#!/usr/bin/env bash
# Lager et nytt offentlig app-repo i ClankerFarm etter standarden: filene i templates/app/,
# første push til main, og innstillingene via apply-repo.sh (som leser tilbake etterpå).
# Uten --yes viser skriptet bare planen.
# Bruk: scripts/new-repo.sh NAVN [--yes]
set -euo pipefail

name=${1:?Bruk: new-repo.sh NAVN [--yes]}
confirm=${2:-}
org=ClankerFarm
repo="$org/$name"
root=$(cd "$(dirname "$0")/.." && pwd)

if [[ ! "$name" =~ ^[A-Za-z0-9._-]+$ ]]; then
  echo "Ugyldig navn: $name" >&2
  exit 1
fi
if gh api "repos/$repo" --silent 2>/dev/null; then
  echo "$repo finnes allerede. Bruk apply-repo.sh for å rette innstillingene." >&2
  exit 1
fi

echo "Plan for $repo:"
echo "  - opprett offentlig repo"
echo "  - første commit på main: innholdet i templates/app/ og en README.md"
echo "  - innstillinger og ruleset med apply-repo.sh"
echo
echo "Husk: nye prosjekter skal som hovedregel være en mappe i $org/prosjekter."
echo "Eget repo bare når noe er bundet til repoet (se docs/github-standard.md)."

if [[ "$confirm" != --yes ]]; then
  echo
  echo "Ingenting er endret. Kjør med --yes for å lage repoet."
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

gh repo create "$repo" --public
gh repo clone "$repo" "$tmp/$name" -- --quiet
cd "$tmp/$name"
git checkout -q -B main
cp -R "$root/templates/app/." .
printf '# %s\n\n<!-- Hva, hvordan bygge, teste og kjøre, og hvilken formatter. -->\n' "$name" > README.md
git add -A
git commit -q -m "Start fra ClankerFarm-standarden"
git push -q -u origin main

if ! "$root/scripts/apply-repo.sh" "$repo" --yes; then
  echo
  echo "Avvikene over må rettes. Repoet er laget og malene er pushet."
fi

echo
echo "Neste steg, i første PR: fyll inn CLAUDE.md og README.md, og tilpass"
echo ".github/workflows/ci.yml og .github/dependabot.yml til språket. Malen er for Python."
echo "Var ci ikke med i rulesetet over, kjør apply-repo.sh igjen når ci har kjørt én gang."
