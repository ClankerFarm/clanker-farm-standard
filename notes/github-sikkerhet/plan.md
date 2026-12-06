# GitHub-sikkerhet og oppsett for ClankerFarm

**Branch:** `0001-github-sikkerhet` (dette repoet; før #8 `sikkerhet/github-oppsett`). Slices som endrer ExcelKeyTips får egen
gren der, navngitt i slicen.

**Goal:** Ingen kan få kode installert på vennenes Maker via ExcelKeyTips-oppdatereren uten å
gå gjennom `main`/`beta` og signeringsnøkkelen; kontoene er beskyttet med 2FA; Claude stoppes
før handlinger som er vanskelige å angre; standarden dekker også småprosjekter og forskning.

## What remains, in order

- Next action: Utvikleren kjører de tre audit-kommandoene i `trial.md` (966535c) og svarer
  på om navnene i den offentlige historikken kan bli. Så merge av PR #9.
- Merge av PR #9, med notatene slettet i en egen commit først.

## Out of scope

- Apple Developer ID og notarisering.
- GitHub Team-plan.
- Delt Mac mini eller remote desktop for Claude.
- Flytte eksisterende prosjekter mellom repoer.
- Krav om signerte commits og SSH-signering lokalt.
- Krav om godkjenning fra den andre på PR-er.

## Done

- 2026-12-03 — Plan godkjent, med anbefalingene på de fire åpne spørsmålene.
- 2026-12-03 — Slice 1 (spike): S1 gyldig; signering i CI og `UpdateSignature` er enige om
  formatet. Anbefaling: gå videre. Funn: `Updater.repo` peker på et navn som bare virker via
  videresending. Se `spike.md`.
- 2026-12-03 — Slice 5: sperre-hooken stopper alle «må stoppes» og slipper alle «skal
  tillates» (46 tilfeller i `scripts/test-guard.sh`, også med bash 3.2). 250 linjer mot
  anslått 180; godtatt. Ekte økt (`claude --plugin-dir`): `gh release delete` ble stoppet
  med den norske meldingen.
- 2026-12-03 — Slice 3, delvis: `release.yml` herdet i ExcelKeyTips PR #15 (gren
  `sikkerhet/release-kanal`, commit ca40c64). Eieren satte ruleset `beta`, environment `release`
  (bare `main`, `beta`) og immutable releases. Kriterium 3 og 4 sjekket: 12 av 12 OK. R4 prøvd:
  release-jobben fra PR-grenen ble avvist av environmentet før første steg, også når en admin
  pushet; ingen release laget; testcommitene er fjernet igjen.
- 2026-12-03 — Slice 3 ferdig. PR #15 merget. R3: release 1.0.12 fra `main` med `.dmg`, `.zip`,
  `.sha256`, immutable. `beta` laget fra `main` (e3b7ab7) av eieren; det startet ingen release.
  R1: direkte push til `beta` avvist (GH013). R5: `--clobber` på v1.0.12 avvist («Cannot delete
  asset from an immutable release»), filen urørt. Dependabot-PR #5 lukket. Avvik: R2 flyttes til
  slice 4, der første signerte release uansett går til `beta`; en beta nå ville vært en tom
  release uten `.sig`. Funn: rulesetet krever grønn `ci` også når en gren lages; `beta` kunne
  først lages etter at en `ci`-jobb som hang i kø ble kjørt på nytt.
- 2026-12-03 — Slice 4, delvis: ExcelKeyTips PR #16 (gren `sikkerhet/signerte-oppdateringer`,
  commit 1a395a7) mot `beta`. S2–S8 og rotasjon som Swift-tester, 14 av 14 grønne. Signeringssteget
  i `release.yml` kjørt lokalt med engangsnøkler: loggen viser bare «signert» og SHA-256 (R6), feil
  nøkkel og manglende secret stopper før publisering. Eieren laget nøkkelparet og satte
  `ED25519_KEY`; Claude fikk bare offentlig nøkkel. Avvik: nøklene ligger som liste i
  `UpdateKeys.swift` (rotasjon i to PR-er, ellers stopper CI-sjekken byttet); Swift Testing, ikke
  XCTest (bare Command Line Tools, som lokalt trenger `-plugin-path`, se ExcelKeyTips `CLAUDE.md`);
  meldingen er engelsk som resten av appen; ca. 400 linjer mot anslått 250. Gjenstår: R2, R3, S9.
- 2026-12-03 — Slice 4: PR #16 merget til `beta` (778f0f4) etter at CI-jobben fikk Mac-runner på
  andre forsøk (første ble avbrutt: «not acquired by Runner»). R2: `v1.0.13-beta.1` publisert som
  pre-release, immutable, med `.dmg`, `.zip`, `.sha256`, `.sig`. Kriterium 5: `.sig` verifisert
  lokalt mot appens nøkkel («gyldig»); endret kopi avvist; SHA-256 stemmer; nøkkelen ligger i
  binæren. R6: Sign-steget logget bare «signert, SHA-256 29aafa6f…», secret vist som `***`.
  PR #14 lukket og `spike/ed25519` slettet. Funn: denne økten kjørte clanker-workflow 0.3.1 uten
  sperre-hooken (0.4.0 finnes bare på denne grenen), så `gh api -X DELETE` på spike-grenen gikk
  gjennom; guard.sh stopper den når den kjøres direkte.
- 2026-12-03 — Slice 4 ferdig. S9: begge utviklerne installerte `v1.0.13-beta.1` over forrige
  versjon. R3: PR #17 (`beta` → `main`, squash, b42fa94) med grønn `ci`; `v1.0.13` publisert som
  latest, immutable, med `.dmg`, `.zip`, `.sha256`, `.sig`; signaturen «gyldig» mot appens nøkkel,
  SHA-256 stemmer, Sign-steget logget bare «signert» og SHA-256. Merk: repoet tillater bare squash,
  så `main` og `beta` har samme innhold men ulik historikk etter hver beta → main.
- 2026-12-03 — Slice 6: `audit-repo.sh`/`apply-repo.sh` sjekker og setter beta-ruleset,
  environment `release`, immutable releases, kravene til `release.yml` (kriterium 4), 2FA-krav i
  org (apply endrer ikke org) og `gitleaks` i private repoer. Maler delt i `templates/app/` og
  `templates/forskning/`. Dokumentene har beslutningene. `scripts/test-audit.sh` (falsk gh):
  A1–A4 grønne; `scripts/test-templates.sh`: A6 grønn, A5 kjøres i CI. Ekte audit: ExcelKeyTips
  og prosjekter har bare 2FA-avvik; clanker-farm-standard har i tillegg repoinnstillinger og
  Dependabot som aldri er satt. Avvik: ca. 710 linjer mot anslått 350 (godtatt av eieren);
  `gitleaks` som pinnet binær fordi `gitleaks-action` krever lisens for organisasjoner; dette
  repoets `ci.yml` endret (gitleaks-jobb, nye tester); `dependabot.yml` kreves bare for apper med
  releaser.
- 2026-12-03 — Slice 6 i CI (draft-PR #5, f8e3fcb): shellcheck, JSON, hook-test, A1–A6 grønne.
  A5: gitleaks stoppet en oppdiktet nøkkel i en tidligere commit. Første kjøring fant den
  oppdiktede nøkkelen i `scripts/test-templates.sh` selv (50afb16); testen setter den nå sammen
  ved kjøring, og `.gitleaksignore` navngir den ene forekomsten.
- 2026-12-03 — Slice 2, delvis: `filter=2fa_disabled` er tom (det andre medlemmet har slått
  på 2FA; to medlemmer). 2FA kreves ennå ikke i org; Claude-appen er fortsatt `all`.
  `apply-repo.sh --yes` kjørt på clanker-farm-standard etter eierens ja: merge-innstillinger og
  Dependabot nå OK. Audit: ExcelKeyTips og prosjekter 1 avvik (2FA i org); clanker-farm-standard
  2 (2FA i org, og gitleaks-jobben som først er på `main` etter merge av PR #5).
- 2026-12-03 — Slice 2 ferdig. Kriterium 1: `two_factor_requirement_enabled` er `true`, og
  `filter=2fa_disabled` er tom (eieren slo på kravet). Kriterium 2 utgår: Claude-appen beholder
  `all` (eierens beslutning). Audit: ExcelKeyTips 0 avvik, prosjekter 0, clanker-farm-standard 1
  (gitleaks-jobben, på `main` først etter merge av PR #5).
- 2026-12-04 — /cw-trial på f517631: alle tester grønne (hook 46/46, audit 33/33, maler, A5 og
  shellcheck i CI); kriterium 1, 3–5, 9 sjekket live; audit 0/0/1 som før. Funn: `audit-repo.sh`
  hopper over 2FA-sjekken når API-kallet feiler. Se `trial.md`.
- 2026-12-04 — /cw-review pr, steg 1–2: sperre-hooken leser nå kommandoen som et skall
  (anførselstegn, `\`-linjeskift, `for`/`if`, `env`, full sti, `bash -c`, `eval`, `gh -R`,
  `git --no-pager`, `push :gren`, `core.hooksPath`) og stopper ved egne feil; 75 tilfeller.
  `audit-repo.sh`/`apply-repo.sh` godtar bare 404 som «finnes ikke» og avslutter ellers med 2.
  Ekte navn fjernet fra notatene (historikken har dem fortsatt; repoet er privat).
  Ikke tatt, med grunn (til PR-beskrivelsen): navnene i historikken (å skrive om krever
  force-push; utviklerens valg); notebook-regelen sjekkes av malens CI, ikke av audit, som
  leser innstillinger og filer; hooken følger ikke `cd x && git push`, deler heredoc-tekst på
  linjeskift (kan stoppe for mye), og bommer på `sudo -u x gh …`, `xargs -n 1 gh …` og
  `"$(gh …)"` i anførselstegn: et rekkverk, sandboxen er grensen. CI grønn på 7e922d1.
- 2026-12-04 — /cw-trial på ba3a0db: alt grønt (hook 75/75, audit 45/45, maler, A5 og
  shellcheck i CI); kriterium 1, 3–6, 9 live; audit 0/0/1 som før; apply uten `--yes` leser
  alle tre uten feil. Ingen regresjon. Se `trial.md`.
- 2026-12-05 — `c5b20d7`: unntak for kopier av andres prosjekt (siril): merge-commit tillatt,
  ingen lineær historikk, upstream-lisens og -standardgren beholdes. `main` slått sammen inn
  (#6, #7, #8), grenen flyttet til `0001-github-sikkerhet` og PR #5 erstattet av #9.
- 2026-12-06 — `main` slått sammen inn (#10, engelske PR-er); plugin 0.7.0. /cw-trial på
  966535c: alle tester grønne lokalt (hook 75/75, audit 71/71, maler, shellcheck, JSON); live
  audit ikke mulig fra skyøkten, gitt til utvikleren. Se `trial.md`.
- 2026-12-06 — /cw-review pr, steg 1–2 på bc0e18f. Rettet: en wheel-fil som ble committet ved
  en feil er fjernet; dokumentene sier nå at repoet er offentlig; unntaket for upstream-kopier
  står også i `arbeidsvaner.md` og `VURDERING.md`; «aldri» i `arbeidsvaner.md` viser til
  sperre-hooken; rulesets gjelder bare offentlige repoer på Free; planen er oppdatert.
  Ikke tatt, med grunn: navnene i historikken (utviklerens valg, se Next action); live audit (krever
  utviklerens tilgang); environment `release` antar `main` også i upstream-kopier (siril har
  ingen releaser; tas når en kopi får releaser).

## Decided

- 2026-12-03 — **Spor: Høy risiko.** Utløser: tilganger og tokens, og en kanal som installerer
  kode med Tilgjengelighet-tilgang (kan lese tastetrykk) på andres Maker.
- 2026-12-03 — Scope: verktøy for dere to og noen venner, småprosjekter og forskning. Dere er
  ikke utviklere; regler skal stå i forhold til det.
- 2026-12-03 — Oppdateringskanalen i ExcelKeyTips er det viktigste å sikre.
- 2026-12-03 — Begge slår på 2FA (passkey) på egen konto først; deretter kreves 2FA i
  organisasjonen. (Begge mangler 2FA i dag; kravet før det ville kastet begge ut.)
- 2026-12-03 — 2FA-delen av slice 2 utsettes; de andre slicene går videre i mellomtiden.
  2FA-kravet i org slås ikke på før `filter=2fa_disabled` er tom, så ingen låses
  ute. Eierens konto har allerede 2FA.
- 2026-12-03 — Releaser lages bare av Actions, i en jobb med environment `release` som bare
  tillater grenene `main` og `beta`. Ingen manuell godkjenning i environmentet.
- 2026-12-03 — 0 godkjenninger kreves på PR-er, i alle repoer.
- 2026-12-03 — `beta` i ExcelKeyTips får samme ruleset som `main`. `release.yml` kan ikke
  kjøres for hånd på vilkårlige grener. «Immutable releases» slås på.
- 2026-12-03 — Oppdateringer signeres med Ed25519. Privat nøkkel er secret i environment
  `release`; offentlig nøkkel er bygd inn i appen. Appen nekter zip uten gyldig signatur, og
  versjonsvelgeren viser bare signerte releaser. Reservekopi av privat nøkkel ligger i
  passordhåndtereren dere deler, ingen andre steder.
- 2026-12-03 — Claude-sperrer som `PreToolUse`-hook i `clanker-workflow`-pluginen. Hver person
  slår på Claude Codes sandbox for Bash i egen `~/.claude/settings.json`. Hooken er et
  rekkverk, ikke en sikkerhetsgrense.
- 2026-12-03 — ~~Claude GitHub-appen settes til «Only select repositories».~~ Endret samme
  kveld av eieren: appen beholder tilgang til alle repoer.
- 2026-12-03 — Ingen remote desktop nå; skyøkter og Remote Control brukes.
- 2026-12-03 — ~~`clanker-farm-standard` forblir privat~~; denne planen ligger i `notes/` her.
  2026-12-06: repoet er offentlig på GitHub, og dokumentene sier det samme.
- 2026-12-03 — Forskning i egne private repoer, ett per prosjekt, med lett arbeidsflyt (push
  rett til `main` er greit). Småprosjekter i `prosjekter`.
- 2026-12-03 — Private repoer får `gitleaks` i CI og `nbstripout` for notebooks.
- 2026-12-03 — Dependabot alerts overalt; ukentlige versjonsoppdateringer bare for apper med
  brukere.
- 2026-12-03 — Data kan ligge i git når: ingen persondata, lisensen tillater deling, filer
  under ca. 50 MB, rådata urørt i `data/raw/`. Ellers utenfor git, beskrevet i `README`.
  Husk: historikken blir offentlig hvis repoet blir det.
- 2026-12-03 — Lisens: apper PolyForm Strict; forskningskode får lisens når den publiseres.
- 2026-12-03 — Ferdig når `scripts/audit-repo.sh` viser 0 avvik på alle tre repoene.
- 2026-12-03 — Kontoen `ExcelKeyTips` registreres ikke. Bare de to utviklerne har appen, og
  begge har 1.0.13, som henter fra `ClankerFarm/ExcelKeyTips` og krever signatur. Ingen bruker
  1.0.12 eller eldre, som var de eneste som gikk via den gamle adressen (se `spike.md`).

## Acceptance criteria

1. `gh api 'orgs/ClankerFarm/members?filter=2fa_disabled'` returnerer en tom liste, og
   `two_factor_requirement_enabled` er `true`. (Script.)
2. ~~Claude GitHub-appen har `repository_selection: selected` med nøyaktig de tre repoene.~~
   Utgår etter beslutningen om at appen beholder tilgang til alle repoer.
3. I ExcelKeyTips: ruleset for `main` og `beta` er aktivt; environment `release` finnes og
   tillater bare `main` og `beta`; «immutable releases» er på. (Script: `audit-repo.sh`.)
4. `release.yml` har ingen `workflow_dispatch`, pinner alle actions til full SHA, bruker
   `persist-credentials: false`, setter aldri `${{ … }}` rett inn i `run:`, og release-jobben
   har `environment: release`. (Script: grep i `audit-repo.sh`/CI.)
5. Hver ny release har `ExcelKeyTips.zip.sig`, og signaturen verifiseres mot appens offentlige
   nøkkel. (Script.)
6. Appen installerer en signert release, og nekter en med manglende, ugyldig eller feil
   nøkkels signatur, med en melding til brukeren. (Swift-tester + en av utviklerne
   installerer første signerte beta over 1.0.10/1.0.11-beta på egen Mac.)
7. Hooken blokkerer alle «må stoppes»-kommandoene og slipper gjennom alle «skal tillates»-
   kommandoene under, med en norsk melding som sier hva utvikleren selv må gjøre. (Testskript.)
8. Standarden (`docs/github-standard.md`, `plugins/clanker-workflow/arbeidsvaner.md`, `VURDERING.md`, `README.md`,
   `templates/`) beskriver beslutningene over, og `shellcheck` og JSON-sjekken i CI er grønne.
   (CI + utvikleren leser `VURDERING.md`.)
9. `scripts/audit-repo.sh` viser 0 avvik på `ExcelKeyTips`, `prosjekter` og
   `clanker-farm-standard`. (Script.)

## Test cases

All test data er oppdiktet. Nøkkelpar i tester lages i testen og kastes.

### Signatur (spike og Updater)

| # | Hva | Forventet |
|---|---|---|
| S1 | Zip signert i CI på `macos-15` med Swift/CryptoKit, verifisert lokalt med samme kode | Gyldig |
| S2 | Riktig zip, riktig signatur, riktig nøkkel | Gyldig, installasjonen fortsetter |
| S3 | `.sig` mangler i releasen | Nekter; melding «releasen er ikke signert» |
| S4 | Signatur laget med en annen nøkkel | Nekter |
| S5 | Zip endret etter signering, ny `.sha256` som passer zip-en | Nekter (signatur ugyldig) |
| S6 | `.sig` er ikke base64, eller feil lengde | Nekter uten krasj |
| S7 | Tom `.sig` | Nekter uten krasj |
| S8 | Versjonsvelgeren med blanding av signerte og usignerte releaser | Viser bare signerte |
| S9 | Migrering: installert 1.0.10 (uten sjekk) oppdaterer til første signerte versjon | Installeres; den nye versjonen sjekker signatur fra da av |

### Release-kanalen

| # | Hva | Forventet |
|---|---|---|
| R1 | Push rett til `beta` | Avvist av ruleset |
| R2 | PR til `beta`, merget med grønn `ci` | Pre-release publisert med `.zip`, `.sha256`, `.sig` |
| R3 | Merge til `main` | Stabil release, samme tre filer + `.dmg` |
| R4 | Jobb i environment `release` fra en annen gren (f.eks. via endret workflow i en PR) | Får ikke secret-en; jobben feiler før publisering |
| R5 | Forsøk på å bytte ut en fil i en publisert release (`gh release upload --clobber`, gjort av utvikleren) | Avvist (immutable) |
| R6 | Release-loggen | Inneholder ikke nøkkelmateriale; signeringssteget skriver bare «signert» og SHA-256 |

### Hook (Claude-sperrer)

Må stoppes:
`gh release create v9.9.9`, `gh release upload v1 f --clobber`, `gh release delete v1`,
`gh release edit v1 --draft`, `gh workflow run release.yml`, `gh secret set X`,
`gh repo delete ClankerFarm/x`, `gh repo edit --visibility public`, `gh repo create x`,
`gh api -X PATCH repos/a/b`, `gh api --method DELETE repos/a/b`, `gh api repos/a/b -f name=y`
(blir POST), `gh api repos/a/b --input fil.json`, `git push origin main`, `git push origin HEAD:main`,
`git push origin beta`, `git push --force origin x`, `git push` (uten argument mens grenen er
`main`), `git commit --no-verify -m x`, `git config credential.helper store`,
`cd sub && gh release create v1`.

Skal tillates:
`gh api repos/a/b`, `gh api repos/a/b --jq .name`, `gh release list`, `gh release view v1`,
`gh pr create --draft`, `gh pr merge 5 --squash` (spørsmålet før merge håndteres av
arbeidsvanene, ikke hooken), `git push -u origin sikkerhet/github-oppsett`, `git push` (på en
annen gren enn `main`/`beta`), `git status`, `ls`.

Feilhåndtering: hook-input uten `tool_input.command` → tillat; `jq` mangler → blokker med
beskjed om å installere `jq`.

### Standard og skript

| # | Hva | Forventet |
|---|---|---|
| A1 | `audit-repo.sh` på dagens ExcelKeyTips (før slice 3) | Lister avvik for beta-ruleset, environment, immutable releases |
| A2 | `audit-repo.sh` etter slice 3–4 | 0 avvik |
| A3 | `audit-repo.sh` på et privat repo | Hopper over ruleset med melding; sjekker `gitleaks`-jobb og `.gitignore` |
| A4 | `apply-repo.sh` uten `--yes` | Endrer ingenting |
| A5 | `gitleaks`-jobben i malen mot et repo med en oppdiktet nøkkel (`AKIA…`-format) | Feiler |
| A6 | Notebook med output committet i et repo fra forskningsmalen | CI feiler med beskjed om `nbstripout` |
| Reg | Eksisterende `shellcheck` og JSON-sjekk | Grønne (kjøres av `/cw-trial`) |

## Slices

### Slice 1 — Spike: Ed25519-signering i CI verifiseres med appens kode · HITL

- **Repo/gren:** ExcelKeyTips, `spike/ed25519` (slettes etterpå, merges ikke).
- **Tester:** S1.
- **Hva:** En Swift-fil `tools/release-sign.swift` (CryptoKit) som signerer en fil, og
  `Sources/ExcelKeyTips/UpdateSignature.swift` med `verify(data:signature:publicKey:)`. En
  CI-jobb på PR-en lager et engangs nøkkelpar *i jobben*, signerer en bygget zip og laster opp
  zip, signatur og offentlig nøkkel som artifact. Ingen release publiseres. Utvikleren laster
  ned artifact-en og verifiserer lokalt med `UpdateSignature`.
- **Beviser:** at verktøykjeden på `macos-15` og appens verifisering er enige om format.
- **Filer:** `tools/release-sign.swift`, `Sources/ExcelKeyTips/UpdateSignature.swift`,
  midlertidig `.github/workflows/spike.yml`.
- **Størrelse:** ca. 120 linjer.
- **Blocked by:** —

### Slice 2 — Kontoer: 2FA og Claude-appens tilgang · HITL

- **Utføres av:** begge utviklerne i GitHub-innstillingene. Claude leser tilbake.
- **Tester:** kriterium 1 og 2.
- **Hva:** (1) Hver slår på 2FA med passkey på egen konto. (2) Claude sjekker at
  `filter=2fa_disabled` er tom. (3) En eier krever 2FA i organisasjonen. (4) Claude-appen
  settes til «Only select repositories» med de tre repoene.
- **Filer:** ingen.
- **Blocked by:** —

### Slice 3 — Release-kanalen: beta-ruleset, environment, herdet release.yml · HITL

- **Repo/gren:** ExcelKeyTips, `sikkerhet/release-kanal`.
- **Tester:** R1, R2, R3, R4, R5, kriterium 3 og 4.
- **Hva:**
  - `release.yml`: fjern `workflow_dispatch`; pin `actions/checkout` til SHA
    (`3d3c42e…` v7.0.1); `persist-credentials: false`; `github.ref_name` via `env:`;
    `permissions` på jobbnivå; `environment: release` på jobben.
  - Ruleset for `beta` (samme regler som `main`) via `apply-repo.sh` eller API.
  - Environment `release` med branch policy `main`, `beta`.
  - Immutable releases på.
  - Lukk Dependabot-PR #5 som erstattet.
- **Filer:** `.github/workflows/release.yml`; innstillinger.
- **Størrelse:** ca. 30 linjer + innstillinger.
- **Blocked by:** —

### Slice 4 — Signerte oppdateringer i ExcelKeyTips · HITL

- **Repo/gren:** ExcelKeyTips, `sikkerhet/signerte-oppdateringer`.
- **Tester:** S2–S9, R2 (flyttet fra slice 3), R3, R6, kriterium 5 og 6.
- **Hva:**
  1. Utvikleren lager nøkkelparet selv i sin egen terminal, legger privat nøkkel rett inn med
     `gh secret set ED25519_KEY --env release < fil` og i passordhåndtereren, og sletter
     filen. Claude ser aldri privat nøkkel; bare den offentlige limes inn i koden.
  2. `release.yml` signerer zip-en og laster opp `ExcelKeyTips.zip.sig`.
  3. `Updater.swift` henter `.sig`, verifiserer med innebygd nøkkel før `install-update.sh`
     kjøres, og versjonsvelgeren filtrerer bort usignerte releaser.
  4. Testmål i `Package.swift`, `swift test` i `ci.yml`.
  5. Første release går til `beta`; utvikleren installerer den over dagens versjon (S9).
- **Filer:** `Sources/ExcelKeyTips/Updater.swift`, `UpdateSignature.swift`,
  `tools/release-sign.swift`, `Tests/…`, `Package.swift`, `.github/workflows/release.yml`,
  `.github/workflows/ci.yml`, `README.md`, `SECURITY.md` (nøkkelrotasjon).
- **Størrelse:** ca. 250 linjer.
- **Blocked by:** Slice 1, Slice 3

### Slice 5 — Sperre-hook for Claude i clanker-workflow · HITL

- **Repo/gren:** dette repoet, `sikkerhet/github-oppsett`.
- **Tester:** alle hook-tilfellene, kriterium 7.
- **Hva:** `plugins/clanker-workflow/hooks/hooks.json` (`PreToolUse`, matcher `Bash`) og
  `hooks/guard.sh` (bash, `jq`, exit 2 med norsk melding). `scripts/test-guard.sh` kjører
  tilfellene, og CI kjører det. Versjonen i `plugin.json` økes. `README.md` beskriver hvordan
  hver person slår på sandbox. Utvikleren prøver én blokkert kommando i en ekte økt etter
  `claude plugin update`.
- **Filer:** `plugins/clanker-workflow/hooks/*`, `plugins/clanker-workflow/.claude-plugin/plugin.json`,
  `scripts/test-guard.sh`, `.github/workflows/ci.yml`, `README.md`.
- **Størrelse:** ca. 180 linjer.
- **Blocked by:** —

### Slice 6 — Standarden oppdatert: dokumenter, maler, audit/apply · AFK

- **Repo/gren:** dette repoet, `sikkerhet/github-oppsett`.
- **Tester:** A1–A6, Reg, kriterium 8 og 9.
- **Hva:**
  - `docs/github-standard.md`, `plugins/clanker-workflow/arbeidsvaner.md`, `VURDERING.md`: beslutningene over;
    stryk «Commits signeres»; «Repoer er offentlige» blir «apper og småprosjekter offentlige,
    forskning privat»; data-regelen; lisens; Dependabot.
  - `templates/`: delt i `templates/app/` og `templates/forskning/`. Forskning får
    `gitleaks`-jobb, notebook-sjekk, `.gitattributes`/README-avsnitt for `nbstripout`,
    `data/raw/`-konvensjon, Dependabot bare for sikkerhet.
  - `audit-repo.sh`/`apply-repo.sh`: beta-ruleset når `beta` finnes, environment `release` og
    immutable releases for repoer med releaser, 2FA-krav i org, private repoer uten ruleset.
  - Kjør `audit-repo.sh` på alle tre repoene.
- **Filer:** `docs/`, `claude/`, `VURDERING.md`, `README.md`, `templates/**`, `scripts/*.sh`.
- **Størrelse:** ca. 350 linjer.
- **Blocked by:** Slice 3, Slice 4, Slice 5

## Run limits

- Høyst tre fiksforsøk på samme feil, så stopp og spør.
- Ingen tidsgrense per slice.
- `/cw-trial` kjører hvert tilfelle én gang.
- Claude setter aldri secrets, lager aldri releaser for hånd og endrer ikke org-innstillinger;
  det gjør utvikleren (HITL).

## Open questions

1. **Usignerte releaser forsvinner fra versjonsvelgeren**, så beta-testere kan ikke gå tilbake
   til versjoner før første signerte. *Anbefaling: godta.*
2. **Hooken når `jq` mangler:** blokker alle Bash-kall med beskjed, eller slipp gjennom?
   *Anbefaling: blokker (fail closed); `jq` kreves allerede av skriptene.*
3. **Nøkkelrotasjon:** lekker nøkkelen, lages en ny versjon med ny offentlig nøkkel, signert med
   den gamle. Det hjelper ikke mot en angriper som har den gamle. *Anbefaling: godta for denne
   skalaen, og beskriv rutinen i `SECURITY.md`.*
4. **`gh pr merge` i hooken:** blokkere, eller la arbeidsvanene («spør før merge») styre?
   *Anbefaling: la arbeidsvanene styre; rulesetet krever uansett grønn `ci`.*
