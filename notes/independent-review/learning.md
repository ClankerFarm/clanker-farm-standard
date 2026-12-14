# Learning

- 2026-12-07 — Slice 1: a subagent that calls no tool streams no messages of its own in `claude -p --output-format stream-json`; read its model from the result's `modelUsage`. A check that reads only the streamed messages reports a false failure.
- 2026-12-10 — Slice 2: with a severity scale of "the plan is wrong or cannot be followed", the reviewer rated a false line count `minor` because nothing depended on it yet. The scale now says a false statement about the code is a `blocker`. A test for an agreed severity must check the severity, not only that the finding exists.
- 2026-12-10 — Slice 2: a test for "no author reasoning in the reviewer's prompt" that grepped for words like `wrong` matched the skill's own fixed prompt. Match only tokens of the planted errors.
- 2026-12-10 — Slice 3: `git add -A` for the review diff would have swept in someone else's uncommitted change; `/cw-slice` now needs a clean working tree at entry. The first reviewer also called `learning.md` "outside the slice"; the prompt now says `notes/<task>/` belongs to every slice.
- 2026-12-10 — Slice 3: a headless `claude -p` session sets its own `TMPDIR` and sandbox. A test must read the diff file's path from the reviewer's prompt, and a local `origin` must sit inside the repository directory to be writable.
- 2026-12-14 — Slice 4: the first `/cw-review` reviewer could not tell which commit the trial covered, because it cannot run git and got only the diff. The diff file now starts with `git log --stat`. A read-only reviewer needs every fact it is asked to check written into what it reads.
- 2026-12-14 — Slice 4: a toy whose planted error the author's own step 1 catches never reaches step 2. Plant an error that only the step under test can see (here: a file outside the slice's scope).
