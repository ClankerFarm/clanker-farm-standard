# Learning

- 2026-12-07 — Slice 1: a subagent that calls no tool streams no messages of its own in `claude -p --output-format stream-json`; read its model from the result's `modelUsage`. A check that reads only the streamed messages reports a false failure.
- 2026-12-10 — Slice 2: with a severity scale of "the plan is wrong or cannot be followed", the reviewer rated a false line count `minor` because nothing depended on it yet. The scale now says a false statement about the code is a `blocker`. A test for an agreed severity must check the severity, not only that the finding exists.
- 2026-12-10 — Slice 2: a test for "no author reasoning in the reviewer's prompt" that grepped for words like `wrong` matched the skill's own fixed prompt. Match only tokens of the planted errors.
