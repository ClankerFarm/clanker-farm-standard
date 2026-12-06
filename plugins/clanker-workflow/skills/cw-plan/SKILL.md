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

## Approval

Show the plan as a short summary: criteria, test cases by category, slices with AFK or
HITL and their blockers, limits. Fix what the developer asks for. When they approve:

1. Create the branch from `origin/main` (name from *Branch*; if that number is taken by now,
   take the next free one and update *Branch*), switch to it and push it.
2. Set `Next action: /cw-slice 1`, commit `notes/<task>/plan.md` and push.

If the repository wants plans reviewed, open a draft pull request now instead, and start
slicing when it is approved.

End with: "`/clear`, then `/cw-slice 1`."
