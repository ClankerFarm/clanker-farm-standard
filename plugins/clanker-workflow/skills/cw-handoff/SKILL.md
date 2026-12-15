---
name: cw-handoff
description: End a session - write Next action, Done, decisions and open questions to notes/TASK/plan.md and three lines of learning to notes/TASK/learning.md; commits and pushes.
disable-model-invocation: true
argument-hint: ""
---

# /cw-handoff

Method inspired by Matt Pocock's public `handoff` and `retro`. `notes/<task>/plan.md` is
the only place the state is kept (on the Small track: the pull request description).

The notes are committed and written in English, and the repositories are public: write nothing in them you would not
publish, and never secrets, personal data or real names. If `notes/<task>/` is gone from
`main`, the task is done and `/cw-review` removed the notes: say so, and stop.

1. **Done:** one line per merged pull request, with its date. A commit that is not merged
   is not a line.
2. **Decided:** what, and the date. Nothing undecided is written as decided.
3. **Open questions,** each with a recommendation: in the open pull request's
   description, or under *Open questions* in the plan when none is open.
4. **`Next action:`** the first line under *What remains, in order*: one line a new
   session can start from with `/cw-resume` and nothing else, naming the command to run.
5. **Learning,** at most three dated lines appended to `notes/<task>/learning.md`, in
   the form `/cw-slice` and `/cw-trial` use (what happened, and what to do differently
   next time): review rounds, findings by class (form, consistency, logic, regression from
   a fix, tests), and one change to make next time.

Commit and push. If a pull request is open, ask for a review after the push. Then say:
"Run `/clear`. Next session: `/cw-resume`."
