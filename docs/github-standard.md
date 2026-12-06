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

- Totrinnsinnlogging på for alle medlemmer, helst passkey. Organisasjonen krever 2FA ✓; kravet
  slås på av en eier først når `orgs/ClankerFarm/members?filter=2fa_disabled` er tom, så ingen
  låses ute.
- Tokens er *fine-grained*, gjelder bare repoene de trengs for, og har utløpsdato.
- `gh` lagrer innloggingen i operativsystemets nøkkelring.
- Claude GitHub-appen har tilgang til alle repoene i organisasjonen. Det som stopper Claude
  fra å gjøre skade, er rulesets (bare i offentlige repoer på Free), environment `release`,
  sperre-hooken og at secrets og organisasjonsinnstillinger bare endres av en eier.

## Hemmeligheter

- Aldri i et repo, en issue, en PR, en release, en logg eller på kommandolinjen.
  Git-historikken beholder en slettet fil.
- Lagres i *Actions secrets*, i nøkkelringen lokalt, eller i `.env` som står i `.gitignore`.
- Sendes via miljøvariabel, fil eller standard input: `gh secret set NAVN < fil`.
- Har en hemmelighet lekket: trekk den tilbake først, rydd etterpå.

## Data

- Ingen persondata i et repo, heller ikke som eksempel. Testdata er oppdiktet, ikke ekte
  data med byttede navn.
- Data kan ligge i git når alt dette gjelder: ingen persondata, lisensen tillater deling,
  filene er under ca. 50 MB, og rådata ligger urørt i `data/raw/`. Ellers ligger dataene
  utenfor git, og `README.md` sier hvor og hvordan de hentes.
- Avledede data lages på nytt fra koden og committes ikke.
- Historikken følger repoet: blir et privat repo offentlig, blir alt som noen gang er
  committet, offentlig.
- Notebooks committes uten output (`nbstripout`); CI i forskningsmalen stopper en med output.
- Logger hører ikke hjemme i git.

## Repoer og lisens

- Småprosjekter ligger i [ClankerFarm/prosjekter](https://github.com/ClankerFarm/prosjekter),
  ett per mappe med egen `README.md` og `ci.sh`. Et prosjekt får eget repo bare når noe er
  bundet til repoet, for eksempel en app som oppdaterer seg selv fra repoets releaser
  (ExcelKeyTips).
- Apper og småprosjekter er offentlige. Da gjelder ruleset og secret scanning også på Free.
- Forskning ligger i egne private repoer, ett per prosjekt (mal: `templates/forskning/`).
  Lett arbeidsflyt: push rett til `main` er greit, og det finnes ikke noe ruleset (krever
  Team-plan). `gitleaks` i CI erstatter secret scanning.
- `clanker-farm-standard` er offentlig.
- Lisens for apper og småprosjekter: PolyForm Strict 1.0.0 med ClankerFarm som
  rettighetshaver (`templates/app/LICENSE.md`). Andre kan laste ned og bruke, ikke endre
  eller dele videre. Forskningskode får lisens når den publiseres.
- Releaser i et repo med flere prosjekter tagges `<prosjekt>-vX.Y.Z`.
- Nytt eget repo lages med `scripts/new-repo.sh NAVN`: malene, første push og innstillingene i
  ett.
- **Unntak, kopi av andres prosjekt** (for eksempel siril, kopi av Siril under GPL-3), listet i
  `rulesets/upstream-kopier.txt`:
  - upstream-lisensen og upstream-standardgrenen beholdes, så endringer kan sendes tilbake.
    Ikke bytt til PolyForm;
  - merge-commit er tillatt i tillegg til squash, og rulesetet krever ikke lineær historikk.
    Endringer fra upstream hentes inn med en PR som merges med merge-commit, så historikken
    deres blir med. Egne endringer bør squashes som ellers; rulesetet tillater begge, så det
    er opp til den som merger;
  - resten av rulesetet gjelder: PR kreves, statussjekken `ci`, ingen force push eller sletting.
  `apply-repo.sh` og `audit-repo.sh` leser lista og setter og sjekker unntaket. Resten av
  standarden gjelder.

## Innhold i hvert repo ✓

Maler: `templates/app/` for apper og offentlige repoer, `templates/forskning/` for
forskning. Et repo fra `templates/app/` uten releaser sletter `dependabot.yml`.

- `README.md`: hva, hvordan bygge, teste og kjøre, hvilken formatter. I forskning også hvor
  dataene er.
- `.gitignore` som dekker `.env`, byggmapper, editorfiler og lokale data.
- `CLAUDE.md`.
- `.github/workflows/ci.yml`. Private repoer: med en `gitleaks`-jobb.
- Apper med releaser: `.github/dependabot.yml`.
- Offentlige repoer: `LICENSE.md` (PolyForm Strict) og `SECURITY.md`.

## Organisasjonen

Settes én gang i organisasjonens innstillinger på GitHub, så nye repoer starter riktig også
før `apply-repo.sh` har kjørt:

- *Settings → Code security → Configurations:* bruk *GitHub recommended* på alle repoer og sett
  den som standard for nye repoer (Dependabot, secret scanning, push protection).
- *Settings → Actions → General → Workflow permissions:* *Read repository contents*, og slå av
  *Allow GitHub Actions to create and approve pull requests*.
- `scripts/audit-org.sh` sjekker alle repoer som ikke er arkivert. Kjør den når et repo er
  lagt til, og ellers av og til.

## Repoinnstillinger ✓

| Innstilling | Verdi |
|---|---|
| Standardgren | `main` |
| Merge-metoder | bare squash (upstream-kopier: også merge-commit) |
| Squash-commit | tittel fra PR-tittel, tekst fra PR-beskrivelse |
| Slett gren etter merge | på |
| Foreslå oppdatering av PR-gren | på |
| Wiki, Projects | av hvis de ikke brukes |

## Ruleset for `main` og `beta` ✓ (bare offentlige repoer på Free)

`rulesets/main.json`: PR kreves, 0 godkjenninger, alle samtaler løst, bare squash, ingen
force push eller sletting, lineær historikk, ingen bypass. Statussjekken `ci` legges til
når workflowen har kjørt én gang. Finnes grenen `beta`, får den et eget ruleset med samme
regler. For upstream-kopier fjernes lineær historikk, og merge-commit er tillatt i PR-regelen.

## Releaser ✓ (repoer med releaser)

- Releaser lages bare av GitHub Actions, i en jobb med `environment: release`. Environmentet
  tillater bare grenene `main` og `beta`, så en workflow endret på en annen gren får ikke
  secrets. Ingen manuell godkjenning.
- *Immutable releases* er på: en publisert release kan ikke endres.
- `release.yml` har ingen `workflow_dispatch`, pinner alle actions til full SHA, bruker
  `persist-credentials: false`, og sender `${{ … }}` til skript bare via `env:`.
- En app som oppdaterer seg selv, installerer bare filer med gyldig signatur. ExcelKeyTips
  bruker Ed25519; privat nøkkel er secret i environmentet `release` og reservekopi i
  passordhåndtereren, offentlig nøkkel er bygd inn i appen. Rutine og rotasjon:
  ExcelKeyTips' `SECURITY.md`.

## Sikkerhetsfunksjoner ✓

- Dependabot alerts og security updates: på (alle repoer).
- Dependabot version updates, ukentlig: bare for apper med brukere (repoer med releaser).
- Secret scanning og push protection: på (offentlige repoer). Private repoer: `gitleaks` i CI.
- Private vulnerability reporting: på (offentlige repoer).
- CodeQL standardoppsett: på offentlige repoer med kode CodeQL støtter.

## GitHub Actions

- `GITHUB_TOKEN` har kun lesing som standard ✓, og Actions kan ikke godkjenne PR-er ✓.
- Hver workflow setter `permissions:` eksplisitt, så smalt som mulig.
- Hver jobb har `timeout-minutes`.
- Tredjeparts-actions pinnes til full SHA med versjon som kommentar. Dependabot oppdaterer
  der den er slått på. Binærfiler som lastes ned i en jobb (som
  `gitleaks`), pinnes til versjon og sjekkes mot SHA-256. Python-verktøy (`ruff`, `pytest`)
  installeres med `pip` uten pin i malene; en app med brukere pinner dem i en
  `requirements`-fil som Dependabot oppdaterer.
- `pull_request`, aldri `pull_request_target`.
- Hemmeligheter skrives aldri til loggen.

## Arbeidsflyt

- Én gren per endring, én PR per gren, med `main` som base.
- Grener heter `NNNN-navn` (f.eks. `0003-ny-meny`): fire sifre som teller per repo fra `0000`,
  så små bokstaver a-z, tall og bindestreker. Grener fra Dependabot er unntatt.
  `scripts/neste-gren.sh NAVN` gir neste navn. Steget `grennavn` i `ci` stopper en PR med feil
  format eller et nummer som er brukt av en annen PR ✓.
- PR-beskrivelsen begynner med hva endringen gjør, i en setning som gir mening uten
  kontekst.
- PR-er skrives på engelsk: tittel, beskrivelse, commit-meldinger og svar i review-tråder.
  Tittel og beskrivelse blir squash-commiten på `main`.
- Formatter og tester lokalt før PR.
- Gå gjennom egen endring: hemmeligheter, data, tester og dokumentasjon oppdatert, samme
  feil andre steder.
- Review: én automatisk gjennomgang per push. Svar på hvert funn med fiks eller begrunnelse.
  Stopp når en gjennomgang ikke finner noe, eller etter tre runder.
- Kommentarer fra en kollega løses av kollegaen, ikke av den som svarer.
- Merge bare når CI er grønn og siste gjennomgang har lest siste commit.
- Notater fra arbeidsflyten committes i `notes/<oppgave>/`, og er offentlige i et offentlig
  repo. De slettes i oppgavens siste PR; git-historikken beholder dem.
- Forskningsrepoer: push rett til `main` er greit; PR når dere vil ha en gjennomgang.

## Regler for Claude

Står i `plugins/clanker-workflow/arbeidsvaner.md`. Hvert medlem installerer pluginen
`clanker-workflow` (se README), og dens hook laster reglene inn i starten av hver økt. Hvert
repos `CLAUDE.md` har et kort utdrag og henviser dit. Sperre-hooken i samme plugin stopper
Claude før kommandoer som er vanskelige å angre (`scripts/test-guard.sh` tester den). Den er
et rekkverk, ikke en sikkerhetsgrense: hver person slår også på Claude Codes sandbox for Bash.
