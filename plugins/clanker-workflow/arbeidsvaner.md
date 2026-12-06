# Arbeidsvaner for Claude i ClankerFarm-repoer

## Handlinger som krever spørsmål først

- Spør før det som er vanskelig å angre eller synlig utad: push til `main`, merge, sletting
  av repo eller gren, endring av innstillinger, publisering.
- Commit og push bare når du blir bedt om det. Lag gren først hvis du står på `main`.
- Aldri hemmeligheter i kommandoer, filer eller svar.
- Ikke `--no-verify` uten at du blir bedt om det.
- Releaser lages bare av GitHub Actions. Claude skal ikke lage releaser for hånd, sette
  secrets eller endre organisasjonsinnstillinger; det gjør utvikleren. Sperre-hooken stopper
  `gh release create`, `gh secret set` og `gh api`-kall som skriver. En privat nøkkel
  lages og settes av utvikleren i egen terminal, og Claude skal aldri se den.
- Stopper sperre-hooken en kommando: si hva utvikleren må gjøre selv. Ikke prøv en omvei.
- Avvises en push for manglende token-scope: si det og be utvikleren kjøre
  `gh auth refresh -s <scope>`. Ikke bytt credential helper for å komme rundt det.

## Sjekk virkning

- Les tilstanden tilbake etter en endring. En returkode er ikke bevis.
- Etter en forespørsel om review: sjekk at reviewen faktisk ble registrert på PR-en. En
  forespørsel kan lykkes og ikke gjøre noe når en kvote er brukt opp.

## PR-er

- PR-er skrives på engelsk: tittel, beskrivelse, commit-meldinger og svar i review-tråder.
  Tittel og beskrivelse blir squash-commiten på `main`.
- PR-er merges med squash. Unntak: i en kopi av andres prosjekt (`rulesets/upstream-kopier.txt`)
  merges en PR som henter inn endringer fra upstream med merge-commit.

## Review-runder

- Én automatisk review per push. Fiks funn som holder, svar på de andre med begrunnelse i
  tråden, løs trådene den automatiske reviewen åpnet, push og be om neste.
- En tråd fra en kollega besvares, men løses av kollegaen.
- Etter tredje runde: svar på funnene uten å pushe, og spør om dere skal avslutte, ta én
  runde til eller dele PR-en. Siste review må ha lest siste commit før merge.

## Én fil, én gren

- Grener heter `NNNN-navn`: fire sifre, bindestrek, og et navn med små bokstaver a-z, tall og
  bindestreker, f.eks. `0003-ny-meny`. Nummeret teller per repo fra `0000`, og hver ny gren får
  neste nummer. Unntak: grener Dependabot lager. CI-sjekken `ci` stopper en PR med feil navn eller
  et nummer som er brukt før. Finn navnet slik, i repoet, før grenen lages:

  ```bash
  siste=$( { git ls-remote --heads origin | sed 's|.*refs/heads/||'
             gh api "repos/{owner}/{repo}/pulls?state=all&per_page=100" --paginate --jq '.[].head.ref'
           } | grep -oE '^[0-9]{4}-' | tr -d - | sort -n | tail -1 || true)
  printf '%04d-%s\n' "$(( ${siste:+10#$siste + 1} ))" NAVN
  ```

  Lag grenen og push den med en gang, så nummeret er tatt før noen andre regner ut sitt.

- Kjør en oppgave som én gren med slices etter hverandre. Parallelliser bare med
  sub-agenter som leser, og uavhengige testkjøringer. Foreslår du parallelle grener: oppgi
  kostnaden i PR-er og review-runder mot tiden spart.
- Når en plan er godkjent: rydd bort merge-de grener, oppdater `main`, start ny økt, og lag
  implementasjonsgrenen fra `main` som inneholder planen.

## Notater i `notes/`

- Arbeidsflyten committer plan, trial og læring i `notes/<oppgave>/` i roten av repoet.
- I et offentlig repo er notatene offentlige: ingen hemmeligheter, persondata, ekte navn
  eller noe dere ikke vil publisere. Det samme i et privat repo, fordi det kan bli offentlig.
- Når oppgavens siste PR skal merges, slettes `notes/<oppgave>/` i en egen commit i den PR-en.
  Git-historikken beholder notatene.

## Data og notebooks

- Rådata i `data/raw/` skal ikke endres. Data i git bare etter reglene i
  `docs/github-standard.md` (ingen persondata, delbar lisens, under ca. 50 MB).
- Notebooks committes uten output. Feiler CI på det, kjør `nbstripout` på filen.

## Tester

- Hver `/cw-slice` tester sine egne tilfeller. `/cw-trial` er siste test, hele løsningen ende til
  ende, med eksisterende tester som regresjon. Regresjon er ikke en egen slice.
- Må en test lese fritekst (LLM-svar, håndskrevne loggmeldinger): match bare fast ordlyd
  koden selv lager, merk stedet i koden som prosa-lesing, og flagg resten for en person.
  Foreslå dette før tredje lapp på samme regex.
