# GitHub standard for ClankerFarm

Applies to every repo in the organization. The organization is on GitHub Free; where something only
works on public repos, it says so. `scripts/audit-repo.sh` checks the items marked ✓.

## Principles

- **Keep it simple.** Few parts, few dependencies. Use what the project already uses.
- **Automate what repeats.** Formatting, tests and dependency updates are run
  by CI.
- **Small deliveries, often.** One change per branch, small PRs.
- **A claim points to what enforces it.** "Prevents", "ensures", "never" in code or
  documentation must point to a check, a ruleset or a test. Otherwise it is a rule
  ("must").

## Accounts and access

- Two-factor sign-in on for all members, preferably a passkey. The organization requires 2FA ✓; the
  requirement is turned on by an owner only once `orgs/ClankerFarm/members?filter=2fa_disabled` is empty, so nobody
  is locked out.
- Tokens are *fine-grained*, apply only to the repos they are needed for, and have an expiry date.
- `gh` stores the sign-in in the operating system's keychain.
- The Claude GitHub app has access to every repo in the organization. What stops Claude
  from doing harm is rulesets (only in public repos on Free), environment `release`,
  the guard hook, and that secrets and organization settings are changed only by an owner.

## Secrets

- Never in a repo, an issue, a PR, a release, a log or on the command line.
  Git history keeps a deleted file.
- Stored in *Actions secrets*, in the keychain locally, or in `.env` listed in `.gitignore`.
- Passed via an environment variable, a file or standard input: `gh secret set NAME < file`.
- If a secret has leaked: revoke it first, clean up afterwards.

## Data

- No personal data in a repo, not even as an example. Test data is made up, not real
  data with swapped names.
- Data may be in git when all of this holds: no personal data, the license allows sharing,
  the files are under about 50 MB, and raw data lies untouched in `data/raw/`. Otherwise the data lives
  outside git, and `README.md` says where and how to get it.
- Derived data is regenerated from the code and not committed.
- The history follows the repo: if a private repo becomes public, everything ever
  committed becomes public.
- Notebooks are committed without output (`nbstripout`); CI in the research template stops one with output.
- Logs do not belong in git.

## Repos and license

- Small projects live in [ClankerFarm/prosjekter](https://github.com/ClankerFarm/prosjekter),
  one per folder with its own `README.md` and `ci.sh`. A project gets a repo of its own only when something is
  bound to the repo, for example an app that updates itself from the repo's releases
  (ExcelKeyTips).
- Apps and small projects are public. Then ruleset and secret scanning apply on Free too.
- Research lives in private repos of its own, one per project (template: `templates/research/`).
  Light workflow: pushing straight to `main` is fine, and there is no ruleset (needs a
  Team plan). `gitleaks` in CI replaces secret scanning.
- `clanker-farm-standard` is public.
- License for apps and small projects: PolyForm Strict 1.0.0 with ClankerFarm as
  licensor (`templates/app/LICENSE.md`). Others may download and use, not change
  or share further. Research code gets a license when it is published.
- Releases in a repo with several projects are tagged `<project>-vX.Y.Z`.
- A new repo of its own is made with `scripts/new-repo.sh NAME`: the templates, the first push and the settings in
  one.
- **Exception, copy of someone else's project** (for example siril, a copy of Siril under GPL-3), listed in
  `rulesets/upstream-copies.txt`:
  - the upstream license and the upstream default branch are kept, so changes can be sent back.
    Do not switch to PolyForm;
  - merge commit is allowed in addition to squash, and the ruleset does not require linear history.
    Changes from upstream are brought in with a PR merged with a merge commit, so their
    history comes along. Our own changes should be squashed as usual; the ruleset allows both, so it
    is up to whoever merges;
  - the rest of the ruleset applies: a PR is required, the status check `ci`, no force push or deletion.
  `apply-repo.sh` and `audit-repo.sh` read the list and set and check the exception. The rest of
  the standard applies.

## Contents of every repo ✓

Templates: `templates/app/` for apps and public repos, `templates/research/` for
research. A repo from `templates/app/` without releases deletes `dependabot.yml`.

- `README.md`: what it is, how to build, test and run it, which formatter. In research also where
  the data is.
- `.gitignore` that covers `.env`, build folders, editor files and local data.
- `CLAUDE.md`.
- `.github/workflows/ci.yml`. Private repos: with a `gitleaks` job.
- Apps with releases: `.github/dependabot.yml`.
- Public repos: `LICENSE.md` (PolyForm Strict) and `SECURITY.md`.

## The organization

Set once in the organization's settings on GitHub, so new repos start right even
before `apply-repo.sh` has run:

- *Settings → Code security → Configurations:* apply *GitHub recommended* to all repos and set
  it as the default for new repos (Dependabot, secret scanning, push protection).
- *Settings → Actions → General → Workflow permissions:* *Read repository contents*, and turn off
  *Allow GitHub Actions to create and approve pull requests*.
- `scripts/audit-org.sh` checks every repo that is not archived. Run it when a repo has been
  added, and otherwise now and then.

## Repo settings ✓

| Setting | Value |
|---|---|
| Default branch | `main` |
| Merge methods | squash only (upstream copies: also merge commit) |
| Squash commit | title from PR title, message from PR description |
| Delete branch after merge | on |
| Suggest updating PR branch | on |
| Wiki, Projects | off if not used |

## Ruleset for `main` and `beta` ✓ (public repos on Free only)

`rulesets/main.json`: PR required, 0 approvals, all conversations resolved, squash only, no
force push or deletion, linear history, no bypass. The status check `ci` is added
once the workflow has run once. If the branch `beta` exists, it gets a ruleset of its own with the same
rules. For upstream copies linear history is removed, and merge commit is allowed in the PR rule.

## Releases ✓ (repos with releases)

- Releases are made only by GitHub Actions, in a job with `environment: release`. The environment
  allows only the branches `main` and `beta`, so a workflow changed on another branch does not get
  secrets. No manual approval.
- *Immutable releases* is on: a published release cannot be changed.
- `release.yml` has no `workflow_dispatch`, pins all actions to a full SHA, uses
  `persist-credentials: false`, and passes `${{ … }}` to scripts only via `env:`.
- An app that updates itself installs only files with a valid signature. ExcelKeyTips
  uses Ed25519; the private key is a secret in the environment `release` with a backup copy in the
  password manager, the public key is built into the app. Routine and rotation:
  ExcelKeyTips' `SECURITY.md`.

## Security features ✓

- Dependabot alerts and security updates: on (all repos).
- Dependabot version updates, weekly: only for apps with users (repos with releases).
- Secret scanning and push protection: on (public repos). Private repos: `gitleaks` in CI.
- Private vulnerability reporting: on (public repos).
- CodeQL default setup: on public repos with code CodeQL supports.

## GitHub Actions

- `GITHUB_TOKEN` is read-only by default ✓, and Actions cannot approve PRs ✓.
- Every workflow sets `permissions:` explicitly, as narrow as possible.
- Every job has `timeout-minutes`.
- Third-party actions are pinned to a full SHA with the version as a comment. Dependabot updates
  them where it is turned on. Binaries downloaded in a job (such as
  `gitleaks`) are pinned to a version and checked against SHA-256. Python tools (`ruff`, `pytest`)
  are installed with `pip` without a pin in the templates; an app with users pins them in a
  `requirements` file that Dependabot updates.
- `pull_request`, never `pull_request_target`.
- Secrets are never written to the log.

## Workflow

- One branch per change, one PR per branch, with `main` as the base.
- Branches are named `NNNN-name` (e.g. `0003-new-menu`): four digits that count per repo from `0000`,
  then lowercase letters a-z, digits and hyphens. Branches from Dependabot are exempt.
  `scripts/next-branch.sh NAME` gives the next name. The step `grennavn` in `ci` stops a PR with a wrong
  format or a number used by another PR ✓.
- A plan says which automated review and which CI jobs run where the branch is pushed, and
  names the manual check for what does not run there.
- The PR description starts with what the change does, in a sentence that makes sense without
  context.
- Everything that ends up on GitHub is in English: code, comments, docs, templates, script
  output, PRs and issues, and notes in `notes/<task>/` (plan, trial, spike, learning). Chat
  with the developer may be in any language.
- PRs are written in English: title, description, commit messages and replies in review threads.
  Title and description become the squash commit on `main`.
- Formatter and tests locally before a PR. A failure is called old only after the same check
  on an updated `origin/main` has failed too.
- Go through your own change: secrets, data, tests and documentation updated, the same
  mistake elsewhere.
- Independent checks during the work: the read-only agent `cw-reviewer` in the plugin
  checks the plan, each slice before its commit, and the whole change before the PR.
- Bug review before the PR: Claude Code's built-in `/code-review`, once per task, at `high`, or
  at `medium` on a small change. Only the developer starts `max` or `ultra`.
- Review: one automated review per push; with none registered, a new `cw-reviewer` per round
  on the whole diff from the base. Each finding is fixed or refuted with evidence (`path:line`,
  a run or documentation; an opinion is not evidence). Stop when a review finds nothing, or
  after three rounds.
- Comments from a colleague are resolved by the colleague, not by the one who answers.
- Merge only when CI is green and the last review has read the last commit.
- Notes from the workflow are committed in `notes/<task>/`, and are public in a public
  repo. Lessons go to `notes/<task>/learning.md` as they happen; before the notes are deleted
  in the task's last PR, the developer decides which are added to [lessons.md](lessons.md), as good
  practice and not as rules. Git history keeps the notes.
- Research repos: pushing straight to `main` is fine; a PR when you want a review.

## Rules for Claude

In `plugins/clanker-workflow/working-habits.md`. Every member installs the plugin
`clanker-workflow` (see the README), and its hook loads the rules at the start of every session. Every
repo's `CLAUDE.md` has a short excerpt and points there. The guard hook in the same plugin stops
Claude before commands that are hard to undo (`scripts/test-guard.sh` tests it). It is
a guardrail, not a security boundary: each person also turns on Claude Code's sandbox for Bash.
