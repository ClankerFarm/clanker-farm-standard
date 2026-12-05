# clanker-farm-standard

Felles standard for repoer i ClankerFarm: GitHub-innstillinger, maler, skript som sjekker
og retter innstillinger, og arbeidsflyten for Claude Code som plugin.

Hvorfor det ser slik ut: [VURDERING.md](VURDERING.md). Selve standarden:
[docs/github-standard.md](docs/github-standard.md).

## Innhold

| Sti | Hva |
|---|---|
| `docs/github-standard.md` | Reglene: innstillinger, sikkerhet, Actions, arbeidsflyt. |
| `templates/app/` | Filer å kopiere inn i et nytt offentlig repo eller en app: `CLAUDE.md`, `LICENSE.md`, `.gitignore`, `SECURITY.md`, `.github/`. |
| `templates/forskning/` | Filer for et privat forskningsrepo: `ci.yml` med `gitleaks` og notebook-sjekk, `.gitattributes` for `nbstripout`, `README.md` med dataregler, `data/raw/`. |
| `rulesets/main.json` | Ruleset for standardgrenen. |
| `scripts/audit-repo.sh` | Leser et repo og lister avvik. Endrer ingenting. Exit 1 ved avvik, 2 hvis GitHub ikke kunne leses (da er resultatet ukjent). |
| `scripts/apply-repo.sh` | Retter innstillingene. Viser planen, krever `--yes`, sjekker etterpå. |
| `scripts/audit-org.sh` | Kjører `audit-repo.sh` på alle repoer i organisasjonen. Endrer ingenting. |
| `scripts/neste-gren.sh` | Skriver neste grennavn, `NNNN-navn`, for repoet du står i. |
| `scripts/new-repo.sh` | Lager et nytt offentlig app-repo etter standarden (`templates/app/`). Viser planen, krever `--yes`. |
| `plugins/clanker-workflow/` | Skills: `/cw-grill`, `/cw-plan`, `/cw-slice`, `/cw-trial`, `/cw-review`, `/cw-handoff`, `/cw-resume`. Hooks i `hooks/`: én laster arbeidsvanene inn i hver økt, sperre-hooken stopper kommandoer som er vanskelige å angre. |
| `plugins/clanker-workflow/arbeidsvaner.md` | Felles arbeidsvaner for Claude. |
| `scripts/test-guard.sh` | Tester sperre-hooken mot kommandoer som skal stoppes og tillates. |
| `scripts/test-audit.sh` | Tester `audit-repo.sh` og `apply-repo.sh` mot en falsk `gh` med oppdiktede repoer. |
| `scripts/test-templates.sh` | Kjører notebook-sjekken og `gitleaks`-jobben fra forskningsmalen mot oppdiktede repoer. |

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

Småprosjekter legges som en mappe i [ClankerFarm/prosjekter](https://github.com/ClankerFarm/prosjekter) (se README der), og arver da alt fra det repoet. Eget repo bare når noe er bundet til repoet, som releaser en app oppdaterer seg fra, eller for forskning.

**App (offentlig):**

```bash
scripts/new-repo.sh NAVN          # viser planen
scripts/new-repo.sh NAVN --yes    # lager repoet, pusher templates/app/, setter innstillingene
```

Fyll så inn `CLAUDE.md` og `README.md`, og tilpass `ci.yml` og `dependabot.yml` til språket
(malen er for Python) i første PR. Får repoet ikke releaser, slett `dependabot.yml`
(ukentlige versjonsoppdateringer er bare for apper med brukere). Når `ci` har kjørt én gang,
kjør `apply-repo.sh` igjen, så kommer statussjekken `ci` med i rulesetet. Har repoet releaser,
setter den også `beta`-ruleset, environment `release` og immutable releases.

**Forskning (privat):**

1. Lag et privat repo og kopier innholdet i `templates/forskning/` til roten. Fyll inn
   `README.md`, særlig avsnittet om data.
2. Kjør `pip install nbstripout && nbstripout --install` i klonen.
3. Kjør `apply-repo.sh`. Den hopper over ruleset og secret scanning (krever offentlig repo
   på Free); `gitleaks`-jobben i `ci.yml` tar det siste.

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

### Sperre-hooken

Pluginen har en hook som stopper Claude før Bash-kommandoer som er vanskelige å angre:
releaser, `gh workflow run`, secrets, opprette, endre eller slette repoer, `gh api` som
skriver, push til `main` eller `beta`, force-push, `--no-verify` og `git config credential.*`.
Claude får en norsk melding om at utvikleren må gjøre det selv. Hooken krever `jq`.

Den er et rekkverk, ikke en sikkerhetsgrense. Slå derfor også på Claude Codes sandbox for
Bash, hver i sin egen `~/.claude/settings.json`:

```json
{
  "sandbox": {
    "enabled": true
  }
}
```

Eller skriv `/sandbox` i en økt. Etter en ny versjon av pluginen:

```bash
claude plugin update clanker-workflow@clanker-farm
```

Metoden bygger på Matt Pococks offentlige skills (`grill-me`, `to-spec`, `tdd`,
`code-review`, `handoff`).
