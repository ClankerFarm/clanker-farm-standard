---
name: cw-grill
description: Start a task by grilling the developer in rounds over a design tree until every decision is settled, after a minimal read and a reuse search; writes the decisions to notes/TASK/plan.md. No code.
disable-model-invocation: true
argument-hint: "TASK DESCRIPTION"
---

# /cw-grill

Task: $ARGUMENTS

Goal: a shared understanding before any code, because rework is the most expensive part
of the work. Method inspired by Matt Pocock's public `grill-me`. Do not write code in this
command.

## 1. Read minimally

- `CLAUDE.md` is already loaded. Follow it; it prevails over this skill.
- The working tree must be clean: if `git status --porcelain` prints anything, stop and
  ask. Run `git fetch origin` and `git switch --detach origin/main`.
- If the task changes another repository, read the code on that repository's default branch
  before the first round, not only the installed app or its documentation. If there is no
  local copy, clone it into a temporary folder, only to read.
- Read the README of the affected part only. Grep earlier notes in `notes/` for the
  task's key terms and read only the matching sections.

## 2. Track

State the track and what decided it:

- **Small:** touches no behaviour: docs, comments, config with no runtime effect.
- **Normal:** everything else.
- **High risk:** Normal, plus any of: security, authentication or secrets; personal data;
  the code writes to, sends to or changes other systems; a new external surface (API,
  network access, permissions); production infrastructure; a new architecture.

## 3. Reuse before design

Grep the repository for existing solutions to each sub-problem, and run
`gh pr list --search <term>` for open pull requests that overlap. Output three short lists
with paths: A use as is, B copy with a test that it matches the original, C build new.

## 4. Grill in rounds

Map the task as a design tree: every decision branches into the decisions that hang off
it.

- Ask in rounds. A round is every decision whose prerequisites are settled. Number each
  question, give your recommended answer, and word it so that "yes" accepts it.
- Look up facts yourself, with tools or a read-only sub-agent. Ask the developer only for
  decisions.
- Cover at least: who uses it and for what; what it must never do; what is out of scope;
  which inputs it meets; when it must stop; what the output is and how it is checked; the
  riskiest assumption and how a spike can test it.
- Small: at most three questions in one round.
- Stop when no branch of the tree is left open. Summarise the decisions and ask the
  developer to confirm.

## 5. Write it down

After the confirmation, and not before:

- Write in English, like everything that ends up on GitHub.
- Name the branch `NNNN-name` with the next number, as the ClankerFarm working habits (`working-habits.md`) describe.
- **Normal and High risk:** write `notes/<task>/plan.md` with a header (*Branch*, *Goal*,
  *What remains, in order* with `Next action: /cw-plan` as its first line, *Out of scope*,
  *Done* empty) and under *Decided*: the track and its trigger first, then one line per
  decision with the date. End the file with *Plan check* and *Review*, both empty; they
  are filled by `/cw-plan` and `/cw-review`. Do not commit; `/cw-plan` commits.
- **Small:** a draft pull request description in English in the chat, with the decisions
  and the branch name, and `Next action: /cw-slice`. The Small track runs in one session from
  `/cw-grill` to `/cw-review small pr`.

End with one line: the next command to type.
