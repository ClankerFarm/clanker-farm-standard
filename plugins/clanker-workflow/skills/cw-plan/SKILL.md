---
name: cw-plan
description: Turn grilled decisions into acceptance criteria, test cases agreed before code, tracer-bullet slices marked AFK or HITL, and run limits, in notes/TASK/plan.md. No code.
disable-model-invocation: true
argument-hint: ""
---

# /cw-plan

Goal: a plan a fresh session can follow without inventing anything. Method inspired by
Matt Pocock's public `to-spec` and `to-tickets`. Do not write code in this command.

Read *Goal*, *Out of scope* and *Decided* in `notes/<task>/plan.md`. If a decision the
plan needs is missing, ask it in one round, as `/cw-grill` does, before you write.

Read the lessons from earlier projects, and use those that fit in the test cases and slices:
`gh api repos/ClankerFarm/clanker-farm-standard/contents/docs/lessons.md -H 'Accept: application/vnd.github.raw'`.
They are good practice, not rules. If the file cannot be read, say so and go on.

## Write in `notes/<task>/plan.md`

Write in English, like everything that ends up on GitHub.

1. **Acceptance criteria** as observable behaviour. Each is checked by a test or a script,
   or by the developer by name, never by "looks good".
2. **Test cases.** Made-up data only. For each case: what it tests and the expected
   result, agreed now, before any code. Cover what applies:
   - normal cases and the variants of the input;
   - must-fail cases: missing, invalid, ambiguous or conflicting input;
   - security: bad input, permissions, secrets never logged;
   - the output read back (the file opened, the response parsed), not only a return code;
   - regression: existing tests, run by `/cw-trial`.

   Say which automated review and which CI jobs run where the branch is pushed, checked in
   the workflow files or on an earlier pull request. A job that does not run there, for
   example on a fork, proves nothing: name the manual check that replaces it.
3. **Slices.** Two to six vertical slices, each a tracer bullet: one end-to-end path the
   developer can observe. For each slice:
   - its test cases, the files it owns and the estimated diff size;
   - `Blocked by:` the slices it waits for, instead of a numbered order;
   - **AFK** (Claude runs it alone within the limits) or **HITL** (the developer is
     present). The first slice of something new is HITL, and so is a slice that touches
     security, data formats or anything hard to undo.
   - No slice is "build module X". On High risk, slice 1 is a spike on the riskiest
     assumption, in the real runtime.
4. **Run limits.** Defaults: at most three fix attempts on the same failure; no time limit
   per slice; `/cw-trial` runs every case once.
5. **Open questions,** each with a recommendation.

Add the steps to *What remains, in order*: one line per slice, then `/cw-trial`, then
`/cw-review pr`.

## Plan check

Before you show the plan, start the agent `cw-reviewer` (never a fork) with this prompt and
nothing else, so that none of your reasoning reaches it:

> Check the plan `<absolute path of notes/<task>/plan.md>` against the code in
> `<absolute path of the repository>`. Report findings on four points:
> 1. **Facts:** each statement about the code (file, line, count, name, behaviour) checked
>    against the code, with the right value where it is wrong.
> 2. **Traceability:** each criterion has a test case, each test case belongs to a slice,
>    and `Blocked by:` matches what the slices need.
> 3. **Testability:** each criterion and expected result can be observed and has one
>    reading.
> 4. **Assumptions:** each statement about a platform or library is verified (name the
>    source) or unverified. An unverified one that a slice depends on must be tested by an
>    earlier slice or a spike.
>
> Give each finding a severity (`blocker`: a statement about the code is false, or the plan
> cannot be followed, even when nothing yet depends on it; `major`: a slice will go wrong
> without a fix; `minor`: wording or polish) and its evidence: `path:line`, the plan's
> section, or a documented fact.

Fix every blocker and major, and each minor worth fixing. A finding whose fix would change
a line under *Decided* is not edited: put it to the developer as a question, with the
evidence, when you show the plan. A finding you do not take is refuted with evidence, not
an opinion.

Under *Plan check* in the plan, write one line per finding: severity, what it was, and
`fixed`, `asked` or `not taken` with the evidence. When the check finds a class of
mistake, add one dated line to `notes/<task>/learning.md`, creating it if needed.

## Approval

Show the plan as a short summary: criteria, test cases by category, slices with AFK or
HITL and their blockers, limits, the plan check in one line per severity, and the questions
it raised about *Decided*. Fix what the developer asks for. When they approve:

1. Create the branch from `origin/main` with `--no-track` (name from *Branch*; if that
   number is taken by now, take the next free one and update *Branch*), switch to it and
   push it with `git push origin <branch>`.
2. Set `Next action: /cw-slice 1`, commit `notes/<task>/plan.md`, and
   `notes/<task>/learning.md` if it exists, and push.

If the repository wants plans reviewed, open a draft pull request now instead, and start
slicing when it is approved.

End with: "`/clear`, then `/cw-slice 1`."
