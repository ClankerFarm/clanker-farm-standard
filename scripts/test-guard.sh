#!/usr/bin/env bash
# Runs the clanker-workflow guard hook against commands that must be stopped and allowed.
# Usage: scripts/test-guard.sh
# The commands are text for the guard; $t and "$f" must not be expanded here.
# shellcheck disable=SC2016
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
guard="$root/plugins/clanker-workflow/hooks/guard.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Two made-up repos: one on main, one on another branch.
git init -q -b main "$tmp/on-main"
git init -q -b other "$tmp/on-other"

fail=0
run() { # cwd command -> sets $code and $err
  local input
  input=$(jq -n --arg c "$2" --arg d "$1" '{tool_name:"Bash", cwd:$d, tool_input:{command:$c}}')
  set +e
  err=$(printf '%s' "$input" | "$guard" 2>&1 >/dev/null)
  code=$?
  set -e
}
expect() { # block|allow command [cwd]
  run "${3:-$tmp/on-other}" "$2"
  if [[ $1 == block && $code -eq 2 && -n $err ]] || [[ $1 == allow && $code -eq 0 ]]; then
    printf 'ok    %-6s %s\n' "$1" "$2"
  else
    printf 'FAIL  %-6s %s (exit %s) %s\n' "$1" "$2" "$code" "$err"
    fail=1
  fi
}

# Must be stopped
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
expect block 'gh api repos/a/b --input file.json'
expect block 'git push origin main'
expect block 'git push origin HEAD:main'
expect block 'git push origin beta'
expect block 'git push --force origin x'
expect block 'git push' "$tmp/on-main"
expect block 'git commit --no-verify -m x'
expect block 'git config credential.helper store'
expect block 'cd sub && gh release create v1'
# Neighbours
expect block 'gh api -XPOST repos/a/b'
expect block 'gh api graphql -f query="mutation { x }"'
expect block 'git push origin +x'
expect block 'git push origin HEAD' "$tmp/on-main"
expect block 'git push -f'
expect block 'git commit -nm x'
expect block 'ls; git push origin main'
expect block 'FOO=1 gh release create v1'
# Variants from the review of PR #5: loops, wrapping, global flags, quotes.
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

# Must be allowed
expect allow 'gh api repos/a/b'
expect allow 'gh api repos/a/b --jq .name'
expect allow 'gh release list'
expect allow 'gh release view v1'
expect allow 'gh pr create --draft'
expect allow 'gh pr merge 5 --squash'
expect allow 'git push -u origin security/github-setup'
expect allow 'git push'
expect allow 'git status'
expect allow 'ls'
# Neighbours
expect allow 'gh api -X GET search/issues -f q=x'
expect allow 'gh api graphql -f query="{ viewer { login } }"'
expect allow 'git commit -m "main and beta"'
expect allow 'git config --get credential.helper'
expect allow 'echo "gh release create" > note.txt'
expect allow 'git commit -m "fix -n thing"'
expect allow 'git commit -m "Fix --no-verify docs"'
expect allow 'git commit -m "not git push origin main; just text"'
expect allow 'git push origin security/x 2>&1 | tail -3'
expect allow 'git -C ../other push -u origin security/x'
expect allow 'for f in *.sh; do shellcheck "$f"; done'

# Error handling
set +e
err=$(printf '{"tool_input":{}}' | "$guard" 2>&1); code=$?
if [[ $code -eq 0 ]]; then echo 'ok    allow  input without command'; else echo "FAIL  allow  input without command (exit $code)"; fail=1; fi
err=$(printf 'not json' | "$guard" 2>&1); code=$?
if [[ $code -eq 2 && -n $err ]]; then echo 'ok    block  input that is not JSON'; else echo "FAIL  block  input that is not JSON (exit $code)"; fail=1; fi
mkdir "$tmp/tom-path"
err=$(printf '{"tool_input":{"command":"ls"}}' | PATH="$tmp/tom-path" /bin/bash "$guard" 2>&1); code=$?
set -e
if [[ $code -eq 2 && $err == *jq* ]]; then echo 'ok    block  jq missing'; else echo "FAIL  block  jq missing (exit $code) $err"; fail=1; fi

# Every hook command in hooks.json must work when the plugin is installed under a path with a
# space, like "~/Library/Application Support/...". Claude Code runs the command through a shell,
# so an unquoted ${CLAUDE_PLUGIN_ROOT} is split at the space and the hook never runs.
plugin="$tmp/Application Support/clanker-workflow"
mkdir -p "$(dirname "$plugin")"
cp -R "$root/plugins/clanker-workflow" "$plugin"
hook_run() { # event command stdin -> sets $code and $err
  set +e
  err=$(printf '%s' "$3" | CLAUDE_PLUGIN_ROOT="$plugin" sh -c "$2" 2>&1 >/dev/null)
  code=$?
  set -e
}
while IFS=$'\t' read -r event command; do
  hook_run "$event" "$command" '{"tool_name":"Bash","tool_input":{"command":"ls"}}'
  if [[ $code -eq 0 ]]; then
    printf 'ok    path with space  %s: %s\n' "$event" "$command"
  else
    printf 'FAIL  path with space  %s: %s (exit %s) %s\n' "$event" "$command" "$code" "$err"
    fail=1
  fi
done < <(jq -r '.hooks | to_entries[] | .key as $e | .value[].hooks[] | [$e, .command] | @tsv' \
  "$root/plugins/clanker-workflow/hooks/hooks.json")
# The PreToolUse hook must still stop a command when it runs from that path.
while IFS= read -r command; do
  hook_run PreToolUse "$command" '{"tool_name":"Bash","tool_input":{"command":"gh secret set X"}}'
  if [[ $code -eq 2 && $err == *gh\ secret* ]]; then
    printf 'ok    path with space  PreToolUse blocks gh secret set X\n'
  else
    printf 'FAIL  path with space  PreToolUse blocks gh secret set X (exit %s) %s\n' "$code" "$err"
    fail=1
  fi
done < <(jq -r '.hooks.PreToolUse[].hooks[].command' "$root/plugins/clanker-workflow/hooks/hooks.json")


exit "$fail"
