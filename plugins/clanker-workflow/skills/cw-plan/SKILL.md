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

## Write in `notes/<task>/plan.md`

1. **Acceptance criteria** as observable behaviour. Each is checked by a test or a script,
   or by the developer by name, never by "looks good".
2. **Test cases.** Made-up data only. For each case: what it tests and the expected
   result, agreed now, before any code. Cover what applies:
   - normal cases and the variants of the input;
   - must-fail cases: missing, invalid, ambiguous or conflicting input;
   - security: bad input, permissions, secrets never logged;
   - the output read back (the file opened, the response parsed), not only a return code;
   - regression: existing tests, run by `/cw-trial`.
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

Before you show the plan, start one sub-agent of a type without Edit or Write
(`Explore`), never a fork. Its prompt holds only the path to `notes/<task>/plan.md` and
the path to the code the plan is about: none of your own reasoning. It reports with
evidence (file:line, or the section of the plan) and severity (**blocker**: the plan
cannot be followed or a case cannot pass; **should fix**; **note**) on four points:

1. **Facts:** each statement about the code (file, line, count, name, behaviour) checked
   against the code, with the right value where it is wrong.
2. **Traceability:** each criterion has a test case, each test case belongs to a slice,
   and `Blocked by:` matches what the slices need.
3. **Testability:** each criterion and expected result can be observed and has one reading.
4. **Assumptions:** each statement about a platform or library is marked verified (with
   the source) or unverified. An unverified one that a slice depends on is tested by an
   earlier slice or a spike.

Fix the blockers and what should be fixed. A fix that changes a line under *Decided* is a
question for the developer, asked as `/cw-grill` does, not a fix you make. Write the
check's result under *Plan check* in the plan, one line each for what was fixed and what
was left, with the evidence. A class of mistake the check found gets one dated line in
`notes/<task>/learning.md`.

## Approval

Show the plan as a short summary: criteria, test cases by category, slices with AFK or
HITL and their blockers, limits. Fix what the developer asks for. When they approve:

1. Create the branch from `origin/main` (name from *Branch*) and switch to it.
2. Set `Next action: /cw-slice 1`, commit `notes/<task>/plan.md` and
   `notes/<task>/learning.md` if it exists, and push.

If the repository wants plans reviewed, open a draft pull request now instead, and start
slicing when it is approved.

End with: "`/clear`, then `/cw-slice 1`."
