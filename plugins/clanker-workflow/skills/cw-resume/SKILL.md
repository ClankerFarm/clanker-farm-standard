---
name: cw-resume
description: Resume a task in a fresh session - read Next action in notes/<task>/plan.md and say which skill to run next, in at most five lines.
disable-model-invocation: true
argument-hint: "[task name, optional]"
---

# /cw-resume

Task: $ARGUMENTS (default: the task of the current branch).

Goal: the cheapest possible start of a session. Do not write code or files.

1. `CLAUDE.md` is already loaded. Follow it.
2. Find the plan: `git branch --show-current`, then grep the line *Branch* in
   `notes/*/plan.md` for the branch or the argument. Read that file only. If HEAD is
   detached and an uncommitted `plan.md` exists, `/cw-grill` wrote it: the next command is
   `/cw-plan`.
3. Report in at most five lines:
   - the task, its track and the branch;
   - what is done since `Next action:` was written, from `git log --oneline`;
   - the `Next action:` line as written;
   - anything that blocks it, such as an open pull request (`gh pr list --head <branch>`);
   - the next command to type.
4. If there is no plan, look for an open pull request from the branch: on the Small track
   its description holds the state. Otherwise recommend `/cw-grill <task>`.

Then stop and wait.
