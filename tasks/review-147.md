# Review: Task 147

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

Zweite Runde. Die sechs Findings der ersten Runde sind behoben (Commit „Review-Findings zum ADR-Kollisions-Gate beheben“).
Einschränkung der Unabhängigkeit: Alle drei Sub-Agenten haben bei repo-weiten Suchen einzelne Zeilen des Reports der
ersten Runde gesehen.

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)
- [x] [qualitaet] `scripts/checks/adr-number-collision-check.sh:41` – Kein Test deckt den Unterordner-Filter ab: Die Fixture `archiv/040-alt.md` fällt schon durch den Anker der Regex heraus, ohne die Filterzeile bleibt der Testblock grün (Mutationslauf des Sub-Agenten; Regex-Verhalten nachgeprüft). Die Zeile wirkt nur bei Unterordnern der Form `040-app/anhang.md`; ohne Test könnte sie entfallen und den Push eines Konsumenten grundlos blockieren.

## Nitpicks (optional)
- [x] [logik, qualitaet, architektur] `scripts/checks/tests/run-tests.sh` (Abbild des echten Baums) – `${adr_path_123##*/}` zieht Unterordner flach; eine ADR in einem Unterordner würde dort mitzählen, obwohl der Check sie ignoriert.
- [x] [logik] `scripts/checks/adr-number-collision-check.sh:35-50` – Bei unaufgelöstem Index-Konflikt listet `git ls-files` denselben Pfad je Stage einmal, die ADR gälte als Dublette mit sich selbst (bestand vorher, nicht nachgestellt; `sort -u`).
- [x] [logik] `scripts/checks/adr-number-collision-check.sh:39-41` – Ist `docs/adr` ein Symlink oder Submodul, besteht der Check mit „0 ADRs“, ohne etwas zu prüfen (nicht nachgestellt, außerhalb der Spec). Nicht in diesem PR behoben, als Kleinfund in `docs/factory/kleinfunde.md` abgelegt.
- [x] [qualitaet] `scripts/checks/tests/run-tests.sh` (erster Fall im #147-Block) – `out_147` wird befüllt und nie gelesen.

## Positives
- Die Akzeptanzkriterien und Fehlerszenarien der Spec sind nach Codeprüfung erfüllt.
- Fail-closed bleibt je Verzeichnis erhalten; ein Lauf meldet die Dubletten beider Verzeichnisse.
- Die ausgelieferte Suite hängt nicht mehr von den ADRs eines Konsumenten ab und sichert sich gegen „leer grün“ ab.
- Die Doku benennt offen, dass CI `docs/adr/` nicht prüft.

## Empfehlung
NEEDS_REWORK
