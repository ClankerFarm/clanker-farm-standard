---
name: cw-review
description: Check a change before and in its pull request - deterministic checks, a fresh-context review on four axes, then, with "pr", the pull request and its review rounds. Never merges unless asked.
disable-model-invocation: true
argument-hint: "[small] [pr]"
---

# /cw-review

Input: $ARGUMENTS. Base: `origin/main`. `small` skips step 2 and combines with `pr`.

Method inspired by Matt Pocock's public `code-review`, read from a fresh context. Every
finding is fixed in this pull request or answered with the evidence that refutes it:
file:line, a run, or the documentation. An opinion is not evidence.

## 1. Deterministic checks (always)

- Formatter in check mode, linter and the whole test suite.
- Grep the change for secrets, tokens, `.env` content, personal data and real names.
  Read the metadata of changed binary files (Office documents, PDFs, images) for names
  and paths.
- For each rule, list or statement the change alters, grep every other place that says
  the same, README and `CLAUDE.md` included, and correct them.
- Each promise word added (ensures, guarantees, prevents, cannot, always, never, blocks)
  names what enforces it, or becomes "must" or "should".

If a secret is found: stop, tell the developer at once, revoke it first, and do not
rewrite history before the developer decides.

## 2. Fresh-context review (not on `small`)

Start one sub-agent of a type without Edit or Write (`Explore`), never a fork, with the
diff range and `notes/<task>/plan.md`, its *Review* lines from the slice reviews included.
Your prompt holds none of your own reasoning. A finding already refuted under *Review* is
raised again only with evidence that the refutation is wrong. It reports with file:line
and severity (blocker, should fix, note) on four axes:

1. **Standard:** against `CLAUDE.md` and the README.
2. **Specification:** each acceptance criterion met, nothing out of scope added.
3. **Safety:** secrets, data, permissions, new surfaces, input handling.
4. **Runtime evidence:** a trial that holds for HEAD (its commit is HEAD, or the diff
   since touches no code or tests). A missing trial is a blocker: the next command is
   `/cw-trial`.

No taste and no performance nits. A finding is a sample of a class: fix every instance.
A finding you do not take becomes a line under *Review* in `notes/<task>/plan.md`, with
the evidence that refutes it. On `small`, which has no plan, it goes in the pull request
description under open questions.

## 3. The pull request (`pr`)

Only after steps 1 and 2 are clean, and the developer has done the manual check:

- Open it with `gh pr create --base main` (on GitLab: `glab mr create`, to the branch
  the plan names). The description opens with what the change does, in a sentence that
  makes sense without context, then open questions. Nothing else about its review. One
  paragraph per line. Read it back after opening.
- Review rounds: ask for one automated review after each push. When it comes back, fix
  each finding that holds, answer the others in their thread with the evidence, resolve the
  threads the automated reviewer opened, push and ask again. A thread a colleague opened
  is answered but left for them to resolve. Report each round in a few lines.
- No automated reviewer (the host has none, such as GitLab, or the request is not
  registered on the pull request): each round is instead a new reviewer as in step 2, on
  the whole diff from the base. The first round is step 2 itself when nothing was pushed
  since. Write each round's findings and answers under *Review* in
  `notes/<task>/plan.md`. Post them to the pull request only when the developer asks.
- Stop at a review with no findings, or after three rounds. The review after the third is
  answered in its threads but not fixed: ask the developer whether to end, take one more round, or split
  the pull request. Do not push after the last round unless they say so.
- Merge only when the developer asks, CI is green, and the last review read the last
  commit.
- **The task's last pull request** (nothing left under *What remains* but this merge): when
  the developer asks to merge, first show the lines in `notes/<task>/learning.md` and
  propose which should become rules in the ClankerFarm standard (the repository
  `ClankerFarm/clanker-farm-standard`). The developer decides. A rule taken is changed
  there, in its own pull request, following that repository's `CLAUDE.md`. Then commit
  `git rm -r notes/<task>/` with the message
  "Remove notes for <task>: task done" and push. Git history keeps the notes. The commit
  touches no code or tests, so the last review and the trial still hold; wait for CI, then
  merge.

End with a short table (check, result, fixed, left) and the next command.
