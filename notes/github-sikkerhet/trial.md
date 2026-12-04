# Trial: GitHub-sikkerhet og oppsett

- **Commit:** `f517631` (gren `sikkerhet/github-oppsett`, draft-PR #5), arbeidstreet rent.
- **Dato:** 2026-12-04.
- **Baseline:** ingen tidligere trial. Sammenlignet med resultatene i `plan.md` (Done) og med
  `main`, der hook-, audit- og mal-testene ikke finnes ennå.
- **Testdata:** oppdiktet. Testskriptene lager sine egne repoer, nøkler og falsk `gh` i en
  midlertidig mappe; utdata og logger lå utenfor repoet.

## Resultater

| # | Hva | Hvor | Resultat |
|---|---|---|---|
| Reg | JSON-sjekken (4 filer) | lokalt + CI | OK |
| Reg | `shellcheck` | CI (run 47219921948) | OK (ikke installert lokalt) |
| Krit. 7 | `scripts/test-guard.sh`: 30 «må stoppes», 16 «skal tillates», feilhåndtering | lokalt (bash 5 og 3.2) + CI | 46/46 |
| A1–A4 | `scripts/test-audit.sh` (falsk gh) | lokalt + CI | 33/33 |
| A6 | `scripts/test-templates.sh` | lokalt + CI | OK |
| A5 | gitleaks stopper en oppdiktet nøkkel i en tidligere commit | CI | OK (hoppes over lokalt, med melding) |
| — | gitleaks-jobben på hele historikken | CI | «no leaks found» |
| Krit. 1 | `two_factor_requirement_enabled`, `filter=2fa_disabled` | live | `true`, 0 |
| Krit. 3, 4, 9 | `audit-repo.sh ClankerFarm/ExcelKeyTips` | live | 0 avvik (40 OK) |
| Krit. 9 | `audit-repo.sh ClankerFarm/prosjekter` | live | 0 avvik (27 OK), på andre forsøk; se funn 1 |
| Krit. 9 | `audit-repo.sh ClankerFarm/clanker-farm-standard` | live | 1 avvik: gitleaks-jobb mangler på `main` (ventet til PR #5 er merget). Første forsøk tapt på «connection reset by peer» (plattform, ikke avgjørende) |
| Krit. 5, R3 | `v1.0.13`: `.dmg`, `.zip`, `.sha256`, `.sig`; immutable | live | OK |
| Krit. 5 | `.sig` verifisert med `tools/release-sign.swift verify` mot nøkkelen i `UpdateKeys.swift` | lokalt | «gyldig»; zip med én ekstra byte avvist; SHA-256 stemmer |
| Krit. 6, S2–S8 | Swift-testene i ExcelKeyTips | CI `ci` på `main` b42fa94 | grønn |
| Krit. 2 | — | — | utgår (beslutning) |
| Krit. 8 | dokumentene beskriver beslutningene | — | utvikleren leser `VURDERING.md` |

Sammenlignet med baseline: ingen regresjon. Audit-tallene er de samme som ved slutten av
slice 2 (0, 0, 1).

## Funn

1. **`audit-repo.sh` hopper over 2FA-sjekken når API-kallet feiler.** Første kjøring på
   `prosjekter` ga «HOPPER 2FA kreves i organisasjonen (… krever eierrettigheter)» og exit 0;
   andre kjøring ga OK. `try null` gjør en nettverksfeil om til `null`, som tolkes som «ikke
   eier». En feil på nettet kan altså gi en grønn audit uten 2FA-sjekk. Review av PR #5 fant
   samme feil tre steder til (`beta`-grenen, releaser/`release.yml`, og lesing av
   `release.yml`), som kunne hoppe over hele release-sjekken. *Rettet i review:* alle
   API-kall går gjennom `fetch`, som bare godtar 404 som «finnes ikke» og ellers avslutter
   med exit 2; også i `apply-repo.sh`.
2. Testskriptene bruker `mktemp -d`, som i Claude Codes sandbox på macOS havner utenfor
   tillatt område uansett `TMPDIR`. Kjørt utenfor sandboxen; ikke en feil i koden.
3. Denne økten kjører clanker-workflow 0.3.1. Sperre-hooken (0.4.0) virker for dere først
   når PR #5 er merget og hver har kjørt `claude plugin update`.

## For later

- Funn 1: rettet i review (se over); ny trial på commiten etter review.
- Etter merge av PR #5: kjør `audit-repo.sh ClankerFarm/clanker-farm-standard` igjen
  (forventet 0 avvik), og prøv en blokkert kommando etter `claude plugin update`.
