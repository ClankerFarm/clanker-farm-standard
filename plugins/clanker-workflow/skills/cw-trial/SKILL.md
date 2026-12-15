---
name: cw-trial
description: Run every test case end to end on HEAD, compare with the baseline, write the trial note and prepare the developer's manual check.
disable-model-invocation: true
argument-hint: "[runs per case]"
---

# /cw-trial

A trial shows what the whole thing does, on one commit. It runs after the last slice and
is the last test: every case in the plan, plus the existing tests as regression, against
the baseline. A slice tries only its own cases, so a regression shows here first.

1. Record `git rev-parse --short HEAD`. The working tree must be clean. The trial counts
   for this commit, and for a later one only if the diff since touches no code or tests.
2. Generate the made-up test data. Output and logs go outside the repository.
3. Run the whole test suite, then every case in the plan end to end, as a user would.
   Check facts against the expected results, not wording. Where a check would have to
   read free text, match only fixed wording the code itself produces and flag the rest
   for a person to read, instead of adding more patterns.
4. Compare with the baseline: the previous trial note, or the result on `main`.
5. Write `notes/<task>/trial.md` in English: the commit, a table of results, what the trial found,
   and *For later*. Mark a run lost to the platform as unsettled, not as a fault in the
   code. When the trial shows something about how we work (an assumption that was wrong,
   a class of fault the slices missed), add one dated line to `notes/<task>/learning.md`,
   creating it if needed: what happened, and what to do differently next time. Commit
   them with `Next action:` updated, and push.
6. **Prepare the manual check.** List in at most ten lines: the flagged results, one or
   two cases to try by hand, and the output files to open.

End with: "The manual check is yours. Then `/cw-review pr`, or `/cw-slice bug: ...`."
