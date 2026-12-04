# Trial: GitHub-sikkerhet og oppsett

- **Commit:** `ba3a0db` (gren `sikkerhet/github-oppsett`, draft-PR #5), arbeidstreet rent.
  Etter review av PR #5: sperre-hooken og `audit-repo.sh`/`apply-repo.sh` er endret siden
  forrige trial.
- **Dato:** 2026-12-04.
- **Baseline:** forrige trial på `f517631` (samme dag).
- **Testdata:** oppdiktet. Testskriptene lager egne repoer, nøkler og falsk `gh` (også med
  simulert nettfeil) i en midlertidig mappe; utdata og logger lå utenfor repoet.

## Resultater

| # | Hva | Hvor | Resultat | Forrige |
|---|---|---|---|---|
| Reg | JSON-sjekken (4 filer) | lokalt + CI | OK | OK |
| Reg | `shellcheck` | CI run 47324400825 | OK (ikke installert lokalt) | OK |
| Krit. 7 | `scripts/test-guard.sh`: alle «må stoppes», «skal tillates», varianter fra review, feilhåndtering | lokalt (bash 5 og 3.2) + CI | 75/75 | 46/46 |
| A1–A4 | `scripts/test-audit.sh` (falsk gh), nå også nettfeil → exit 2 og ingen skrivekall | lokalt + CI | 45/45 | 33/33 |
| A6 | `scripts/test-templates.sh` | lokalt + CI | OK | OK |
| A5 | gitleaks stopper en oppdiktet nøkkel i en tidligere commit | CI | OK (hoppes over lokalt, med melding) | OK |
| — | gitleaks-jobben på hele historikken | CI | «no leaks found» | samme |
| Krit. 1 | `two_factor_requirement_enabled`, `filter=2fa_disabled` | live | `true`, 0 | samme |
| Krit. 3, 4, 9 | `audit-repo.sh ClankerFarm/ExcelKeyTips` | live | 0 avvik (40 OK) | samme |
| Krit. 9 | `audit-repo.sh ClankerFarm/prosjekter` | live | 0 avvik (27 OK), første forsøk | 0, men først på andre forsøk |
| Krit. 9 | `audit-repo.sh ClankerFarm/clanker-farm-standard` | live | 1 avvik: gitleaks-jobb mangler på `main` (ventet til PR #5 er merget) | samme |
| Krit. 9 | Den strengere gitleaks-sjekken kjenner igjen `ci.yml` i dette repoet og i forskningsmalen | lokalt | OK, begge | — |
| A4 | `apply-repo.sh` uten `--yes` på alle tre | live | «Ingenting er endret», exit 0, ingen lesefeil (heller ikke på det private repoet) | — |
| Krit. 5, R3 | `v1.0.13`: `.dmg`, `.zip`, `.sha256`, `.sig`; immutable | live | OK | OK |
| Krit. 5 | `.sig` mot nøkkelen i `UpdateKeys.swift` | lokalt | «gyldig»; zip med én ekstra byte avvist; SHA-256 stemmer | samme |
| Krit. 6, S2–S8 | Swift-testene i ExcelKeyTips | CI `ci` på `main` b42fa94 | grønn | samme |
| Krit. 2 | — | — | utgår (beslutning) | — |
| Krit. 8 | dokumentene beskriver beslutningene | — | utvikleren leser `VURDERING.md` | — |

Sammenlignet med baseline: ingen regresjon. Alle tidligere tilfeller er grønne, og
audit-tallene er de samme (0, 0, 1).

## Funn

1. Funn 1 fra forrige trial (audit hoppet over 2FA ved nettfeil, og tre andre steder like
   ille) er rettet: en simulert nettfeil gir nå exit 2 og «FEIL kunne ikke lese …» i stedet
   for en grønn audit. Nettfeilen fra forrige gang kom ikke igjen, så den ekte varianten er
   bare prøvd med falsk `gh`.
2. Sperren leser nå hele kommandoen tegn for tegn. En kommando på 36 KB (lang
   commit-melding i heredoc) tok ca. 1,5 s; vanlige kommandoer tar millisekunder.
3. Testskriptene bruker `mktemp -d`, som Claude Codes sandbox på macOS ikke tillater; kjørt
   utenfor sandboxen. Ikke en feil i koden.
4. Denne økten kjører clanker-workflow 0.3.1, uten sperre-hooken. Den ekte økt-prøven fra
   slice 5 er ikke gjentatt med den nye `guard.sh`.

## For later

- Etter merge av PR #5: `audit-repo.sh ClankerFarm/clanker-farm-standard` (forventet 0
  avvik), og `claude plugin update` hos begge, så én blokkert kommando i en ekte økt.
- Funn fra review som ikke er tatt, står i `plan.md` (Done, 2026-12-04) med grunn.
