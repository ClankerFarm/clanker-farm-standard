# Working habits for Claude in ClankerFarm repos

## Actions that need a question first

- Ask before what is hard to undo or visible outside: a push to `main`, a merge, deleting
  a repo or branch, changing settings, publishing.
- Commit and push only when asked to. Create a branch first if you are on `main`.
- Never secrets in commands, files or replies.
- No `--no-verify` unless you are asked to.
- Releases are made only by GitHub Actions. Claude must not make releases by hand, set
  secrets or change organization settings; the developer does that. The guard hook stops
  `gh release create`, `gh secret set` and `gh api` calls that write. A private key is
  created and set by the developer in their own terminal, and Claude must never see it.
- If the guard hook stops a command: say what the developer must do themselves. Do not try a workaround.
- If a push is rejected for a missing token scope: say so and ask the developer to run
  `gh auth refresh -s <scope>`. Do not switch credential helper to get around it.

## Planning

- If a task changes another repository, read the code on its default branch before the first
  round of questions, not only the installed app or its documentation.
- A plan says which automated review and which CI jobs run where the branch is pushed, and names
  the manual check for what does not run there.

## Check the effect

- Read the state back after a change. A return code is not proof.
- Before you call a failure old or unrelated to the change: run `git fetch origin` and the same
  check on `origin/main`, and say what it gave.
- After a review request: check that the review was actually registered on the PR. A
  request can succeed and do nothing when a quota is used up.

## Language

- Everything that ends up on GitHub is in English: code, comments, docs, templates, script
  output, PRs and issues, and notes in `notes/<task>/` (plan, trial, spike, learning). Chat
  with the developer may be in any language.

## PRs

- PRs are written in English: title, description, commit messages and replies in review threads.
  Title and description become the squash commit on `main`.
- PRs are merged with squash. Exception: in a copy of someone else's project (`rulesets/upstream-copies.txt`)
  a PR that brings in changes from upstream is merged with a merge commit.

## Review rounds

- Every finding is fixed or refuted with evidence: `path:line`, a run or documentation. An
  opinion is not evidence. A refuted finding is raised again only with evidence against the
  refutation.
- Independent checks during the work: the read-only agent `cw-reviewer` checks the plan in
  `/cw-plan`, each slice's diff before its commit in `/cw-slice`, and the whole change in
  `/cw-review`. Its prompt must hold only paths and the questions, not the author's
  reasoning.
- Bug review: `/cw-review` runs the built-in `/code-review` once per task, at `high`, or at
  `medium` on a small change, before `cw-reviewer` reads the whole change. Only the developer
  starts `max` or `ultra`.
- One automated review per push. Fix findings that hold, refute the others with evidence in
  the thread, resolve the threads the automated review opened, push and ask for the next one.
- No automated review registered: each round is a new `cw-reviewer` on the whole diff from
  the base, with findings and answers under *Review* in `notes/<task>/plan.md`. They are
  posted to the PR only when the developer asks.
- A thread from a colleague is answered, but resolved by the colleague.
- After the third round: answer the findings without pushing, and ask whether to end, take one
  more round or split the PR. The last review must have read the last commit before merge.

## One file, one branch

- Branches are named `NNNN-name`: four digits, a hyphen, and a name of lowercase letters a-z, digits and
  hyphens, e.g. `0003-new-menu`. The number counts per repo from `0000`, and each new branch gets
  the next number. Exception: branches Dependabot creates. The CI check `ci` stops a PR with a wrong name or
  a number used before. Find the name like this, in the repo, before the branch is created:

  ```bash
  latest=$( { git ls-remote --heads origin | sed 's|.*refs/heads/||'
             gh api "repos/{owner}/{repo}/pulls?state=all&per_page=100" --paginate --jq '.[].head.ref'
           } | grep -oE '^[0-9]{4}-' | tr -d - | sort -n | tail -1 || true)
  printf '%04d-%s\n' "$(( ${latest:+10#$latest + 1} ))" NAME
  ```

  Create the branch and push it at once, so the number is taken before anyone else works out theirs.

- The sandbox may refuse writes to `.git/config`, so do not let git save tracking there: create
  the branch with `git switch -c <branch> --no-track origin/main` (from `origin/<branch>` when it
  is on origin but not here), push with `git push origin <branch>` (no `-u`) and pull with
  `git pull --ff-only origin <branch>`. Read it back with `git branch --show-current` and
  `git ls-remote origin refs/heads/<branch>`.

- Run a task as one branch with slices one after another. Parallelize only with
  sub-agents that read, and independent test runs. If you propose parallel branches: state
  the cost in PRs and review rounds against the time saved.
- When a plan is approved: clean up merged branches, update `main`, start a new session, and create
  the implementation branch from the `main` that contains the plan.

## Notes in `notes/`

- The workflow commits plan, trial and learning in `notes/<task>/` at the root of the repo.
- In a public repo the notes are public: no secrets, personal data, real names
  or anything you would not publish. The same in a private repo, because it may become public.
- Lessons go to `notes/<task>/learning.md`, one dated line when an assumption was wrong, a
  review found a class of error, a slice stopped, or a trial showed something about how we
  work.
- When the task's last PR is to be merged, `/cw-review` first proposes which lines in
  `learning.md` are added to `docs/lessons.md` in this standard, and the developer decides. Then
  `notes/<task>/` is deleted in a commit of its own in that PR. Git history keeps the notes.
- `docs/lessons.md` holds good practice, not rules. `/cw-plan` reads it. A lesson is proposed as a
  rule only when it turns up again in another project.

## Data and notebooks

- Raw data in `data/raw/` must not be changed. Data in git only by the rules in
  `docs/github-standard.md` (no personal data, a shareable license, under about 50 MB).
- Notebooks are committed without output. If CI fails on that, run `nbstripout` on the file.

## Tests

- Each `/cw-slice` tests its own cases. `/cw-trial` is the last test, the whole solution end to
  end, with existing tests as regression. Regression is not a slice of its own.
- If a test must read free text (LLM answers, hand-written log messages): match only fixed wording
  the code itself produces, mark the place in the code as prose reading, and flag the rest for a person.
  Propose this before the third patch to the same regex.
- Before you write a check that searches a file or a text: read what it will search. Match only what
  the test itself planted, not words that also stand in the surrounding text.
