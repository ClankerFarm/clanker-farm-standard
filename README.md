# clanker-farm-standard

Felles standard for repoer i ClankerFarm: GitHub-innstillinger, maler, skript som sjekker
og retter innstillinger, og arbeidsflyten for Claude Code som plugin.

Hvorfor det ser slik ut: [VURDERING.md](VURDERING.md). Selve standarden:
[docs/github-standard.md](docs/github-standard.md).

## Innhold

| Sti | Hva |
|---|---|
| `docs/github-standard.md` | Reglene: innstillinger, sikkerhet, Actions, arbeidsflyt. |
| `templates/` | Filer å kopiere inn i et nytt repo: `CLAUDE.md`, `LICENSE.md`, `.gitignore`, `SECURITY.md`, `.github/`. |
| `rulesets/main.json` | Ruleset for standardgrenen. |
| `scripts/audit-repo.sh` | Leser et repo og lister avvik. Endrer ingenting. |
| `scripts/apply-repo.sh` | Retter innstillingene. Viser planen, krever `--yes`, sjekker etterpå. |
| `scripts/audit-org.sh` | Kjører `audit-repo.sh` på alle repoer i organisasjonen. Endrer ingenting. |
| `scripts/neste-gren.sh` | Skriver neste grennavn, `NNNN-navn`, for repoet du står i. |
| `scripts/new-repo.sh` | Lager et nytt repo etter standarden. Viser planen, krever `--yes`. |
| `plugins/clanker-workflow/` | Skills: `/cw-grill`, `/cw-plan`, `/cw-slice`, `/cw-trial`, `/cw-review`, `/cw-handoff`, `/cw-resume`, og en hook som laster arbeidsvanene inn i hver økt. |
| `plugins/clanker-workflow/arbeidsvaner.md` | Felles arbeidsvaner for Claude. |

## Sjekke og rette et repo

Krever `gh` innlogget med adminrett på repoet, og `jq`.

```bash
scripts/audit-repo.sh ClankerFarm/REPO
```

```bash
scripts/apply-repo.sh ClankerFarm/REPO          # viser hva som endres
scripts/apply-repo.sh ClankerFarm/REPO --yes    # gjør det, og kjører audit etterpå
```

## Nytt repo

Nye prosjekter legges som en mappe i [ClankerFarm/prosjekter](https://github.com/ClankerFarm/prosjekter) (se README der), og arver da alt fra det repoet. Eget repo bare når noe er bundet til repoet, som releaser en app oppdaterer seg fra:

```bash
scripts/new-repo.sh NAVN          # viser planen
scripts/new-repo.sh NAVN --yes    # lager repoet, pusher malene, setter innstillingene
```

Fyll så inn `CLAUDE.md` og `README.md`, og tilpass `ci.yml` og `dependabot.yml` til språket
(malen er for Python) i første PR.

## Sjekke alle repoer

```bash
scripts/audit-org.sh
```

## Arbeidsflyten i Claude Code

Pluginen `clanker-workflow` gir skillene `/cw-grill` osv. og en hook som laster
[arbeidsvanene](plugins/clanker-workflow/arbeidsvaner.md) inn i starten av hver økt, også
etter `/clear` og komprimering. Reglene gjelder da uten at noen ber om dem.

Hvert medlem installerer den én gang, på kontoen sin, ikke per repo:

**Skyøkter (claude.ai/code og Claude-appen):** gå til
[claude.ai/customize/plugins](https://claude.ai/customize/plugins), legg til markedsplassen
`ClankerFarm/clanker-farm-standard` og skru på `clanker-workflow`. Gjelder alle nye skyøkter,
med eller uten repo.

**Egen maskin (Claude Code i terminal eller desktop):**

```bash
claude plugin marketplace add ClankerFarm/clanker-farm-standard
```

```bash
claude plugin install clanker-workflow@clanker-farm --scope user
```

Oppdatere til siste versjon:

```bash
claude plugin marketplace update clanker-farm
```

En plugin som bare er nevnt i et repos `.claude/settings.json` lastes ikke inn i skyøkter, så
det brukes ikke. Repoet er offentlig, så alle kan hente markedsplassen uten egen tilgang.

Skills kalles da som `/cw-grill <oppgave>` osv. (full form: `/clanker-workflow:cw-grill`). Prefikset `cw-` gjør at navnene ikke kolliderer med innebygde kommandoer som `/plan`, `/review` og `/resume`.

Flyt: `/cw-grill <oppgave>` → `/cw-plan` → `/cw-slice 1..n` → `/cw-trial` → `/cw-review pr` → `/cw-handoff`.
Ny økt: `/cw-resume`. Små endringer: `/cw-grill` → `/cw-slice` → `/cw-review small pr`.

Metoden bygger på Matt Pococks offentlige skills (`grill-me`, `to-spec`, `tdd`,
`code-review`, `handoff`).
