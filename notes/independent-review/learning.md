# Learning

- 2026-12-07 — Slice 1: a subagent that calls no tool streams no messages of its own in `claude -p --output-format stream-json`; read its model from the result's `modelUsage`. A check that reads only the streamed messages reports a false failure.
