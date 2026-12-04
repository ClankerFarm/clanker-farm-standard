# Læring

Én linje per hendelse: hva som skjedde, og hva vi gjør annerledes neste gang.

- 2026-12-04 — Siril-oppgaven ble grillet ut fra appen som var installert (1.4.5, GTK3), før jeg leste koden i `master`. Der er GTK3 fjernet, og en del av funksjonene finnes allerede, så fire beslutninger måtte tas på nytt. **Neste gang:** `/cw-grill` leser hovedgrenen til mål-repoet før første runde, også når repoet må klones bare for lesing til en mappe for engangsfiler.
- 2026-12-04 — Review skjedde bare til slutt, og per push var den avhengig av GitHubs automatiske review. Et GitLab-repo som Siril ville ikke fått noen review per push. **Neste gang:** sjekk tidlig i planen hvilken review plattformen faktisk har.
- 2026-12-04 — `git switch -c <gren> origin/main` stoppet halvveis i sandkassen: filene byttet til `main`, men git pekte fortsatt på den gamle grenen, fordi `.git/config` ikke kunne skrives. Det ble rettet med `git symbolic-ref`. **Neste gang:** bruk `git switch -c <gren> --no-track origin/main` og sjekk `git branch --show-current` etterpå.
- 2026-12-04 — Siril sin macOS-jobb i det automatiske testløpet kjører ikke på forker. For macOS-kode er manuell testing på Macen det eneste beviset fra en faktisk kjøring. **Neste gang:** sjekk i planen hvilke CI-jobber som faktisk kjører der vi pusher.
- 2026-12-04 — To åpne PR-er (#5 og denne) øker begge plugin-versjonen. **Neste gang:** hold én skill-endring i én PR om gangen, eller øk versjonen først ved merge.
