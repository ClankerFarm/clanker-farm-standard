# Arbeidsvaner for Claude i ClankerFarm-repoer

## Handlinger som krever spørsmål først

- Spør før det som er vanskelig å angre eller synlig utad: push til `main`, merge, sletting
  av repo eller gren, endring av innstillinger, publisering.
- Commit og push bare når du blir bedt om det. Lag gren først hvis du står på `main`.
- Aldri hemmeligheter i kommandoer, filer eller svar.
- Ikke `--no-verify` eller hopp over signering uten at du blir bedt om det.
- Avvises en push for manglende token-scope: si det og be utvikleren kjøre
  `gh auth refresh -s <scope>`. Ikke bytt credential helper for å komme rundt det.

## Sjekk virkning

- Les tilstanden tilbake etter en endring. En returkode er ikke bevis.
- Etter en forespørsel om review: sjekk at reviewen faktisk ble registrert på PR-en. En
  forespørsel kan lykkes og ikke gjøre noe når en kvote er brukt opp.

## Review-runder

- Én automatisk review per push. Fiks funn som holder, svar på de andre med begrunnelse i
  tråden, løs trådene den automatiske reviewen åpnet, push og be om neste.
- En tråd fra en kollega besvares, men løses av kollegaen.
- Etter tredje runde: svar på funnene uten å pushe, og spør om dere skal avslutte, ta én
  runde til eller dele PR-en. Siste review må ha lest siste commit før merge.
- Uavhengig sjekk underveis: `/cw-plan` lar en agent som bare leser og starter uten
  kontekst, sjekke planen mot koden (fakta, sporbarhet, testbarhet, antagelser).
  `/cw-slice` lar en slik agent sjekke diffen før hver commit. Agenten får bare
  oppgaveteksten, `CLAUDE.md` og diffen, ikke forfatterens resonnement.
- Et funn som ikke tas, avvises med bevis (fil:linje, en kjøring eller dokumentasjon),
  ikke med en mening.
- Uten automatisk review på plattformen (GitLab) er hver runde en ny uavhengig agent på hele
  diffen. Funnene skrives i planen og postes bare på PR-en når utvikleren ber om det.

## Én fil, én gren

- Kjør en oppgave som én gren med slices etter hverandre. Parallelliser bare med
  sub-agenter som leser, og uavhengige testkjøringer. Foreslår du parallelle grener: oppgi
  kostnaden i PR-er og review-runder mot tiden spart.
- Når en plan er godkjent: rydd bort merge-de grener, oppdater `main`, start ny økt, og lag
  implementasjonsgrenen fra `main` som inneholder planen.

## Notater i `notes/`

- Arbeidsflyten committer plan, trial og læring i `notes/<oppgave>/` i roten av repoet.
- Læring skrives underveis i `notes/<oppgave>/laering.md`, én datert linje per hendelse: hva
  som skjedde og hva vi gjør annerledes neste gang. Det gjelder når en antagelse var feil, når
  en review fant en klasse feil, og når en slice stopper. Før notatene slettes, foreslår
  `/cw-review` hvilke linjer som skal inn i denne filen. Utvikleren bestemmer.
- Repoene er offentlige, så notatene er det også: ingen hemmeligheter, persondata, ekte navn
  eller noe dere ikke vil publisere.
- Når oppgavens siste PR skal merges, slettes `notes/<oppgave>/` i en egen commit i den PR-en.
  Git-historikken beholder notatene.

## Tester

- Hver `/cw-slice` tester sine egne tilfeller. `/cw-trial` er siste test, hele løsningen ende til
  ende, med eksisterende tester som regresjon. Regresjon er ikke en egen slice.
- Må en test lese fritekst (LLM-svar, håndskrevne loggmeldinger): match bare fast ordlyd
  koden selv lager, merk stedet i koden som prosa-lesing, og flagg resten for en person.
  Foreslå dette før tredje lapp på samme regex.
