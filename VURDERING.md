# Vurdering av forslagspakken

Kilde: `privat-github.zip` (github-praksis.md, 7 skills, 7 minnefiler), lest 2026-12-03.
Pakken var skrevet for én person med privat konto. ClankerFarm er en organisasjon på
**GitHub Free** med **2 medlemmer**, og det endrer noen av svarene.

## Tatt med

| Forslag | Hvor | Merknad |
|---|---|---|
| Repoinnstillinger (bare squash, slett gren etter merge, PR-tittel/-tekst) | `scripts/apply-repo.sh` | Uendret. Kopier av andres prosjekt tillater også merge-commit (`rulesets/upstream-kopier.txt`). |
| Actions: `GITHUB_TOKEN` kun lesing, Actions kan ikke godkjenne PR | `scripts/apply-repo.sh` | Uendret. |
| Dependabot alerts og security updates | `scripts/apply-repo.sh` | Virker på Free, også private repoer. |
| Ruleset for `main` | `rulesets/main.json` | Se «Endret». |
| `ci.yml` og `dependabot.yml` | `templates/app/.github/` | SHA-ene er slått opp og satt inn (checkout v7.0.1, setup-python v7.1.0). |
| Hemmeligheter, data, Claude-regler | `docs/github-standard.md`, `templates/app/CLAUDE.md` | Uendret i innhold. |
| Arbeidsflyten `/cw-grill` → `/cw-plan` → `/cw-slice` → `/cw-trial` → `/cw-review` → `/cw-handoff`, `/cw-resume` | `plugins/clanker-workflow/` | Pakket som Claude Code-plugin, så alle installerer samme versjon. |
| Minnefilene om review-runder, én gren, slice/trial, prosa i tester | `plugins/clanker-workflow/arbeidsvaner.md` | Slått sammen til én fil som repoenes `CLAUDE.md` peker til. |

## Endret

- **Ruleset og Free-planen.** Rulesets på private repoer krever Team-plan for
  organisasjoner. Skriptet setter ruleset bare på offentlige repoer og sier fra om private.
- **Secret scanning og push protection** er bare gratis på offentlige repoer. Skriptet
  slår dem på der, og hopper over private med en melding.
- **Statussjekken `ci`** legges bare inn i rulesetet når workflowen `ci` har kjørt minst
  én gang i repoet; ellers ville alle PR-er blokkeres (som forslaget selv advarer om).
- **Review-tråder.** `/cw-review` løste alle tråder automatisk. Med to personer kan en tråd
  være fra en kollega, så skillen løser nå bare tråder fra den automatiske reviewen.
- **Runde-taket.** `/cw-review` sa «les, ikke svar» etter runde 3, minnefilen sa «svar og
  lukk uten push». Samkjørt: svar i tråden, ikke push.
- **«Jeg jobber alene»** er strøket. Godkjenningskravet står likevel på 0 inntil dere
  bestemmer annet (se «Bestemt»).
- **Lese og skrive i ett.** Forslaget hadde `gh api`-kommandoer til å lime inn. De er nå
  to skript: `audit-repo.sh` (bare lesing) og `apply-repo.sh` (viser plan, krever `--yes`,
  leser tilbake etterpå).

## Droppet

- **`solve-auth-yourself`.** Den lærer Claude å omgå git sin credential-oppsett for å pushe
  workflow-endringer med et annet token. Når et token mangler et scope, er det ofte med
  vilje. I en organisasjon skal Claude heller spørre.
- **«Privat konto atskilt fra jobbkonto»** og andre punkter om personlig konto. Hører
  hjemme i hver persons eget oppsett, ikke i organisasjonens standard.
- **`one-review-per-push` som eget minne.** Innholdet står allerede i `/cw-review`.
- **`plan-to-implementation` som eget minne.** Står i `/cw-plan` og `/cw-handoff`; de to
  nyttige linjene (rydd opp, start fra fersk `main`) er tatt inn i `plugins/clanker-workflow/arbeidsvaner.md`.

## Bestemt 2026-12-03

- **Godkjenning på `main`:** 0 godkjenninger; grønn `ci` og alle samtaler løst kreves.
- **Synlighet:** repoer er offentlige. (Endret samme dag, se under: forskning er privat.)
- **Struktur:** nye prosjekter i `ClankerFarm/prosjekter`, ett per mappe. ExcelKeyTips forblir eget
  repo fordi appen oppdaterer seg fra releasene der.
- **Lisens:** PolyForm Strict 1.0.0, rettighetshaver ClankerFarm.
- **Releaser** i `prosjekter` tagges `<prosjekt>-vX.Y.Z`, og lages først når et prosjekt trenger det.
- **`clanker-farm-standard`** forblir eget repo, og er offentlig.
- **Notater** committes i `notes/<oppgave>/`, er offentlige i offentlige repoer, og slettes i
  oppgavens siste PR.

## Bestemt 2026-12-03, sikkerhet (notes/github-sikkerhet)

- **Ikke signerte commits.** «Commits signeres» er strøket: det koster oppsett på hver Mac og
  beskytter lite når ingen andre kan pushe. Det som beskytter brukerne, er at appens
  oppdateringer er signert.
- **2FA** (passkey) for begge, og kravet slås på i organisasjonen når ingen mangler det.
  `audit-repo.sh` viser avvik til da.
- **Claude GitHub-appen** beholder tilgang til alle repoer (endret samme kveld; først var
  planen utvalgte repoer). Begrensningen ville bare vært bryet verdt med repoer Claude ikke
  skal se, og det har dere ikke.
- **Releaser** lages bare av Actions, i environment `release` som bare `main` og `beta` kan
  bruke. `beta` får samme ruleset som `main`. Immutable releases på. Ingen manuell trigger.
- **Signerte oppdateringer** i ExcelKeyTips med Ed25519; appen nekter usignerte.
- **Sperre-hook** i `clanker-workflow` pluss Claude Codes sandbox. Hooken er et rekkverk.
- **Synlighet:** apper og småprosjekter offentlige; forskning i egne private repoer med lett
  arbeidsflyt (push til `main` er greit). Malen `templates/forskning/`.
- **Private repoer** får `gitleaks` i CI (binær pinnet på SHA-256; `gitleaks-action` krever
  lisens for organisasjoner) og notebook-sjekk med `nbstripout`.
- **Dependabot:** alerts overalt; ukentlige versjonsoppdateringer bare for apper med brukere.
- **Data i git** når: ingen persondata, delbar lisens, under ca. 50 MB, rådata urørt i
  `data/raw/`. Ellers utenfor git, beskrevet i `README.md`.
- **Lisens:** apper PolyForm Strict; forskningskode får lisens når den publiseres.
- **0 godkjenninger** på PR-er i alle repoer.

## Åpne spørsmål

Ingen.
