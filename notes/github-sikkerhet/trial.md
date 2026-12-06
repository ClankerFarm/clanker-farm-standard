# Trial: GitHub-sikkerhet og oppsett

- **Commit:** `966535c` (gren `0001-github-sikkerhet`, draft-PR #9), arbeidstreet rent.
  Siden forrige trial: `main` slått sammen inn tre ganger (#6, #7, #8) og én gang til (#10,
  engelske PR-er), og `c5b20d7` (unntak for upstream-kopier i `audit-repo.sh`,
  `apply-repo.sh` og `test-audit.sh`).
- **Dato:** 2026-12-06.
- **Baseline:** forrige trial på `ba3a0db` (2026-12-04).
- **Testdata:** oppdiktet. Testskriptene lager egne repoer, nøkler og falsk `gh` i en
  midlertidig mappe; utdata og logger lå utenfor repoet.
- **Kjørt fra:** en skyøkt. Den kan lese bare dette repoet, ikke `orgs/ClankerFarm`,
  ExcelKeyTips eller prosjekter. De live sjekkene står derfor under *Til utvikleren*.

## Resultater

| # | Hva | Hvor | Resultat | Forrige |
|---|---|---|---|---|
| Reg | JSON-sjekken (alle filer CI sjekker) | lokalt | OK | OK |
| Reg | `shellcheck scripts/*.sh plugins/*/hooks/*.sh` | lokalt | OK | OK (CI) |
| Krit. 7 | `scripts/test-guard.sh` | lokalt (bash 5) | 75/75 | 75/75 |
| A1–A4 | `scripts/test-audit.sh` (falsk gh), nå også upstream-kopier | lokalt | 71/71 | 45/45 |
| A6 | `scripts/test-templates.sh` | lokalt | OK | OK |
| A5 | gitleaks stopper en oppdiktet nøkkel | CI | hoppes over lokalt, kjøres i CI | OK |
| Krit. 1, 9 | `audit-repo.sh ClankerFarm/clanker-farm-standard` fra skyøkten | live | exit 2, «kunne ikke lese orgs/ClankerFarm» (skyøkten når ikke org-API-et). Skriptet stoppet med feil i stedet for å melde grønt, som funn 1 fra forrige trial krevde. | — |
| Krit. 1, 3, 4, 9 | `audit-repo.sh ClankerFarm/ExcelKeyTips`, kjørt av utvikleren fra en fersk klone av grenen på 1e32597 | live | 0 avvik (43 OK), med 2FA, beta-ruleset, environment `release`, immutable releases og `release.yml` | 0 avvik |
| Krit. 1, 9 | `audit-repo.sh ClankerFarm/prosjekter`, samme | live | 0 avvik (29 OK) | 0 avvik |
| Krit. 1, 9 | `audit-repo.sh ClankerFarm/clanker-farm-standard`, samme | live | 0 avvik (29 OK) | 1 avvik |

Sammenlignet med baseline: ingen regresjon i testene som kunne kjøres. `test-audit.sh` har
26 flere tilfeller (fra `main`-sammenslåingene og `c5b20d7`), alle grønne.

## Funn

1. Live-delen av trialen kan ikke kjøres fra en skyøkt: org-API-et og de andre repoene er
   utenfor rekkevidde. Utvikleren kjørte den lokalt 2026-12-06 på 1e32597: 0 avvik på alle tre.
   Kriterium 9, planens «ferdig»-betingelse, er oppfylt.
2. Repoet er nå offentlig (`visibility: public`). Planens beslutning 2026-12-03 sa at det
   forblir privat; `docs/github-standard.md` sier at repoer er offentlige. Gitleaks-kravet i
   audit gjelder da ikke, så forrige trials ene avvik på dette repoet bør være borte.
   Kommentaren i `.github/workflows/ci.yml` som sa «Repoet er privat» er rettet.

## Til utvikleren (manuell sjekk)

```bash
scripts/audit-repo.sh ClankerFarm/ExcelKeyTips     # forventet 0 avvik
scripts/audit-repo.sh ClankerFarm/prosjekter       # forventet 0 avvik
scripts/audit-repo.sh ClankerFarm/clanker-farm-standard   # forventet 0 avvik (repoet er offentlig)
```

## For later

- Etter merge: `claude plugin update` hos begge, så én blokkert kommando i en ekte økt.
