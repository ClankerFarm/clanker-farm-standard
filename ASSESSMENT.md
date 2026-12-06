# Assessment of the proposal package

Source: `privat-github.zip` (github-praksis.md, 7 skills, 7 memory files), read 2026-12-03.
The package was written for one person with a private account. ClankerFarm is an organization on
**GitHub Free** with **2 members**, and that changes some of the answers.

## Taken in

| Proposal | Where | Note |
|---|---|---|
| Repo settings (squash only, delete branch after merge, PR title/description) | `scripts/apply-repo.sh` | Unchanged. Copies of someone else's project also allow merge commit (`rulesets/upstream-copies.txt`). |
| Actions: `GITHUB_TOKEN` read-only, Actions cannot approve PRs | `scripts/apply-repo.sh` | Unchanged. |
| Dependabot alerts and security updates | `scripts/apply-repo.sh` | Works on Free, private repos too. |
| Ruleset for `main` | `rulesets/main.json` | See "Changed". |
| `ci.yml` and `dependabot.yml` | `templates/app/.github/` | The SHAs are looked up and filled in (checkout v7.0.1, setup-python v7.1.0). |
| Secrets, data, Claude rules | `docs/github-standard.md`, `templates/app/CLAUDE.md` | Unchanged in content. |
| The workflow `/cw-grill` → `/cw-plan` → `/cw-slice` → `/cw-trial` → `/cw-review` → `/cw-handoff`, `/cw-resume` | `plugins/clanker-workflow/` | Packaged as a Claude Code plugin, so everyone installs the same version. |
| The memory files on review rounds, one branch, slice/trial, prose in tests | `plugins/clanker-workflow/working-habits.md` | Merged into one file that the repos' `CLAUDE.md` points to. |

## Changed

- **Ruleset and the Free plan.** Rulesets on private repos need a Team plan for
  organizations. The script sets a ruleset only on public repos and reports private ones.
- **Secret scanning and push protection** are free only on public repos. The script
  turns them on there, and skips private ones with a message.
- **The status check `ci`** is added to the ruleset only once the workflow `ci` has run at least
  once in the repo; otherwise every PR would be blocked (as the proposal itself warns).
- **Review threads.** `/cw-review` resolved every thread automatically. With two people a thread can
  be from a colleague, so the skill now resolves only threads from the automated review.
- **The round cap.** `/cw-review` said "read, do not answer" after round 3, the memory file said "answer and
  close without a push". Aligned: answer in the thread, do not push.
- **"I work alone"** is struck. The approval requirement still stays at 0 until you
  decide otherwise (see "Decided").
- **Reading and writing in one.** The proposal had `gh api` commands to paste. They are now
  two scripts: `audit-repo.sh` (read only) and `apply-repo.sh` (shows a plan, needs `--yes`,
  reads back afterwards).

## Dropped

- **`solve-auth-yourself`.** It teaches Claude to get around git's credential setup to push
  workflow changes with another token. When a token lacks a scope, it is often on
  purpose. In an organization Claude should ask instead.
- **"Private account separate from work account"** and other items about a personal account. They belong
  in each person's own setup, not in the organization's standard.
- **`one-review-per-push` as a memory of its own.** The content is already in `/cw-review`.
- **`plan-to-implementation` as a memory of its own.** It is in `/cw-plan` and `/cw-handoff`; the two
  useful lines (clean up, start from a fresh `main`) are taken into `plugins/clanker-workflow/working-habits.md`.

## Decided 2026-12-03

- **Approval on `main`:** 0 approvals; green `ci` and all conversations resolved are required.
- **Visibility:** repos are public. (Changed the same day, see below: research is private.)
- **Structure:** new projects in `ClankerFarm/prosjekter`, one per folder. ExcelKeyTips stays a repo of
  its own because the app updates itself from the releases there.
- **License:** PolyForm Strict 1.0.0, licensor ClankerFarm.
- **Releases** in `prosjekter` are tagged `<project>-vX.Y.Z`, and are made only when a project needs them.
- **`clanker-farm-standard`** stays a repo of its own, and is public.
- **Notes** are committed in `notes/<task>/`, are public in public repos, and are deleted in
  the task's last PR.

## Decided 2026-12-03, security (notes/github-sikkerhet)

- **No signed commits.** "Commits are signed" is struck: it costs setup on every Mac and
  protects little when nobody else can push. What protects the users is that the app's
  updates are signed.
- **2FA** (passkey) for both, and the requirement is turned on in the organization when nobody lacks it.
  `audit-repo.sh` shows a deviation until then.
- **The Claude GitHub app** keeps access to all repos (changed the same evening; at first the
  plan was selected repos). The restriction would only be worth the bother with repos Claude
  must not see, and you have none.
- **Releases** are made only by Actions, in the environment `release` that only `main` and `beta` can
  use. `beta` gets the same ruleset as `main`. Immutable releases on. No manual trigger.
- **Signed updates** in ExcelKeyTips with Ed25519; the app refuses unsigned ones.
- **Guard hook** in `clanker-workflow` plus Claude Code's sandbox. The hook is a guardrail.
- **Visibility:** apps and small projects public; research in private repos of its own with a light
  workflow (pushing to `main` is fine). The template `templates/research/`.
- **Private repos** get `gitleaks` in CI (binary pinned by SHA-256; `gitleaks-action` needs a
  license for organizations) and a notebook check with `nbstripout`.
- **Dependabot:** alerts everywhere; weekly version updates only for apps with users.
- **Data in git** when: no personal data, a shareable license, under about 50 MB, raw data untouched in
  `data/raw/`. Otherwise outside git, described in `README.md`.
- **License:** apps PolyForm Strict; research code gets a license when it is published.
- **0 approvals** on PRs in all repos.

## Decided 2026-12-06

- **Language:** everything that ends up on GitHub is in English, `notes/<task>/` included.
  File names and code identifiers are in English too, except the CI step name `grennavn`, which
  `audit-repo.sh` looks for in every repo.

## Open questions

None.
