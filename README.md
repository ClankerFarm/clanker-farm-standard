# clanker-farm-standard

Shared standard for repos in ClankerFarm: GitHub settings, templates, scripts that check
and fix settings, and the Claude Code workflow as a plugin.

Why it looks like this: [ASSESSMENT.md](ASSESSMENT.md). The standard itself:
[docs/github-standard.md](docs/github-standard.md).

## Contents

| Path | What |
|---|---|
| `docs/github-standard.md` | The rules: settings, security, Actions, workflow. |
| `docs/lessons.md` | Lessons from finished projects: good practice, not rules. |
| `templates/app/` | Files to copy into a new public repo or an app: `CLAUDE.md`, `LICENSE.md`, `.gitignore`, `SECURITY.md`, `.github/`. |
| `templates/research/` | Files for a private research repo: `ci.yml` with `gitleaks` and a notebook check, `.gitattributes` for `nbstripout`, `README.md` with data rules, `data/raw/`. |
| `rulesets/main.json` | Ruleset for the default branch. |
| `scripts/audit-repo.sh` | Reads a repo and lists deviations. Changes nothing. Exit 1 on deviations, 2 if GitHub could not be read (then the result is unknown). |
| `scripts/apply-repo.sh` | Fixes the settings. Shows the plan, needs `--yes`, checks afterwards. |
| `scripts/audit-org.sh` | Runs `audit-repo.sh` on every repo in the organization. Changes nothing. |
| `scripts/next-branch.sh` | Prints the next branch name, `NNNN-name`, for the repo you are in. |
| `scripts/new-repo.sh` | Creates a new public app repo by the standard (`templates/app/`). Shows the plan, needs `--yes`. |
| `plugins/clanker-workflow/` | Skills: `/cw-grill`, `/cw-plan`, `/cw-slice`, `/cw-trial`, `/cw-review`, `/cw-handoff`, `/cw-resume`. The read-only agent `cw-reviewer` in `agents/`. Hooks in `hooks/`: one loads the working habits into every session, the guard hook stops commands that are hard to undo. |
| `plugins/clanker-workflow/working-habits.md` | Shared working habits for Claude. |
| `scripts/test-guard.sh` | Tests the guard hook against commands that must be stopped and allowed, and runs every hook command in `hooks.json` from a path with a space. |
| `scripts/test-audit.sh` | Tests `audit-repo.sh` and `apply-repo.sh` against a fake `gh` with made-up repos. |
| `scripts/test-templates.sh` | Runs the notebook check and the `gitleaks` job from the research template against made-up repos. |

## Checking and fixing a repo

Needs `gh` signed in with admin rights on the repo, and `jq`.

```bash
scripts/audit-repo.sh ClankerFarm/REPO
```

```bash
scripts/apply-repo.sh ClankerFarm/REPO          # shows what will change
scripts/apply-repo.sh ClankerFarm/REPO --yes    # does it, and runs the audit afterwards
```

## New repo

Small projects go as a folder in [ClankerFarm/prosjekter](https://github.com/ClankerFarm/prosjekter) (see the README there), and then inherit everything from that repo. A repo of its own only when something is bound to the repo, such as releases an app updates itself from, or for research.

**App (public):**

```bash
scripts/new-repo.sh NAME          # shows the plan
scripts/new-repo.sh NAME --yes    # creates the repo, pushes templates/app/, sets the settings
```

Then fill in `CLAUDE.md` and `README.md`, and adapt `ci.yml` and `dependabot.yml` to the language
(the template is for Python) in the first PR. If the repo will not have releases, delete `dependabot.yml`
(weekly version updates are only for apps with users). Once `ci` has run once,
run `apply-repo.sh` again, so the status check `ci` is added to the ruleset. If the repo has releases,
it also sets the `beta` ruleset, the environment `release` and immutable releases.

**Research (private):**

1. Create a private repo and copy the contents of `templates/research/` to the root. Fill in
   `README.md`, especially the section on data.
2. Run `pip install nbstripout && nbstripout --install` in the clone.
3. Run `apply-repo.sh`. It skips ruleset and secret scanning (they need a public repo
   on Free); the `gitleaks` job in `ci.yml` covers the latter.

## Checking all repos

```bash
scripts/audit-org.sh
```

## The workflow in Claude Code

The `clanker-workflow` plugin provides the skills `/cw-grill` etc. and a hook that loads
[the working habits](plugins/clanker-workflow/working-habits.md) at the start of every session, also
after `/clear` and compaction. The rules then apply without anyone asking for them.

Each member installs it once, on their account, not per repo:

**Cloud sessions (claude.ai/code and the Claude app):** go to
[claude.ai/customize/plugins](https://claude.ai/customize/plugins), add the marketplace
`ClankerFarm/clanker-farm-standard` and turn on `clanker-workflow`. Applies to all new cloud sessions,
with or without a repo.

**Your own machine (Claude Code in the terminal or desktop):**

```bash
claude plugin marketplace add ClankerFarm/clanker-farm-standard
```

```bash
claude plugin install clanker-workflow@clanker-farm --scope user
```

Update to the latest version:

```bash
claude plugin marketplace update clanker-farm
```

A plugin that is only named in a repo's `.claude/settings.json` is not loaded in cloud sessions, so
that is not used. The repo is public, so anyone can fetch the marketplace without access of their own.

Skills are then called as `/cw-grill <task>` etc. (full form: `/clanker-workflow:cw-grill`). The prefix `cw-` keeps the names from colliding with built-in commands such as `/plan`, `/review` and `/resume`.

Flow: `/cw-grill <task>` → `/cw-plan` → `/cw-slice 1..n` → `/cw-trial` → `/cw-review pr` → `/cw-handoff`.
New session: `/cw-resume`. Small changes: `/cw-grill` → `/cw-slice` → `/cw-review small pr`.

Independent checks run during the work, not only at the end. The plugin's agent `cw-reviewer` can
only read (`Read`, `Grep`, `Glob`) and runs on Sonnet. It checks the plan in `/cw-plan`, each
slice's diff before its commit in `/cw-slice`, and the whole change in `/cw-review`, also as the
review rounds when a pull request has no automated review. Its prompt must hold only paths and the
questions, not the author's reasoning. A finding not taken is refuted with evidence (`path:line`,
a run or documentation). Lessons go to `notes/<task>/learning.md` as they happen, and before the
notes are deleted the developer decides which are added to [docs/lessons.md](docs/lessons.md).
`/cw-plan` reads that file as good practice, not as rules.

Before `cw-reviewer` reads the whole change, `/cw-review` runs Claude Code's built-in `/code-review`
to look for bugs, at `high`. A small change gets `/code-review` at `medium` and no `cw-reviewer`.

### The guard hook

The plugin has a hook that stops Claude before Bash commands that are hard to undo:
releases, `gh workflow run`, secrets, creating, changing or deleting repos, `gh api` that
writes, a push to `main` or `beta`, force-push, `--no-verify` and `git config credential.*`.
Claude gets a message that the developer must do it themselves. The hook needs `jq`.

It is a guardrail, not a security boundary. So also turn on Claude Code's sandbox for
Bash, each in their own `~/.claude/settings.json`:

```json
{
  "sandbox": {
    "enabled": true
  }
}
```

Or type `/sandbox` in a session. After a new version of the plugin:

```bash
claude plugin update clanker-workflow@clanker-farm
```

The method builds on Matt Pocock's public skills (`grill-me`, `to-spec`, `tdd`,
`code-review`, `handoff`).
