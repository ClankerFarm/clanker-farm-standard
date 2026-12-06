# CLAUDE.md

<!-- Mal fra ClankerFarm/clanker-farm-standard (templates/forskning). Fyll inn og slett kommentarene. -->

- Språk: <!-- f.eks. Python 3.12 -->
- Linter: <!-- f.eks. `ruff check .` -->
- Tester: <!-- f.eks. `pytest`, hvis noen -->

Følg ClankerFarm-standarden. Pluginen `clanker-workflow` laster arbeidsvanene inn i starten av
hver økt:
https://github.com/ClankerFarm/clanker-farm-standard/blob/main/plugins/clanker-workflow/arbeidsvaner.md

Kort:
- Forskningsrepo: push rett til `main` er greit. Spør før sletting, endring av innstillinger og
  publisering, og før repoet gjøres offentlig.
- Aldri hemmeligheter eller persondata i repo, kommandoer eller svar. Testdata er oppdiktet.
- Rådata i `data/raw/` skal ikke endres. Notebooks committes uten output (`nbstripout`).
- PR-er skrives på engelsk: tittel, beskrivelse, commit-meldinger og svar i review-tråder.
- Les tilstanden tilbake etter en endring.
