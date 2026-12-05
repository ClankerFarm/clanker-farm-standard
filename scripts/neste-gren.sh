#!/usr/bin/env bash
# Skriver neste grennavn etter standarden: NNNN-navn, der NNNN er én høyere enn det høyeste
# nummeret blant grenene på origin og alle PR-er (også merge-de, der grenen er slettet).
# Kjøres i repoet grenen skal lages i. Endrer ingenting.
# Bruk: scripts/neste-gren.sh NAVN      (f.eks. ny-meny  ->  0003-ny-meny)
set -euo pipefail

navn=${1:?Bruk: neste-gren.sh NAVN}
if [[ ! "$navn" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
  echo "Navnet kan bare ha små bokstaver a-z, tall og enkle bindestreker: $navn" >&2
  exit 1
fi

siste=$( { git ls-remote --heads origin | sed 's|.*refs/heads/||'
           gh api "repos/{owner}/{repo}/pulls?state=all&per_page=100" --paginate --jq '.[].head.ref'
         } | grep -oE '^[0-9]{4}-' | tr -d - | sort -n | tail -1 || true)
printf '%04d-%s\n' "$(( ${siste:+10#$siste + 1} ))" "$navn"
