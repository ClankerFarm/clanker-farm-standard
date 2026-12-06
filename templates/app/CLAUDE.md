# CLAUDE.md

<!-- Mal fra ClankerFarm/clanker-farm-standard. Fyll inn og slett kommentarene. -->

- Språk: <!-- f.eks. Python 3.12 -->
- Formatter: <!-- f.eks. `ruff format .` -->
- Linter: <!-- f.eks. `ruff check .` -->
- Tester: <!-- f.eks. `pytest` -->

Følg ClankerFarm-standarden. Pluginen `clanker-workflow` laster arbeidsvanene inn i starten av
hver økt:
https://github.com/ClankerFarm/clanker-farm-standard/blob/main/plugins/clanker-workflow/arbeidsvaner.md

Kort:
- Spør før push til `main`, merge, sletting, endring av innstillinger og publisering.
- Commit og push bare når du blir bedt om det; lag gren først hvis du står på `main`.
- PR-er skrives på engelsk: tittel, beskrivelse, commit-meldinger og svar i review-tråder.
- Aldri hemmeligheter eller ekte persondata i repo, kommandoer eller svar. Testdata er oppdiktet.
- Les tilstanden tilbake etter en endring.
