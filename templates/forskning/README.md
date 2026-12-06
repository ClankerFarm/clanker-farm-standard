# <!-- Project name -->

<!-- Template from ClankerFarm/clanker-farm-standard (templates/forskning). Fill in and delete the comments. -->

<!-- One paragraph: the question the project investigates. -->

## Running

<!-- How to set up the environment and run the analysis, e.g. `pip install -r requirements.txt`. -->

The first time in a new clone, so notebooks are committed without output:

```bash
pip install nbstripout
nbstripout --install
```

CI stops a notebook with output. Fix it with `nbstripout FILENAME.ipynb` and commit again.

## Data

Data may be in git (in `data/raw/`) only when all of this holds:

- no personal data;
- the license allows sharing;
- each file is under about 50 MB.

Otherwise the data lives outside git, and this section says where it is and how to get it.

`data/raw/` is untouched raw data. The code reads from there and writes results elsewhere; it
must not change a file in `data/raw/`. Derived data is not committed.

Remember: if the repo becomes public, so does its whole history.

| File or source | Where | License | Fetched |
|---|---|---|---|
| <!-- data/raw/... --> | | | |

## License

None yet. The code gets a license when it is published.
