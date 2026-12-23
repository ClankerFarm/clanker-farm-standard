---
name: cw-review
description: Check a change before and in its pull request - deterministic checks, the built-in code-review for bugs, an independent cw-reviewer on five axes, then, with "pr", the pull request and its review rounds. Never merges unless asked.
disable-model-invocation: true
argument-hint: "[small] [pr]"
---

# /cw-review

Input: $ARGUMENTS. Base: `origin/main`. `small` runs step 2 at `medium`,
skips step 3 and combines with `pr`.

Method inspired by Matt Pocock's public `code-review`, read from a fresh context. Every
finding is fixed in this pull request or refuted with evidence: `path:line`, a run, or the
documentation. An opinion is not evidence.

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

## 2. Bug review (built-in `/code-review`)

Commit first. Then run Claude Code's built-in skill `code-review` with the arguments
`high origin/main...HEAD`, or `medium origin/main...HEAD` on `small`. Always give the level:
without one it reuses the last level typed. Do not pass `--comment` or `--fix`, and never
choose `max` or `ultra` yourself. For a large or risky change, suggest that the developer
starts `/code-review ultra`.

Check each finding against the code. Fix those that hold and run step 1 again. Under
*Review* in `notes/<task>/plan.md`, write the line
`Bug review: <level> at <commit it read>, <n> findings`, and one line with evidence for
each finding you refute. Commit this with the fixes. On `small`, which has no plan, the
closing table holds the first line, and the refuted findings go in the pull request
description under open questions, or below the closing table when `pr` is not given.

A fix that touches code or tests makes the trial stale: except on `small`, which has no
trial, stop here, with `/cw-trial` as the next command and `/cw-review` again after it.

Run the bug review once per task. When *Review* already has a `Bug review:` line, skip
this step, also after fixes from a review or a trial, which step 3 reads. Run it again
only when a new numbered slice is committed after the commit that added the last such
line. On `small`, run it once each time `/cw-review small` is started, and not again for
its own fixes. If the skill is not available, say so in the closing table and go on.

## 3. Independent review (not on `small`)

The agent cannot run git. Commit first, since the diff shows only what is committed, then
write the commits and the whole diff from the base to a file outside the repository,
overwritten each round:
`{ git log --stat origin/main..HEAD; git diff origin/main...HEAD; } > "$TMPDIR/cw-review-<task>.diff"`.
The commits let it check that the trial holds for HEAD. Start the agent `cw-reviewer`
(never a fork) with this prompt and nothing else, so that none of your reasoning reaches it:

> Review the diff in `<absolute path of the diff file>` against the plan
> `<absolute path of notes/<task>/plan.md>`, in the repository `<absolute path>`.
> Report findings on five axes:
> 1. **Standard:** against `CLAUDE.md` and the README.
> 2. **Specification:** each acceptance criterion met, nothing out of scope added.
> 3. **Safety:** secrets, data, permissions, new surfaces, input handling.
> 4. **Runtime evidence:** a trial in `notes/<task>/` that holds for HEAD (its commit is
>    HEAD, or the diff since touches no code or tests). A missing trial is a blocker.
> 5. **Correctness:** errors in the changed lines: logic, edge cases, error handling, and
>    callers the change breaks.
>
> The lines under *Review* in the plan are findings already answered. Raise one again only
> with evidence that its answer is wrong. No taste and no performance nits. Give each
> finding a severity (`blocker`: wrong, out of scope, unsafe or without a trial; `major`:
> should be fixed in this pull request; `minor`: polish) and its evidence: `path:line`, the
> plan's section, or a documented fact.

A missing trial makes the next command `/cw-trial`. A finding is a sample of a class: fix
every instance. A finding you do not take is refuted with evidence in one line under
*Review* in `notes/<task>/plan.md`.

## 4. The pull request (`pr`)

Only after steps 1 to 3 are clean, and the developer has done the manual check:

- Open it with `gh pr create --base main`. Title, description, commit messages and
  replies in review threads are in English. The description opens with what the change
  does, in a sentence that makes sense without context, then open questions. Nothing
  about its review, except the findings refuted on `small`. One paragraph per line. Read it
  back after opening.
- Review rounds: ask for one automated review after each push. When it comes back, fix
  each finding that holds, refute the others with evidence in their thread, resolve the
  threads the automated reviewer opened, push and ask again. A thread a colleague opened
  is answered but left for them to resolve. Report each round in a few lines.
- No automated review (none configured, the host has none, or the request is not
  registered on the pull request): each round is instead a new `cw-reviewer` as in step 3,
  on a new diff file of the whole diff from the base. The first round is step 3 itself
  when nothing was pushed since. Write each round's findings and answers under *Review*
  in `notes/<task>/plan.md`, and commit them with the round's fixes. Post them to the pull
  request only when the developer asks.
- Stop at a review with no findings, or after three rounds. The review after the third is
  answered but not fixed: ask the developer whether to end, take one more round, or split
  the pull request. Do not push after the last round unless they say so.
- Merge only when the developer asks, CI is green, and the last review read the last
  commit.
- **The task's last pull request** (nothing left under *What remains* but this merge): when
  the developer asks to merge, first show the lines in `notes/<task>/learning.md`, if it
  exists, and propose which to add to `docs/lessons.md` in the ClankerFarm standard
  (`ClankerFarm/clanker-farm-standard`). Read that file first, and follow the points at its
  top:
  `gh api repos/ClankerFarm/clanker-farm-standard/contents/docs/lessons.md -H 'Accept: application/vnd.github.raw'`.
  Propose only lessons that help in other projects. For one that is already there from
  another project, propose to add this project to it, and to make it a rule. When an entry
  only says "private project", ask the developer whether it is another one. If the file
  cannot be read, say so, and propose no rule. The developer decides. A lesson taken is added
  to that file, and a rule taken is changed where `CLAUDE.md` in that repository says, in a
  pull request there. That repository is public: from a private one, the name and subject must
  stay out of the file, the branch name, the commits and the pull request. Then commit
  `git rm -r notes/<task>/` with the message "Remove notes for <task>: task done" and push.
  Git history keeps the notes. The commit touches no code or tests, so the last review and
  the trial still hold; wait for CI, then merge.

End with a short table (check, result, fixed, left) and the next command.
