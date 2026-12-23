# Lessons

Good practice learned in ClankerFarm projects, for the next project to use where it fits. These are
not rules: the rules are in [github-standard.md](github-standard.md) and
[working-habits.md](../plugins/clanker-workflow/working-habits.md).

- `/cw-plan` reads this file before it writes a plan.
- `/cw-review` proposes new lines from `notes/<task>/learning.md` before a task's notes are deleted,
  and the developer decides which are added.
- Add only what helps in other projects: what to do, and in a sentence what happened. This file is
  public: no secrets, personal data or real names, and nothing that shows the name or subject of a
  private repo. Write "private project" there instead. The same goes for the branch, the commits and
  the pull request that add it.
- When a lesson turns up again in another project, add that project to it, and propose it to the
  developer as a rule.

## Planning a change

- **List what disappears.** When a change removes or replaces a mechanism, list everything it gave,
  and decide on each before the code is written. *Dialogs were freed from their main window, and only
  after two trials was it seen that they then fell behind it.* (siril, 2026-12)

## Testing

- **Test every state.** Run a case in each state the thing can be in, and twice in one session: once
  on something new and once on something used before. *Minimized and reused windows had faults that
  several trials missed.* (siril, 2026-12)
- **Use the real thing in the trial.** A simulated run finds faults faster, but does not replace real
  use. Say what the simulation does not cover. *Checks with a debugger, synthetic keys and a test
  library passed cases that failed with real clicks and keys.* (siril, 2026-12)

## Finding a cause

- **Log before naming the cause.** Record where the unwanted effect comes from before a cause is
  written down. *A trial guessed why a minimized dialog came back, and a log of the calls showed
  another cause.* (siril, 2026-12)
