# Task 158: codify-turn-limit-anheben

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
`skills.codify.max_turns` in `factory.defaults.yml` von 8 auf 20 anheben. `/codify` riss das Limit in 15 von 22 Läufen
mit Telemetrie mindestens einmal (Turns aus den Input-Tokens abgeleitet); in den Tasks 55, 66, 92 und 94 scheiterten alle
drei Versuche und die Pipeline brach ab. `/pr-shepherd` bleibt bei 8: kein Abbruch belegt (Entscheidung des Menschen).

## Akzeptanzkriterien
- [x] AK1: GIVEN die Defaults ohne Override WHEN `run-pipeline.sh` `/codify` startet THEN mit `max 20 turns`
- [x] AK2: `/pr-shepherd` behält `max_turns: 8`
- [x] AK3: Der Kleinfund „`/codify` scheitert … am Turn-Limit" ist aus `docs/factory/kleinfunde.md` gelöscht
- [x] AK4: `CHANGELOG.md` nennt die Änderung

## Technische Notizen
20 statt der 15 aus dem Kleinfund: Läufe brauchten über mehrere Versuche zusammen bis zu 21 Turns, 20 entspricht `/test` und
`/refactor`. Keine Spec und kein ADR: ein Config-Wert, Tests in `consumer-subset-tests.sh` und `run-tests.sh` (#49 AK17).

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
Runde 1: APPROVED, nur drei Nitpicks (behoben); Details in `review-158.md`.

## Testunabhängigkeit
- Tests: Sub-Agent factory-test

## Refactoring-Notizen
Kein Verhalten geändert, keine Struktur umgebaut. Die drei Nitpicks aus `review-158.md` sind behoben: `@reason` nennt die
Herkunft der Zahlen (Input-Tokens, Task 66 ohne CSV) und die Wahl von 20, `CHANGELOG.md` die Ableitung, ein Kommentar am
AK17-Test die Abweichung zu Spec 49. Zahlen gegen `tasks/telemetry-*.csv` nachgerechnet. Suite: 4165 grün, 0 rot.

## Codify-Notizen
Keine neuen Regeln; Begründung in `codify-158.md`.

## Abschluss-Notizen
PR-Shepherd 2026-12-27: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `fix/158-codify-turn-limit-anheben`
Erstellt: 2026-12-27 11:47
