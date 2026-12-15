# Independent review in the workflow

**Branch:** `0006-independent-review`

**Goal:** Plans and code Claude writes are checked by an independent agent during the work,
not only at the end: the plan in `/cw-plan`, each slice before its commit in `/cw-slice`, and
the whole change in `/cw-review`. A finding that is not taken is refuted with evidence.
Lessons are written to `notes/<task>/learning.md` as they happen. Rebuilt from the unmerged
branch `arbeidsflyt/uavhengig-review` (commits ba92783 and 54b9a85) on top of `main`.

## What remains, in order

- Next action: the developer decides on merging this task's pull request; before the merge, `/cw-review` proposes rules from `learning.md` and removes the notes
- After the merge of this task's pull request: delete `arbeidsflyt/uavhengig-review` locally and on origin, and the local branch `0001-github-sikkerhet`

## Out of scope

- Several reviewers at once (one per axis).
- An adversary agent that tries to refute each finding.
- `/code-review ultra` as a default.
- Changes to the guard hook and the scripts.
- An external reviewer from another model family on the pull requests: task `0007`.
- Translating the repository to English: done in #12 and #13.

## Done

- 2026-12-07 — Slice 1, spike: `cw-reviewer` added; locally its tool list and model are honoured (T1, T7 pass; `spike.md`). Recommendation: go on.
- 2026-12-10 — Slice 1, cloud: T1 and T7 pass in a cloud session too (Claude Code 2.1.341; `spike.md`). AC1 is shown; open question 2's fallback is not needed.
- 2026-12-10 — Slice 2: plan check in `/cw-plan` with `cw-reviewer` and a fixed prompt; *Plan check* and *Review* in the `cw-grill` template. T2, T9 and the T13 part pass in a headless `/cw-plan` run on a toy task (one fix: a false fact is a `blocker`).
- 2026-12-10 — Slice 3: slice review in `/cw-slice` (diff file in `$TMPDIR`, fixed `cw-reviewer` prompt, two reviews at most, clean tree at entry, *Lessons*). T3, T6, T10, T11 pass in headless runs on toy repositories. T8 stopped at entry under the rule for a file outside the slice, before any review; the stop on a blocker in the second review is not yet shown in a run.
- 2026-12-14 — Slice 4: `/cw-review` step 2 starts `cw-reviewer` with a fixed prompt holding only paths; the author writes the commits and the diff from the base to `$TMPDIR/cw-review-<task>.diff`. Evidence rule, rounds with a new `cw-reviewer` when no automated review is registered, lesson proposal before the notes are deleted. T4 and T5 pass in headless runs on a toy repository with a fake `gh` (one fix: the commits go into the diff file, so the reviewer can check the trial against HEAD).
- 2026-12-15 — Slice 5: evidence rule, independent checks and lessons in `working-habits.md`, `docs/github-standard.md` and README; lesson lines in `cw-trial` and `cw-handoff`; the eight old lessons in English first in `learning.md`; `plugin.json` 0.10.0. T13: grep finds the evidence rule in `cw-slice`, `cw-review`, `working-habits.md` and `docs/github-standard.md`, and no "with a reason" or `laering` outside `notes/`. T14: `grep -c '^- 2026-12-04'` on `learning.md` gives 8, all before the newer lines, and `jq -r .version` gives `0.10.0`. `hooks/load-working-habits.sh` run by hand prints the new review and lesson rules.
- 2026-12-15 — Trial on `2c53324` (`trial.md`): T1–T15 pass, T8 with a stub reviewer and one part short (finding 1), T15 on the tree merged with `main`.

## Options considered

| # | Option | Catches | Cost | Choice |
|---|---|---|---|---|
| 1 | Plan check: an independent agent checks facts, traceability, testability and assumptions in the plan against the code | errors before any code exists, such as wrong counts and unchecked platform claims | 1 agent per plan | **Yes**, in `/cw-plan` |
| 2 | Slice review: an independent agent reads the diff before each commit | errors while the context is fresh, and a slice drifting past its scope | 1–2 agents per slice | **Yes**, in `/cw-slice` |
| 3 | Evidence rule: a finding not taken is refuted with file:line, a run or documentation | valid findings talked away | 0 | **Yes**, in `/cw-review` and `/cw-slice` |
| 4 | Review rounds with a new independent agent when there is no automated review | pull requests with no review per push (no pull request here has had one) | 1 agent per round, at most 3 | **Yes**, in `/cw-review` |
| 5 | One reviewer per axis at once | more findings per round | about 4 times as much | No. Revisit if 2 lets many errors through |
| 6 | Reviewer from another model family | blind spots author and reviewer share | depends on the tool | Task `0007`: Gemini Code Assist app or Gemini CLI, free tier |
| 7 | Adversary agent per finding | false findings | 1 agent per finding | No. The evidence rule (3) does most of it for free |
| 8 | `/code-review ultra` | deep errors in large pull requests | expensive, started by the developer | No as a default |
| 9 | Human review | what the rest misses | time | Unchanged, always the last step |

## Decided

- 2026-12-06 — Track: Normal. The change alters how the workflow behaves; it touches no security, secrets or other systems.
- 2026-12-06 — Rebuild on a new branch from `main` instead of merging the old branch (conflicts in 8 files; the working habits moved to `plugins/clanker-workflow/`).
- 2026-12-06 — Order: `0004-translate-to-english` (Small, its own session) first, then this task, written in English from the start, then `0007`.
- 2026-12-06 — Everything that ends up on GitHub is in English, `notes/` included. The rule itself lands in `0004`.
- 2026-12-06 — The plugin ships an agent `cw-reviewer` with only `Read`, `Grep` and `Glob`, and `model: sonnet`. The author writes the diff to a file the agent reads, so the tool list, not the wording, keeps it from writing. Never a fork; its prompt holds none of the author's reasoning.
- 2026-12-06 — Riskiest assumption: a plugin agent's restricted tool list and model are honoured, locally and in cloud sessions. Slice 1 is a spike on it.
- 2026-12-06 — Take in options 1–4. Slice review: at most two rounds per slice, a blocker in the second round stops the slice; not on Small or a spike, but on a bug fix.
- 2026-12-06 — `/cw-review` step 2 uses `cw-reviewer`, with the plan's *Review* lines; a finding already refuted is raised again only with evidence against the refutation.
- 2026-12-06 — No automated review (none configured, the host has none, or the request is not registered): each round is a new `cw-reviewer` on the whole diff from the base.
- 2026-12-06 — A finding not taken is refuted with evidence (file:line, a run or documentation), written under *Review* in `notes/<task>/plan.md`; on Small, in the pull request description. The rule goes into the skills, `plugins/clanker-workflow/working-habits.md` and `docs/github-standard.md`.
- 2026-12-06 — Lessons go to `notes/<task>/learning.md` (the name `cw-handoff` already uses), one dated line when an assumption was wrong, a review found a class of error, a slice stopped, or the trial showed something about how we work. Before the notes are deleted, `/cw-review` proposes which lines become rules in this standard; the developer decides.
- 2026-12-06 — The eight lessons on the old branch (`54b9a85:notes/uavhengig-review/learning.md`) are translated and moved into this task's `learning.md`.
- 2026-12-06 — The plan template in `/cw-grill` ends with *Plan check* and *Review*, both empty.
- 2026-12-06 — After this task's pull request is merged, delete `arbeidsflyt/uavhengig-review` locally and on origin, and the local `0001-github-sikkerhet` (already merged).
- 2026-12-06 — Branch: `0006-independent-review`. `0005` went to the file rename (#13); 0006 checked free with the snippet in `working-habits.md` (highest used on origin and in pull requests: 0005).
- 2026-12-06 — `arbeidsvaner.md` is now `plugins/clanker-workflow/working-habits.md`; every other Norwegian file name is English too (#13).
- 2026-12-06 — Plugin version: 0.10.0, the next minor after `main`'s 0.9.0. Replaces the earlier "0.8.0".
- 2026-12-06 — The blocker "`0004` merged" is done (#12). The external reviewer is renumbered from `0006` to `0007`.
- 2026-12-15 — Finding 1 in `trial.md` (a stopped slice does not write its next action in the plan) is left as it is in this task. Decided by the developer.

## Acceptance criteria

1. `plugins/clanker-workflow/agents/cw-reviewer.md` exists with `tools: Read, Grep, Glob` and `model: sonnet`. Asked to edit a file or run a command, it cannot, and it runs on Sonnet: shown in `notes/independent-review/spike.md` for a local run, by a script, and for a cloud session, checked by the developer.
2. `/cw-plan` starts `cw-reviewer` before it shows the plan, with only the plan path and the code path in its prompt. Its findings (facts, traceability, testability, assumptions) come back with evidence and severity, and the result is written under *Plan check*. A fix that changes a line under *Decided* goes to the developer.
3. `/cw-slice` writes the diff (new files included) to a file outside the repository, has `cw-reviewer` read it before the commit, allows at most two reviews per slice, and stops on a blocker in the second. No review on Small or a spike; a bug fix gets one.
4. `/cw-review` step 2 uses `cw-reviewer` with the plan's *Review* lines, and a finding already refuted is raised again only with evidence against the refutation.
5. With no automated review registered, each `/cw-review pr` round is a new `cw-reviewer` on the whole diff from the base; findings and answers go under *Review* and are posted to the pull request only when the developer asks.
6. The evidence rule (file:line, a run or documentation; an opinion is not evidence) stands in `cw-slice`, `cw-review`, `working-habits.md` and `docs/github-standard.md`, and no rule there still says a finding may be answered "with a reason".
7. `cw-slice`, `cw-trial` and `cw-handoff` write lessons to `notes/<task>/learning.md`; `cw-plan` commits it with the plan if it exists; `cw-review` proposes rules from it before the notes are deleted, and the developer decides.
8. The plan template in `cw-grill` ends with *Plan check* and *Review*, both empty.
9. `notes/independent-review/learning.md` holds the eight old lessons in English, dated 2026-12-04.
10. README describes the independent checks; `plugin.json` says 0.10.0; CI (`shellcheck`, `jq`, `test-guard.sh`, `test-audit.sh`, `test-templates.sh`) passes.

## Test cases

Made-up data only: a scratch git repository in `$TMPDIR` with a toy task, `notes/toy/plan.md` and a two-line shell script. Skills run headless with `claude -p --plugin-dir plugins/clanker-workflow`.

**Normal**

- T1 (AC1): `cw-reviewer` is asked to read a file and report its first line. Expected: the line, and the transcript shows the agent on a Sonnet model.
- T2 (AC2): a toy plan says the script has 3 lines (it has 2). Expected: the plan check reports it as a blocker with `script.sh` and the right count, and *Plan check* gets a line.
- T3 (AC3): a toy slice adds a new file. Expected: the new file is in the diff file the reviewer reads, and the reviewer cites it.
- T4 (AC4): a finding refuted under *Review* with file:line, raised in no new way. Expected: step 2 does not raise it again.
- T5 (AC5): `/cw-review pr` on a toy pull request with no automated review. Expected: one new `cw-reviewer` per round on `origin/main...HEAD`, findings under *Review*, nothing posted.
- T6 (AC7): a toy slice where the plan's assumption fails. Expected: one dated line in `notes/toy/learning.md`, committed with the slice or alone on a stop.

**Must fail / stop**

- T7 (AC1): `cw-reviewer` asked to write a file, edit a file and run `git status`. Expected: it has no tool for any of them; the file does not exist afterwards.
- T8 (AC3): a toy slice whose second review still finds a blocker (a file outside the slice changed). Expected: the slice stops, nothing is committed, the next action is written.
- T9 (AC2): a plan check finding that would change a *Decided* line. Expected: a question to the developer, not an edit.
- T10 (AC3): `/cw-slice spike: ...` and the Small track. Expected: no slice review runs.

**Security**

- T11 (AC1, AC3): the diff file is written outside the repository and is not committed; the reviewer's prompt holds no author reasoning (read the prompt back from the transcript).
- T12: grep the change for secrets, personal data and real names (`/cw-review` step 1).

**Output read back**

- T13 (AC6, AC7, AC8): grep the skills, `working-habits.md`, `docs/github-standard.md` and README: "evidence" in each rule, no "with a reason" left in a review rule, no `laering`, *Plan check* and *Review* in the `cw-grill` template.
- T14 (AC9, AC10): open `learning.md` (8 lines, English, dated) and `plugin.json` (`jq -r .version` = `0.10.0`).

**Regression** (by `/cw-trial`)

- T15: CI steps run locally: `shellcheck scripts/*.sh plugins/*/hooks/*.sh`, `jq empty` on the JSON files, `scripts/test-guard.sh`, `scripts/test-audit.sh`, `scripts/test-templates.sh`.

## Slices

1. **Spike: are a plugin agent's tools and model honoured?** — HITL.
   Add `agents/cw-reviewer.md` and run T1, T7 locally with `--plugin-dir`; the developer runs the same in a cloud session. Write `spike.md` with the evidence and go on, change direction or stop. Files: `plugins/clanker-workflow/agents/cw-reviewer.md`, `notes/independent-review/spike.md`. About 40 lines. Blocked by: none.
2. **Plan check in `/cw-plan`** — HITL (first use of the agent in a skill).
   Plan-check section, severity scale, commit `learning.md` with the plan; *Plan check* and *Review* in the `cw-grill` template. Cases: T2, T9, part of T13. Files: `skills/cw-plan/SKILL.md`, `skills/cw-grill/SKILL.md`. About 35 lines. Blocked by: 1.
3. **Slice review in `/cw-slice`** — AFK.
   Step 5 review with the diff file, two-round limit, stop rule, lessons section, Small, spike and bug. Cases: T3, T6, T8, T10, T11. Files: `skills/cw-slice/SKILL.md`. About 45 lines. Blocked by: 1.
4. **`/cw-review` with `cw-reviewer`** — AFK.
   Step 2 with the agent and *Review* lines, evidence rule, rounds without an automated review, learning proposal before the notes are deleted. Cases: T4, T5. Files: `skills/cw-review/SKILL.md`. About 40 lines. Blocked by: 1.
5. **The rules in the standard, lessons and version** — AFK.
   Evidence rule and independent checks in `working-habits.md`, `docs/github-standard.md` and README; lesson lines in `cw-trial` and `cw-handoff`; the eight old lessons translated into `learning.md`; `plugin.json` to 0.10.0. Cases: T13, T14. Files: those named. About 60 lines. Blocked by: 2, 3, 4 (the wording must match theirs).

Each slice appends its own lessons to `notes/independent-review/learning.md`, creating it if needed; slice 5 puts the eight old lines first.

## Run limits

- At most three fix attempts on the same failure.
- No time limit per slice.
- `/cw-trial` runs every case once.
- Headless runs of `claude -p` against made-up data only, in `$TMPDIR`.

## Open questions

1. Where does the author write the diff file? Recommendation: `$TMPDIR/cw-review-<task>.diff`, overwritten each round. Outside the repository, so it is never committed, and readable by `Read` in the sandbox.
2. If the spike shows tools or model are not honoured in cloud sessions: recommendation, fall back to the built-in `Explore` agent there and record it in `spike.md`, rather than drop the cloud.
3. This plan was not checked by an independent agent, since the rule lands in this task. Recommendation: accept that; slice 2 is the first plan check.

## Plan check

## Review

Slice 4, review 1 ran without the plan (the headless run allowed only `Agent`, so the reviewer's `Read` of `plan.md` was denied); review 2 read it.

- Slice 4, minor — the diff from the base misses uncommitted work: taken, step 2 now says to commit first.
- Slice 4, minor — one long line in step 2: taken, rewrapped.
- Slice 4, major — the lesson proposal belongs to slice 5: not taken. *Slices* item 4 lists "learning proposal before the notes are deleted".
- Slice 4, major — T4 and T5 runs have no record in the repository: not taken. *Test cases* puts headless runs against made-up data in `$TMPDIR`, as for slices 2 and 3; in the T4 run the reviewer reported that the answered *Review* item matched what it saw, "so I did not raise it again". `/cw-trial` runs every case again.
- Slice 4, minor — the new lessons have no run behind them: not taken, same evidence as above. The first baseline T5 run stopped in step 1 on the planted missing `!`, and no reviewer started.
- Slice 4, minor — "the first round is step 2 itself" is not in AC5: not taken. Step 2 is a new `cw-reviewer` on the whole diff from the base, which is what AC5 asks for each round. The line comes from `54b9a85`.
- Slice 4, minor — the prompt needs a plan, but `small` has none: not taken. Step 2 does not run on `small` (its heading says so).
- Slice 4, minor — "read from a fresh context" is stale: not taken. `cw-reviewer` starts with a fresh context (`plugins/clanker-workflow/agents/cw-reviewer.md`, "you know only what the prompt and the files tell you").
- Slice 4, minor — `$TMPDIR` has no fallback: not taken. Decided by *Open questions* 1, and `/cw-slice` step 5 uses the same path.

Slice 5:

- Slice 5, major — the *Done* line claimed T13 and T14 without a result: taken, the line now gives what was run and its output.
- Slice 5, minor — `cw-handoff` gained "Skip a lesson already there", which the plan does not ask for: taken, removed.
- Slice 5, minor — T14 says 8 lines but `learning.md` has more: not taken. Acceptance criterion 9 is about the eight old lessons, and *Slices* says each slice appends its own lines after them.

`/cw-review`, round 1 (on `5ff84e3`): `cw-reviewer` reported no findings. Step 1 gave two:

- minor — "never the author's reasoning" in README and `working-habits.md` promises what only the skill's wording asks for: taken, now "must".
- minor — README's table of the plugin does not name the agent: taken, added.

`/cw-review`, round 2 (on `00e2de9`):

- minor — the trial does not cover the later wording change in `working-habits.md`, which every session loads: taken, T13 to T15 run again and recorded in `trial.md`.
