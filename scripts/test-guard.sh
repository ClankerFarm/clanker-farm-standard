#!/usr/bin/env bash
# Kjører sperre-hooken i clanker-workflow mot kommandoer som skal stoppes og tillates.
# Bruk: scripts/test-guard.sh
# Kommandoene er tekst til sperren; $t og "$f" skal ikke utvides her.
# shellcheck disable=SC2016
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
# Varianter fra review av PR #5: løkker, innpakning, globale flagg, anførselstegn.
expect block 'for t in v1 v2; do gh release delete $t; done'
expect block 'if true; then gh release create v1; fi'
expect block 'env gh release create v1'
expect block 'time git push origin main'
expect block '/opt/homebrew/bin/gh release create v1'
expect block '(gh release create v1)'
expect block 'echo $(gh release delete v1)'
expect block 'bash -c "gh release create v1"'
expect block "eval 'git push origin main'"
expect block 'cd sub & gh release create v1'
expect block 'gh -R ClankerFarm/x release create v1'
expect block 'gh --repo ClankerFarm/x release delete v1'
expect block $'git push \\\n  origin main'
expect block 'git push origin "main"'
expect block "git push origin 'beta'"
expect block 'git -C "my dir" push origin main'
expect block 'git --no-pager push origin main'
expect block 'git push origin :x'
expect block 'git push --repo=origin main'
expect block 'gh api repos/a/b -fname=y'
expect block 'git -c core.hooksPath=/dev/null commit -m x'
expect block 'git config core.hooksPath /dev/null'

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
expect allow 'git commit -m "fix -n thing"'
expect allow 'git commit -m "Fix --no-verify docs"'
expect allow 'git commit -m "ikke git push origin main; bare tekst"'
expect allow 'git push origin sikkerhet/x 2>&1 | tail -3'
expect allow 'git -C ../annen push -u origin sikkerhet/x'
expect allow 'for f in *.sh; do shellcheck "$f"; done'

# Feilhåndtering
set +e
err=$(printf '{"tool_input":{}}' | "$guard" 2>&1); code=$?
if [[ $code -eq 0 ]]; then echo 'ok    allow  input uten command'; else echo "FEIL  allow  input uten command (exit $code)"; fail=1; fi
err=$(printf 'ikke json' | "$guard" 2>&1); code=$?
if [[ $code -eq 2 && -n $err ]]; then echo 'ok    block  input som ikke er JSON'; else echo "FEIL  block  input som ikke er JSON (exit $code)"; fail=1; fi
mkdir "$tmp/tom-path"
err=$(printf '{"tool_input":{"command":"ls"}}' | PATH="$tmp/tom-path" /bin/bash "$guard" 2>&1); code=$?
set -e
if [[ $code -eq 2 && $err == *jq* ]]; then echo 'ok    block  jq mangler'; else echo "FEIL  block  jq mangler (exit $code) $err"; fail=1; fi

exit "$fail"
