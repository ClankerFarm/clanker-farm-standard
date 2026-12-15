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

- The working tree must be clean, so that the slice review sees only this slice: if
  `git status --porcelain` prints anything, stop and ask.
- Run `git fetch origin`, switch to the branch from `notes/<task>/plan.md` (with
  `git switch -c <branch> --no-track origin/<branch>` if it is only on origin) and run
  `git pull --ff-only origin <branch>`. If that fails, stop and ask.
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
5. **Slice review.** When the cases pass, run `git add -A` and write the staged diff, new
   files included, to a file outside the repository:
   `git diff --cached > "$TMPDIR/cw-review-<task>.diff"`, overwritten each round. Start the
   agent `cw-reviewer` (never a fork) with this prompt and nothing else, so that none of
   your reasoning reaches it:

   > Review the diff in `<absolute path of the diff file>` for slice `<n>` of the plan
   > `<absolute path of notes/<task>/plan.md>`, in the repository `<absolute path>`.
   > Files under `notes/<task>/` belong to every slice.
   > Report findings on four points: errors in the changed lines (logic, edge cases, error
   > handling, callers the change breaks); files or behaviour outside the slice; a case of
   > the slice without a test or a run, or an expected result that was changed; a claim in
   > a comment, message or note that nothing backs. Give each finding a severity
   > (`blocker`: wrong, outside the slice, or a case not shown; `major`: should be fixed
   > in this slice; `minor`: polish) and its evidence: `path:line`, the plan's section, or
   > a documented fact.

   Fix each blocker and major as a fix attempt under the run limits, run the cases again,
   and write a new diff file for a second review. Allow at most two reviews per slice: a
   blocker in the second review stops the slice. A finding you do not take is
   refuted with evidence (`path:line`, a run or documentation; an opinion is not evidence)
   in one line under *Review* in `notes/<task>/plan.md`.
6. **Commit and push** when the cases pass and no blocker is open, with a message in
   English that says what the slice does, and with `Next action:` in
   `notes/<task>/plan.md` updated in the same commit. Never force-push.

## Stop and report when

- the third fix attempt on the same failure fails;
- a file outside the slice must change, or the slice grows past its estimate;
- the change needs new permissions, network access or a new dependency not in the plan;
- real data seems necessary. Test data is always made up;
- a tool or platform behaves other than documented;
- the push is rejected, or the branch on origin has commits you do not have.

On a stop: commit nothing half-done, write what was tried and the exact next action, and
ask the developer.

## Lessons

When an assumption in the plan turns out wrong, a review finds a class of error, or the
slice stops, add one dated line to `notes/<task>/learning.md`, creating it if needed: what
happened, and what to do differently next time. Commit it with the slice, or alone on a
stop.

## Small

No plan file and no slice review. Run steps 1 and 2 for the files the change touches,
then commit and push.
If it turns out to touch behaviour, stop: the track is Normal. End with
`/cw-review small pr`.

## Spike (`spike: ...`)

The smallest end-to-end path on one made-up case that decides the assumption.
No polish and no slice review.
Write `notes/<task>/spike.md` in English with the commit, the result and a recommendation: go on,
change direction or stop.

## Bug (`bug: ...`)

Reproduce it in a failing test. Name the class of the cause: parser or format, data,
platform or runtime, logic. Fix the cause, add the case and its neighbours as tests, and
grep for the same class elsewhere. Commit with the slice review of step 5.

## End

Report in at most six lines: done, the pushed commit, cases passed, deviations from the
plan. End with the next command: `/cw-slice <n>` for the next unblocked slice, or `/cw-trial`
when every slice is done.
