#!/usr/bin/env bash
# Kjører sperre-hooken i clanker-workflow mot kommandoer som skal stoppes og tillates.
# Bruk: scripts/test-guard.sh
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
guard="$root/plugins/clanker-workflow/hooks/guard.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# To oppdiktede repoer: ett på main, ett på en annen gren.
git init -q -b main "$tmp/paa-main"
git init -q -b annen "$tmp/paa-annen"

fail=0
run() { # cwd kommando -> setter $code og $err
  local input
  input=$(jq -n --arg c "$2" --arg d "$1" '{tool_name:"Bash", cwd:$d, tool_input:{command:$c}}')
  set +e
  err=$(printf '%s' "$input" | "$guard" 2>&1 >/dev/null)
  code=$?
  set -e
}
expect() { # block|allow kommando [cwd]
  run "${3:-$tmp/paa-annen}" "$2"
  if [[ $1 == block && $code -eq 2 && -n $err ]] || [[ $1 == allow && $code -eq 0 ]]; then
    printf 'ok    %-6s %s\n' "$1" "$2"
  else
    printf 'FEIL  %-6s %s (exit %s) %s\n' "$1" "$2" "$code" "$err"
    fail=1
  fi
}

# Må stoppes
expect block 'gh release create v9.9.9'
expect block 'gh release upload v1 f --clobber'
expect block 'gh release delete v1'
expect block 'gh release edit v1 --draft'
expect block 'gh workflow run release.yml'
expect block 'gh secret set X'
expect block 'gh repo delete ClankerFarm/x'
expect block 'gh repo edit --visibility public'
expect block 'gh repo create x'
expect block 'gh api -X PATCH repos/a/b'
expect block 'gh api --method DELETE repos/a/b'
expect block 'gh api repos/a/b -f name=y'
expect block 'gh api repos/a/b --input fil.json'
expect block 'git push origin main'
expect block 'git push origin HEAD:main'
expect block 'git push origin beta'
expect block 'git push --force origin x'
expect block 'git push' "$tmp/paa-main"
expect block 'git commit --no-verify -m x'
expect block 'git config credential.helper store'
expect block 'cd sub && gh release create v1'
# Naboer
expect block 'gh api -XPOST repos/a/b'
expect block 'gh api graphql -f query="mutation { x }"'
expect block 'git push origin +x'
expect block 'git push origin HEAD' "$tmp/paa-main"
expect block 'git push -f'
expect block 'git commit -nm x'
expect block 'ls; git push origin main'
expect block 'FOO=1 gh release create v1'

# Skal tillates
expect allow 'gh api repos/a/b'
expect allow 'gh api repos/a/b --jq .name'
expect allow 'gh release list'
expect allow 'gh release view v1'
expect allow 'gh pr create --draft'
expect allow 'gh pr merge 5 --squash'
expect allow 'git push -u origin sikkerhet/github-oppsett'
expect allow 'git push'
expect allow 'git status'
expect allow 'ls'
# Naboer
expect allow 'gh api -X GET search/issues -f q=x'
expect allow 'gh api graphql -f query="{ viewer { login } }"'
expect allow 'git commit -m "main og beta"'
expect allow 'git config --get credential.helper'
expect allow 'echo "gh release create" > notat.txt'

# Feilhåndtering
set +e
err=$(printf '{"tool_input":{}}' | "$guard" 2>&1); code=$?
if [[ $code -eq 0 ]]; then echo 'ok    allow  input uten command'; else echo "FEIL  allow  input uten command (exit $code)"; fail=1; fi
mkdir "$tmp/tom-path"
err=$(printf '{"tool_input":{"command":"ls"}}' | PATH="$tmp/tom-path" /bin/bash "$guard" 2>&1); code=$?
set -e
if [[ $code -eq 2 && $err == *jq* ]]; then echo 'ok    block  jq mangler'; else echo "FEIL  block  jq mangler (exit $code) $err"; fail=1; fi

exit "$fail"
