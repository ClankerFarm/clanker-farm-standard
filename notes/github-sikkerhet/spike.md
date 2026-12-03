# Spike: Ed25519-signering i CI verifiseres med appens kode (slice 1)

- **Repo/gren:** ExcelKeyTips `spike/ed25519`, commit `c0942f7`, draft-PR
  [ClankerFarm/ExcelKeyTips#14](https://github.com/ClankerFarm/ExcelKeyTips/pull/14). Merges ikke.
- **CI-kjøring:** `spike-ed25519` run 47153285142 og `ci`, begge grønne på `macos-15`.

## Format

- Offentlig nøkkel: rå 32 byte, base64 (44 tegn). Bygges inn i appen.
- Privat nøkkel: rå 32 byte, base64, fil med modus 600. Skrives aldri ut.
- `ExcelKeyTips.zip.sig`: rå 64 byte Ed25519-signatur over zip-bytene, base64 (88 tegn + linjeskift).
- `swift tools/release-sign.swift keygen PRIVAT OFFENTLIG` og `… sign PRIVAT FIL`.
- `UpdateSignature.verify(data:signature:publicKey:) -> Bool`; feilformet input gir `false`.

## Resultat

| # | Hva | Resultat |
|---|---|---|
| S1 | Zip bygd og signert i CI på `macos-15`, artifact lastet ned og verifisert lokalt med `UpdateSignature` | Gyldig |
| — | Samme signatur mot zip med én ekstra byte (lokalt) | Ugyldig |
| — | `tools/spike-verify/test.sh` lokalt og i CI: riktig, endret fil, annen nøkkel, ikke base64, tom | 5/5 som ventet |

CI-loggen viser bare «signert, SHA-256 4bfbf3a0…» og «gyldig», ikke nøkkelmateriale (R6).
Appen bygger fortsatt med `CI_UNSIGNED=1 ./build.sh` med den nye filen.

## Funn utenfor spiken

`Updater.repo` i ExcelKeyTips er `"ExcelKeyTips/ExcelKeyTips"`. Kontoen `ExcelKeyTips` finnes
ikke på GitHub; navnet virker bare fordi GitHub videresender det gamle repo-navnet til
`ClankerFarm/ExcelKeyTips`. Registrerer noen kontoen `ExcelKeyTips` og lager repoet
`ExcelKeyTips`, slutter videresendingen, og installerte apper (1.0.10 og eldre, uten
signatursjekk) henter oppdateringer derfra. Slice 4 retter det for nye versjoner, men ikke for
dem som allerede er installert.

## Anbefaling

**Gå videre.** Verktøykjeden og appen er enige om formatet. Slice 4 tar med
`release-sign.swift` og `UpdateSignature.swift` som de er, og legger S3–S7 som Swift-tester.

I tillegg, før slice 4: én av dere registrerer kontoen `ExcelKeyTips` på GitHub (eller en
organisasjon med det navnet) så ingen andre kan ta den, og `Updater.repo` settes til
`ClankerFarm/ExcelKeyTips` i slice 4.

Etterpå: lukk PR #14 og slett grenen `spike/ed25519`.
