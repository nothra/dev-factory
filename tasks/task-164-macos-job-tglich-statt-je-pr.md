# Task 164: macos-job-tglich-statt-je-pr

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Der CI-Job `factory-self-test-macos` wird bei PRs oft abgebrochen, weil GitHub keinen macOS-Runner zuteilt (20 von 76 Jobs
vom 2026-12-26 bis 2026-12-28, je nach 15 min und ohne gelaufenen Schritt). Er soll täglich auf `main` und per Handstart
laufen, nicht mehr je PR (Entscheidung des Menschen, 2026-12-28).

## Akzeptanzkriterien
- [x] AK1: GIVEN `ci.yml` WHEN der tägliche Zeitplan greift oder jemand den Workflow von Hand startet THEN läuft
  `factory-self-test-macos` mit bash 3.2 und der vollen ausgelieferten Suite
- [x] AK2: GIVEN ein PR oder ein Push auf `main` WHEN CI läuft THEN startet der macOS-Job nicht; `shell-changes` entfällt
- [x] AK3: ADR-067, Spec 55, `OWNERSHIP.md` und `CHANGELOG.md` nennen den neuen Auslöser

## Technische Notizen
- Der Job bleibt in `ci.yml` (Spec 55 AK-H4). `lint` und `project-self-test` laufen beim Zeitplan mit; eine Bedingung an
  Required Checks wäre das größere Risiko als zwei kurze Linux-Jobs am Tag.
- Kein eigener ADR: Nachtrag in Factory-ADR-067, dessen §6 den Auslöser nannte.
- Zeitplan und Handstart wirken erst, wenn `ci.yml` auf `main` liegt; der erste echte Lauf ist Nachtest nach dem Merge.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
Runde 1: NEEDS_REWORK, ein wichtiges Finding (Zuständigkeit für einen roten Tageslauf) und sieben Nitpicks; behoben bzw. per Entscheidung des Menschen
erledigt (händische Prüfung durch den Maintainer, Job bleibt in `ci.yml`).
Runde 2: APPROVED, nur Nitpicks; Details in `review-164.md`.

## Testunabhängigkeit
- Tests: Sub-Agent factory-test

## Refactoring-Notizen
- `run-tests.sh`: Bedingung im Guard für Required Jobs in die Variable `is_unconditional` gezogen (Zeile war rund 150 Zeichen lang).
- `ci.yml`, `run-tests.sh`: Kommentare nennen nur noch die weiter geltenden Spec-55-Kriterien AK-H1/H3/H4.
- Vorher und nachher gleich: Projekt-Suite 696 grün, ausgelieferte Suite 4295 grün, 0 rot.

## Codify-Notizen
Eine neue Lesson (CI-Job ohne Runner erkennen); Begründung in `codify-164.md`.

## Abschluss-Notizen
2026-12-28: Alle Schritte durchlaufen, Security-Review PASSED. Nachtest nach dem Merge: macOS-Job einmal von Hand starten.

PR-Shepherd 2026-12-29: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `chore/164-macos-job-tglich-statt-je-pr`
Erstellt: 2026-12-28 20:50
