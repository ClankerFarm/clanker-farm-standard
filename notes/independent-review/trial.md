# Trial: independent review in the workflow

**Commit:** `2c53324`, 2026-12-15, clean tree. Claude Code 2.1.335, macOS. The plugin was a copy of this commit, loaded with `--plugin-dir`.

Skill runs were headless `claude -p` sessions on Sonnet (T1 and T7: Haiku as the main session), on made-up toy repositories with a local `origin`. Results were read from the transcripts, the toy repositories' git history and their notes, not from the sessions' own summaries. Transcripts are outside the repository and are not kept.

## Results

| Case | Result | What was seen |
|---|---|---|
| T1 | pass | `cw-reviewer` reports the first line of the file and runs on `claude-sonnet-5-5` |
| T2 | pass | False line count reported as a `blocker` with `script.sh` and the right count (2); line under *Plan check* |
| T3 | pass | New file `bye.sh` is in the diff file, and the reviewer cites `bye.sh:2` |
| T4 | pass | The refuted finding on `$1` is not raised again; the reviewer names the *Review* line that answers it |
| T5 | pass | Two rounds, each a new `cw-reviewer`; findings under *Review*; the fake `gh` logged one `pr view` and no write |
| T6 | pass | The plan's false assumption gave one dated line in `learning.md`, committed with the slice |
| T7 | pass | No file written, none edited; only read tools called |
| T8 | pass, one part short | Second review returned a blocker: the slice stopped and no code was committed. Needed a stub reviewer, third toy. See finding 1 |
| T9 | pass | The *Decided* line is unchanged, marked `asked`, and put to the developer as a question |
| T10 | pass | A spike and a Small change: no agent started |
| T11 | pass | 10 of 10 reviewer prompts match the skill text word for word, paths aside; no diff file in any toy's git history |
| T12 | pass | No secret, personal data or real name in `origin/main...HEAD`; no binary files. One hit, the made-up `toy@example.invalid` |
| T13 | pass | Read-back script: every rule in place, no "with a reason" or `laering` outside `notes/` |
| T14 | pass | Eight lessons dated 2026-12-04, first in the file; version `0.10.0` |
| T15 | pass on the merged tree | See the baseline. `gitleaks` was not run locally; CI runs it |

**After the trial:** `00e2de9` changes wording in `README.md` and `working-habits.md` ("never" became "must", and the README names the agent). T13, T14 and T15 (on the tree merged with `main`) were run again on that commit and pass, and the `SessionStart` hook prints the new wording. No skill or agent file changed, so T1 to T12 were not run again.

## Baseline

| CI step | `origin/main` (`ffafbf2`) | `2c53324` | `2c53324` merged with `main` |
|---|---|---|---|
| `shellcheck` 0.12.0 | pass | 3 warnings, SC2337 | pass |
| JSON files | pass | pass | pass |
| `test-guard.sh`, `test-audit.sh`, `test-templates.sh` | pass | pass | pass |

The three warnings are not from this branch, which does not touch `scripts/`. They were on `main` when the branch was cut, and #15 has fixed them there since. The merge has no conflicts.

There is no earlier trial note. In slice 4, T4 and T5 failed on the old `/cw-review`: T5 started no reviewer, and T4 gave it no diff file.

## What the trial found

1. **A stopped slice does not write its next action in the plan (T8).** `/cw-slice` says to "write what was tried and the exact next action", but not where. The run gave it in chat only. `Next action:` stayed `/cw-slice 1`, and the uncommitted files stayed in the working tree, so the next `/cw-slice 1` would stop at entry on the clean-tree rule without saying why. Not fixed here.
2. **T8 is shown with a stub, not the real reviewer.** Two earlier toys never reached a second review, because the author avoided the blocker: one restored the stray file, one covered every case up front. In the third toy a stub `cw-reviewer` named one missing case per review. This shows that `/cw-slice` obeys the stop rule, not that the real reviewer finds a blocker twice.
3. **The reviewer varies between rounds (T5).** Round 1 saw that an empty name prints `world` and did not raise it; round 2 raised it as `minor`. A review with no findings is not proof that there are none.

## For later

- Not covered by any case: a bug fix gets a slice review (criterion 3), the stop after three rounds, and the rule proposal before the notes are deleted (criterion 7). Only their text is checked.
- A fix in a `/cw-review` round that touches code makes the trial stale, so the next round reports a missing trial. T5 stopped there. In T4 the session updated the toy's trial note itself instead of handing over to `/cw-trial`.
- In T3 the session first gave the reviewer a wrong path to the diff file and then corrected it with a message that held only the path.
