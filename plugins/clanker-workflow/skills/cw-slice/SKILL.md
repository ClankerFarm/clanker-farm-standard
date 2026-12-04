---
name: cw-slice
description: Build one approved slice test-first, run it and check the behaviour for real, fix within the run limits, commit and push. Also runs a spike or fixes a bug at its root.
disable-model-invocation: true
argument-hint: "SLICE NUMBER | spike: ASSUMPTION | bug: DESCRIPTION"
---

# /cw-slice

Input: $ARGUMENTS

Method inspired by Matt Pocock's public `implement` and `tdd`: one slice, test first, loop
until the slice works, then stop. Green unit tests alone do not show that it works, so the
slice is also run for real.

## Entry

- Run `git fetch origin`, switch to the branch from `notes/<task>/plan.md` and run
  `git pull --ff-only`. If that fails, stop and ask.
- Read the slice, its test cases, its blockers and the run limits. Do not re-read the
  whole repository.
- A blocker that is not done stops the start. Say what is missing.
- A HITL slice: say so and wait for the developer's go before step 3.
- Show in at most five lines the plan and the files you will touch.

## The loop

1. **Test first.** Write tests for the slice's cases. Run them and show that they fail
   for the reason they name.
2. **Implement** the smallest change that makes them pass. Run the whole test suite, the
   formatter and the linter.
3. **Run it for real.** Start the app, script or service and try the slice's cases as a
   user would. Open any file it writes and read it back.
4. **Fix.** On a failure, find the cause against the agreed expectation, fix it, and run
   the failing case and its neighbours again. Never change an expected result to make a
   case pass.
5. **Slice review.** When the cases pass, run `git add -N .` so new files show, and start
   one sub-agent of a type without Edit or Write (`Explore`), never a fork, so it must
   start with no context from you. Its prompt holds only the slice and its cases from
   `notes/<task>/plan.md`, the path to `CLAUDE.md`, and the command `git diff HEAD`:
   none of your own reasoning. It reports with file:line and severity on four points:
   errors in the changed lines; files or behaviour outside the slice; a case without a
   test or manual check, or an expected result that was changed; a claim in a comment,
   message or note that nothing backs. Severity: **blocker** (wrong behaviour, a broken
   rule or a case not covered), **should fix**, **note**.
   If you fixed anything, run steps 2 and 3 again, then start one new reviewer of the
   same kind on the new diff. At most two reviews per slice. A finding you do not take gets a line under *Review* in
   `notes/<task>/plan.md`, with the evidence that refutes it: file:line, a run or the
   documentation. An opinion is not evidence.
6. **Commit and push** when the cases pass after the last fix and the last review has no
   blocker, with a message that says what the slice does, and with `Next action:` in
   `notes/<task>/plan.md` updated in the same commit. Never force-push.

## Stop and report when

- the third fix attempt on the same failure fails;
- the second slice review still finds a blocker;
- a file outside the slice must change, or the slice grows past its estimate;
- the change needs new permissions, network access or a new dependency not in the plan;
- real data seems necessary. Test data is always made up;
- a tool or platform behaves other than documented;
- the push is rejected, or the branch on origin has commits you do not have.

On a stop: commit nothing half-done, write what was tried and the exact next action, and
ask the developer.

## Lessons

When an assumption in the plan turns out wrong, a review finds a class of error, or the
slice stops, add one dated line to `notes/<task>/learning.md`: what happened, and what to
do differently next time. Commit it with the slice, or alone on a stop. On Small, which
has no `notes/`, put the line in the pull request description instead.

## Small

No plan file and no slice review: Small touches no behaviour, and `/cw-review small`
runs the deterministic checks. Run steps 1 and 2 for the files the change touches, then
commit and push.
If it turns out to touch behaviour, stop: the track is Normal. End with
`/cw-review small pr`.

## Spike (`spike: ...`)

The smallest end-to-end path on one made-up case that decides the assumption. No polish.
Write `notes/<task>/spike.md` with the commit, the result and a recommendation: go on,
change direction or stop. No slice review: a spike answers a question and its code is not
kept.

## Bug (`bug: ...`)

Reproduce it in a failing test. Name the class of the cause: parser or format, data,
platform or runtime, logic. Fix the cause, add the case and its neighbours as tests, and
grep for the same class elsewhere. Then run steps 5 and 6 of the loop, with the bug and its
cases in place of the slice.

## End

Report in at most six lines: done, the pushed commit, cases passed, deviations from the
plan. End with the next command: `/cw-slice <n>` for the next unblocked slice, or `/cw-trial`
when every slice is done.
