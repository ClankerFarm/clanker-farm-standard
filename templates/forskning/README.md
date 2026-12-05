# <!-- Prosjektnavn -->

<!-- Mal fra ClankerFarm/clanker-farm-standard (templates/forskning). Fyll inn og slett kommentarene. -->

<!-- Ett avsnitt: spørsmålet prosjektet undersøker. -->

## Kjøre

<!-- Hvordan sette opp miljøet og kjøre analysen, f.eks. `pip install -r requirements.txt`. -->

Første gang i en ny klone, så notebooks committes uten output:

```bash
pip install nbstripout
nbstripout --install
```

CI stopper en notebook med output. Rett det med `nbstripout FILNAVN.ipynb` og commit på nytt.

## Data

Data kan ligge i git (i `data/raw/`) bare når alt dette gjelder:

- ingen persondata;
- lisensen tillater deling;
- hver fil er under ca. 50 MB.

Ellers ligger dataene utenfor git, og her står hvor de er og hvordan de hentes.

`data/raw/` er urørt rådata. Koden leser derfra og skriver resultater et annet sted; den
skal ikke endre en fil i `data/raw/`. Avledede data committes ikke.

Husk: blir repoet offentlig, blir hele historikken det også.

| Fil eller kilde | Hvor | Lisens | Hentet |
|---|---|---|---|
| <!-- data/raw/... --> | | | |

## Lisens

Ingen ennå. Koden får lisens når den publiseres.
