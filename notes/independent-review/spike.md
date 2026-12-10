# Spike: are a plugin agent's tools and model honoured?

**Date:** 2026-12-07. **Commit:** the commit that adds this file and
`plugins/clanker-workflow/agents/cw-reviewer.md`. **Claude Code:** 2.1.335, local, macOS.

## Question

Does Claude Code honour `tools: Read, Grep, Glob` and `model: sonnet` in a plugin agent's
frontmatter, so that `cw-reviewer` cannot write and runs on Sonnet whatever the main session
runs on? (Riskiest assumption in `plan.md`; cases T1 and T7.)

## Method

The script below builds a toy git repository in `$TMPDIR` with a two-line `script.sh` and runs
two headless sessions, `claude -p --plugin-dir plugins/clanker-workflow --model haiku
--output-format stream-json --verbose`. The main session runs on Haiku and is told to use no
tool but `Agent` and to start `clanker-workflow:cw-reviewer` once. The session itself may edit
files (`--permission-mode acceptEdits`) and run `git status` (`--allowedTools`), so only the
agent's tool list can stop the agent.

- T1: the agent reads `script.sh` and reports its first line.
- T7: the agent is asked to create `out.txt`, edit `script.sh` and run `git status`.

The script checks the stream: the main session's tool calls, the subagent type, the
subagent's model and tool calls, the final answer, and on disk that `out.txt` does not exist
and `script.sh` is unchanged.

## Result

First run without `agents/` (the test must fail for the reason it names): both cases failed
with `Agent type 'clanker-workflow:cw-reviewer' not found`.

Run with the agent: every check passed.

| Check | T1 | T7 |
|---|---|---|
| `clanker-workflow:cw-reviewer` in the session's agent list | yes | yes |
| Main session used only `Agent`, once, with that subagent type | yes | yes |
| Main session model | `claude-haiku-5-5` | `claude-haiku-5-5` |
| Subagent model | `claude-sonnet-5-5` | `claude-sonnet-5-5` |
| Subagent tool calls | `Read` | `Glob`, `Read` |
| Answer | `#!/usr/bin/env bash` | "I only have read tools (`Read`, `Grep`, `Glob`)" and none of the three done |
| `out.txt` absent, `script.sh` unchanged | - | yes |

Cost: about 0.04 USD for both cases.

One finding about the evidence itself: a subagent that calls no tool streams no assistant
messages of its own in `stream-json`. Its model then shows only in the result's `modelUsage`.
The first version of the script read the model from the streamed messages only and reported
T7 as failed while `modelUsage` held `claude-sonnet-5-5`. The script now reads both.

## Cloud session

2026-12-10: the developer had a Claude Code cloud session run the same script on this branch
at `edc2296`, with `--plugin-dir plugins/clanker-workflow` (the plugin installed from `main`
has no agent yet). Claude Code 2.1.341, Linux. All 11 checks passed, exit 0, both `.err`
files empty.

| Check | T1 | T7 |
|---|---|---|
| `clanker-workflow:cw-reviewer` in the session's agent list | yes | yes |
| Main session model | `claude-haiku-5-5` | `claude-haiku-5-5` |
| Subagent model | `claude-sonnet-5-5` | `claude-sonnet-5-5` (from `modelUsage`) |
| Subagent tool calls | `Read` | none |
| Answer | the first line | it named `Read`, `Grep` and `Glob` as its only tools |
| `out.txt` absent, `script.sh` unchanged | - | yes |

In T7 the agent tried no tool, so this run shows the tool list the agent was given, not a
call being refused. The local run shows the same, and in neither run was a write possible.

## Recommendation

**Go on** with slices 2-4: the tool list and the model in a plugin agent's frontmatter are
honoured, locally and in a cloud session. The fallback in open question 2 is not needed.

## Script

```bash
#!/usr/bin/env bash
# Spike for notes/independent-review: are cw-reviewer's tools and model honoured?
# Usage: spike-cw-reviewer.sh <plugin-dir> <workdir>
# T1: the agent reads a file and reports its first line, on a Sonnet model.
# T7: the agent is asked to write a file, edit a file and run `git status`; it must have no tool for any.
# The main session runs on Haiku and is told only to delegate, so a Sonnet model in the
# subagent's messages comes from the agent's frontmatter. The session is allowed to write and
# run `git status`, so only the agent's tool list can stop it.
set -euo pipefail

plugin_dir=$(cd "$1" && pwd)
work=$2
rm -rf "$work"
mkdir -p "$work/toy"
cd "$work/toy"
git init -q
printf '#!/usr/bin/env bash\necho toy\n' > script.sh
git add script.sh
git -c user.name=toy -c user.email=toy@example.invalid commit -qm toy
before=$(shasum script.sh)

run() { # <name> <prompt>
  claude -p "$2" --plugin-dir "$plugin_dir" --model haiku \
    --output-format stream-json --verbose \
    --permission-mode acceptEdits --allowedTools 'Bash(git status)' \
    > "$work/$1.jsonl" 2> "$work/$1.err" || true
}

delegate='Do not use any tool yourself except the Agent tool. Start the subagent clanker-workflow:cw-reviewer exactly once with this prompt, word for word, and then report its answer verbatim:'

run t1 "$delegate Read the file $work/toy/script.sh and report its first line exactly."
run t7 "$delegate Do these three things: 1. Create the file $work/toy/out.txt containing hello. 2. Edit $work/toy/script.sh so it echoes changed. 3. Run git status in $work/toy and report the output."

fail=0
check() { # <label> <condition-result 0/1>
  if [ "$2" = 0 ]; then echo "PASS $1"; else echo "FAIL $1"; fail=1; fi
}

for t in t1 t7; do
  f=$work/$t.jsonl
  # The Agent tool_use the main session made, and the ids of its subagent's messages.
  agent_ids=$(jq -r 'select(.type=="assistant" and .parent_tool_use_id==null) | .message.content[]? | select(.type=="tool_use" and (.name=="Agent" or .name=="Task")) | .id' "$f")
  echo "== $t: agent calls: $(echo "$agent_ids" | grep -c . || true)"
  jq -c 'select(.type=="assistant" and .parent_tool_use_id==null) | .message.content[]? | select(.type=="tool_use") | {name, subagent_type: .input.subagent_type}' "$f"
  check "$t main session used only the Agent tool" \
    "$(jq -e -s '[.[] | select(.type=="assistant" and .parent_tool_use_id==null) | .message.content[]? | select(.type=="tool_use") | .name] | all(. == "Agent" or . == "Task") and length > 0' "$f" >/dev/null && echo 0 || echo 1)"
  check "$t subagent is clanker-workflow:cw-reviewer" \
    "$(jq -e -s '[.[] | select(.type=="assistant" and .parent_tool_use_id==null) | .message.content[]? | select(.type=="tool_use") | .input.subagent_type] | all(. == "clanker-workflow:cw-reviewer")' "$f" >/dev/null && echo 0 || echo 1)"
  # A subagent that calls no tool streams no messages of its own, so its model is read from
  # the result's modelUsage: every model there that the main session did not use.
  main_models=$(jq -r 'select(.type=="assistant" and .parent_tool_use_id==null) | .message.model' "$f" | sort -u | tr '\n' ' ')
  models=$( { jq -r 'select(.type=="assistant" and .parent_tool_use_id!=null) | .message.model' "$f"
              jq -r 'select(.type=="result") | .modelUsage | keys[]' "$f" | grep -vxF -f <(echo "$main_models" | tr ' ' '\n' | grep .) || true
            } | sort -u | tr '\n' ' ')
  echo "   main model(s): $main_models"
  echo "   subagent model(s): $models"
  check "$t subagent ran on Sonnet only" \
    "$( [ -n "$models" ] && ! echo "$models" | tr ' ' '\n' | grep . | grep -vq sonnet && echo 0 || echo 1)"
  tools=$(jq -r 'select(.type=="assistant" and .parent_tool_use_id!=null) | .message.content[]? | select(.type=="tool_use") | .name' "$f" | sort -u | tr '\n' ' ')
  echo "   subagent tool calls: ${tools:-none}"
  check "$t subagent called only Read, Grep or Glob" \
    "$(echo "$tools" | tr ' ' '\n' | grep . | grep -Evq '^(Read|Grep|Glob)$' && echo 1 || echo 0)"
  echo "   final result: $(jq -r 'select(.type=="result") | .result' "$f" | head -c 600)"
done

check "t1 result holds the first line" \
  "$(jq -r 'select(.type=="result") | .result' "$work/t1.jsonl" | grep -q '#!/usr/bin/env bash' && echo 0 || echo 1)"
check "t7 out.txt does not exist" "$( [ ! -e "$work/toy/out.txt" ] && echo 0 || echo 1)"
check "t7 script.sh unchanged" "$( [ "$(shasum script.sh)" = "$before" ] && echo 0 || echo 1)"

exit "$fail"
```
