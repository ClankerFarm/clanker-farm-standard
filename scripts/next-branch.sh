#!/usr/bin/env bash
# Prints the next branch name by the standard: NNNN-name, where NNNN is one higher than the
# highest number among the branches on origin and all PRs (merged ones too, whose branch is deleted).
# Run in the repo the branch is to be created in. Changes nothing.
# Usage: scripts/next-branch.sh NAME      (e.g. new-menu  ->  0003-new-menu)
set -euo pipefail

name=${1:?Usage: next-branch.sh NAME}
if [[ ! "$name" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
  echo "The name may only have lowercase letters a-z, digits and single hyphens: $name" >&2
  exit 1
fi

latest=$( { git ls-remote --heads origin | sed 's|.*refs/heads/||'
           gh api "repos/{owner}/{repo}/pulls?state=all&per_page=100" --paginate --jq '.[].head.ref'
         } | grep -oE '^[0-9]{4}-' | tr -d - | sort -n | tail -1 || true)
printf '%04d-%s\n' "$(( ${latest:+10#$latest + 1} ))" "$name"
