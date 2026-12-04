# GitHub-standard for ClankerFarm

Gjelder alle repoer i organisasjonen. Organisasjonen er på GitHub Free; der noe bare
virker på offentlige repoer, står det. `scripts/audit-repo.sh` sjekker punktene merket ✓.

## Prinsipper

- **Hold det enkelt.** Få deler, få avhengigheter. Bruk det prosjektet allerede bruker.
- **Automatiser det som gjentas.** Formatering, tester og avhengighetsoppdateringer kjøres
  av CI.
- **Små leveranser, ofte.** Én endring per gren, små PR-er.
- **En påstand peker på det som håndhever den.** «Hindrer», «sikrer», «aldri» i kode eller
  dokumentasjon skal vise til en sjekk, et ruleset eller en test. Ellers er det en regel
  («skal»).

## Konto og tilgang

- Totrinnsinnlogging på for alle medlemmer, helst passkey eller sikkerhetsnøkkel.
- Tokens er *fine-grained*, gjelder bare repoene de trengs for, og har utløpsdato.
- `gh` lagrer innloggingen i operativsystemets nøkkelring.
- Commits signeres (SSH-signering) med nøkkel registrert som *signing key*.

## Hemmeligheter

- Aldri i et repo, en issue, en PR, en release, en logg eller på kommandolinjen.
  Git-historikken beholder en slettet fil.
- Lagres i *Actions secrets*, i nøkkelringen lokalt, eller i `.env` som står i `.gitignore`.
- Sendes via miljøvariabel, fil eller standard input: `gh secret set NAVN < fil`.
- Har en hemmelighet lekket: trekk den tilbake først, rydd etterpå.

## Data

- Ingen persondata eller andres data i et repo, heller ikke som eksempel.
- Data leses inn når koden kjører, fra en plass gitt som konfigurasjon.
- Testdata er oppdiktet, ikke ekte data med byttede navn.
- Logger hører ikke hjemme i git.

## Repoer og lisens

- Prosjekter ligger i [ClankerFarm/prosjekter](https://github.com/ClankerFarm/prosjekter), ett per
  mappe med egen `README.md` og `ci.sh`. Et prosjekt får eget repo bare når noe er bundet til
  repoet, for eksempel en app som oppdaterer seg selv fra repoets releaser (ExcelKeyTips).
- Repoer er offentlige. Da gjelder ruleset og secret scanning også på Free.
- Lisens: PolyForm Strict 1.0.0 med ClankerFarm som rettighetshaver (`templates/LICENSE.md`).
  Andre kan laste ned og bruke, ikke endre eller dele videre.
- Releaser i et repo med flere prosjekter tagges `<prosjekt>-vX.Y.Z`.

## Innhold i hvert repo ✓

- `README.md`: hva, hvordan bygge, teste og kjøre, hvilken formatter.
- `.gitignore` som dekker `.env`, byggmapper, editorfiler og lokale data.
- `CLAUDE.md` (mal i `templates/`).
- `.github/dependabot.yml` og `.github/workflows/ci.yml`.
- Offentlige repoer: `LICENSE.md` (PolyForm Strict) og `SECURITY.md`.

## Repoinnstillinger ✓

| Innstilling | Verdi |
|---|---|
| Standardgren | `main` |
| Merge-metoder | bare squash |
| Squash-commit | tittel fra PR-tittel, tekst fra PR-beskrivelse |
| Slett gren etter merge | på |
| Foreslå oppdatering av PR-gren | på |
| Wiki, Projects | av hvis de ikke brukes |

## Ruleset for `main` ✓ (bare offentlige repoer på Free)

`rulesets/main.json`: PR kreves, 0 godkjenninger, alle samtaler løst, bare squash, ingen
force push eller sletting, lineær historikk, ingen bypass. Statussjekken `ci` legges til
når workflowen har kjørt én gang.

## Sikkerhetsfunksjoner ✓

- Dependabot alerts og security updates: på (alle repoer).
- Dependabot version updates for avhengigheter og GitHub Actions, ukentlig.
- Secret scanning og push protection: på (offentlige repoer).
- Private vulnerability reporting: på (offentlige repoer).
- CodeQL standardoppsett: på offentlige repoer med kode CodeQL støtter.

## GitHub Actions

- `GITHUB_TOKEN` har kun lesing som standard ✓, og Actions kan ikke godkjenne PR-er ✓.
- Hver workflow setter `permissions:` eksplisitt, så smalt som mulig.
- Hver jobb har `timeout-minutes`.
- Tredjeparts-actions pinnes til full SHA med versjon som kommentar. Dependabot oppdaterer.
- `pull_request`, aldri `pull_request_target`.
- Hemmeligheter skrives aldri til loggen.

## Arbeidsflyt

- Én gren per endring, én PR per gren, med `main` som base.
- PR-beskrivelsen begynner med hva endringen gjør, i en setning som gir mening uten
  kontekst.
- Formatter og tester lokalt før PR.
- Gå gjennom egen endring: hemmeligheter, data, tester og dokumentasjon oppdatert, samme
  feil andre steder.
- Uavhengig sjekk på sporene Normal og Høy risiko: en agent som ikke kan skrive, og som ikke
  får noe av forfatterens resonnement, sjekker planen før den godkjennes, hver slice før den
  committes og hele endringen før PR.
- Review: én automatisk gjennomgang per push. Svar på hvert funn med fiks, eller med bevis
  på at funnet ikke holder (fil:linje, en kjøring eller dokumentasjon). Stopp når en
  gjennomgang ikke finner noe, eller etter tre runder. Er det ingen automatisk review
  (plattformen mangler det, som GitLab, eller forespørselen ble ikke registrert), er hver
  runde en ny uavhengig agent.
- Kommentarer fra en kollega løses av kollegaen, ikke av den som svarer.
- Merge bare når CI er grønn og siste gjennomgang har lest siste commit.
- Notater fra arbeidsflyten committes i `notes/<oppgave>/` og er offentlige. De slettes i
  oppgavens siste PR; git-historikken beholder dem.
- Læring skrives underveis i `notes/<oppgave>/learning.md`, én datert linje per hendelse. Før
  notatene slettes, foreslås linjer som kan bli regler i denne standarden. Utvikleren
  bestemmer.

## Regler for Claude

Står i `claude/arbeidsvaner.md`, og hvert repos `CLAUDE.md` henviser dit.
