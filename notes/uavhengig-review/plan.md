# Uavhengig kodesjekk i arbeidsflyten

**Branch:** `arbeidsflyt/uavhengig-review`

**Goal:** Koden og planene Claude skriver, sjekkes av en uavhengig agent underveis, ikke bare
til slutt. Læring underveis skrives i git, slik at vi kan forbedre måten vi jobber på.

## What remains, in order

- Next action: /cw-review pr
- Svare på funnene fra den uavhengige reviewen av denne endringen
- PR mot `main`. Den kommer i konflikt med PR #5 i `plugin.json` (begge øker versjonen), og den som merges sist, løser konflikten.

## Out of scope

- Flere reviewere samtidig per akse, eller en reviewer på en annen modell (se vurderingen under)
- Review i skyen med `/code-review ultra` (det må utvikleren starte selv, og det koster ekstra)
- Endringer i sperre-hooken eller skriptene

## Done

## Vurderte framgangsmåter

| # | Framgangsmåte | Fanger | Kostnad | Valg |
|---|---|---|---|---|
| 1 | Plansjekk: en uavhengig agent sjekker fakta, sporbarhet, testbarhet og antagelser i planen mot koden | feil før noe kode er skrevet, som feil antall og påstander om plattformen som ikke er sjekket | 1 agent per plan | **Ja**, i `/cw-plan` |
| 2 | Slice-review: en uavhengig agent leser diffen før hver commit | feil tidlig mens konteksten er fersk, og at en slice glir utover det den skulle | 1–2 agenter per slice | **Ja**, i `/cw-slice` |
| 3 | Bevis-krav: et funn som ikke tas, avvises med fil:linje, en kjøring eller dokumentasjon | at gyldige funn snakkes bort | 0 | **Ja**, i `/cw-review` og `/cw-slice` |
| 4 | Review-runder med en ny uavhengig agent når plattformen mangler automatisk review | at GitLab-repoer som Siril ikke får noen review per push | 1 agent per runde, høyst 3 | **Ja**, i `/cw-review` |
| 5 | En reviewer per akse samtidig (standard, spesifikasjon, sikkerhet, bevis fra kjøring) | flere funn per runde | ca. 4 ganger så mye | Nei, for dyrt for et team på to. Vurderes igjen hvis 2 slipper gjennom mange feil |
| 6 | Reviewer på en annen modell enn forfatteren | blindsoner som forfatter og reviewer deler | det samme | Nei foreløpig. Vi måler først hva 2 finner |
| 7 | Motpart-sjekk: en ekstra agent prøver å motbevise hvert funn | falske funn | 1 agent per funn | Nei. Bevis-kravet (3) gjør nesten den samme jobben gratis |
| 8 | `/code-review ultra` i skyen | dype feil i store PR-er | dyrt, og utvikleren må starte det | Nei som standard. Kan brukes på store PR-er |
| 9 | Menneskelig review (kollega, eller vedlikeholderne av prosjektet vi bidrar til) | alt det andre ikke fanger | tid | Uendret, det er alltid siste ledd |

## Decided

- 2026-12-04 — Spor: Normal. Endringen påvirker hvordan arbeidsflyten oppfører seg, men rører ikke sikkerhet eller andre systemer.
- 2026-12-04 — Valgt 1–4 fra tabellen. 5–8 er utsatt til vi har data fra `learning.md` om hva som slipper gjennom.
- 2026-12-04 — Reviewer-agenten får oppgaveteksten, `CLAUDE.md` og diffen, men ikke forfatterens resonnement, slik at den ikke arver forfatterens antagelser.
- 2026-12-04 — Læring skrives i `notes/<oppgave>/learning.md`, med ASCII i filnavnet. Før notatene slettes, foreslår `/cw-review` hvilke linjer som skal inn i `claude/arbeidsvaner.md`, og utvikleren bestemmer.
- 2026-12-04 — Plugin-versjonen økes til 0.5.0, fordi PR #5 allerede bruker 0.4.0.

## Review

**Runde 1** (uavhengig agent på commit ba92783): 1 blokker, 13 bør fikses, 6 merknader.

- Fikset: læringsfilen hadde to navn. `cw-handoff` brukte allerede `learning.md`, så det navnet brukes nå overalt, og `laering.md` er borte.
- Fikset: slice-reviewen kunne gå i lås. Nå er det høyst to reviewer per slice, en blokker i andre runde gir stopp, og steg 2–3 kjøres på nytt etter hver fiks.
- Fikset: nye filer kom ikke med i diffen. `git add -N .` og `git diff HEAD` står nå i `cw-slice`.
- Fikset: seksjonene *Plan check* og *Review* opprettes nå i plan-malen i `cw-grill`.
- Fikset: `learning.md` blir nå committet i `cw-plan` og `cw-trial`.
- Fikset: reglene står nå likt i `docs/github-standard.md`, `arbeidsvaner.md` og README, også om at reviewen gjelder på Normal og Høy risiko og om det som skjer når en review ikke ble registrert.
- Fikset: «begrunnelse» og «reason» er byttet ut med «bevis» overalt.
- Fikset: det står nå hvordan Small, spike og bug behandles.
- Fikset: det stod tre ulike regler om PR-beskrivelsen. Nå skrives avviste funn i *Review* i planen (på Small i PR-beskrivelsen), og GitLab-kommandoen `glab mr create` er lagt til.
- Fikset: læringsforslaget peker nå på repoet `ClankerFarm/clanker-farm-standard` og dets `CLAUDE.md`.
- Fikset: «bare leser» håndheves nå av agenttypen (`Explore`, aldri en fork).
- Fikset: alvorlighetsskalaen er definert i `cw-plan`, og en rettelse som endrer en beslutning under *Decided*, går til utvikleren.
- Fikset: på GitLab kan runde 1 bruke steg 2 om igjen.
- Tatt med vilje: at reviewen kan bli forankret i tidligere svar (funn 16). Et funn som allerede er avvist, kan tas opp igjen med bevis, og det holder kostnaden nede.
- Tatt med vilje: versjonen hopper fra 0.3.1 til 0.5.0 (funn 19), fordi PR #5 bruker 0.4.0.
