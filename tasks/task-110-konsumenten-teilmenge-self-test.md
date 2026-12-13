# Task 110: konsumenten-teilmenge-self-test

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Konsumenten-Teilmenge der Self-Test-Suite (ADR-068 §5, Folge-Task B). Spec: `docs/specs/spec-110-konsumenten-teilmenge-self-test.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] AK1
- [x] AK2
- [x] AK3
- [x] AK4
- [x] AK5
- [x] AK6
- [x] AK7
- [x] AK8
- [x] AK9
- [x] AK10
- [x] AK11
- [x] AK12
- [x] AK13
- [x] AK14
- [x] F1
- [x] F2
- [x] F3
- [x] F4
- [x] F5
- [x] F6
- [x] F7 (Security-Review: Herkunft des Tag-Commits)

(Wortlaut je Kriterium in der Spec.)

## Technische Notizen
Entscheidungen: ADR-068 Nachtrag 2026-12-13 (E-B1–E-B4), ADR-029 Nachtrag 2026-12-13. Hinweise für `/implement`:

- **Teilmengen-Datei** `scripts/checks/tests/consumer-subset-tests.sh` nach dem Muster der `factory-lock-*-tests.sh`:
  Libs `assert-helpers` + `test-groups` sourcen, Variablen (`CHECKS_DIR`, `SCRIPTS_DIR`, `FACTORY_ROOT`, `PIPELINE` …) selbst
  setzen, am Ende `test_group_finish`. Abschnitte **unverändert** umziehen (Abschnitts-Header bleiben, der Drift-Guard liest sie).
  Ohne yq: eine rote Assertion statt stiller Skip (F2).
- **Volle Suite:** `test_group_start consumer-subset …` neben dem Glob; die Datei in `TEST_GROUP_FILES_52` bzw.
  `SHIPPED_TESTS_28` aufnehmen. Drift-Guard: Soll-Liste der Abschnitts-Header im Test festgeschrieben, Vergleich mit den
  Headern der Datei, und keiner davon in `run-tests.sh`.
- **Auswahl** `scripts/checks/factory-self-test.sh`: `factory.lock` im Repo-Root (`FACTORY_DIR` überschreibbar) → Teilmenge,
  sonst volle Suite; `exec`, damit der Exit-Code durchgeht; fehlendes Ziel → Exit 2.
- **Release-Wartestufe** in `scripts/factory-release-check.sh --self-test <tag>`: SHA über `git rev-parse "<tag>^{commit}"`,
  `gh api "repos/$GITHUB_REPOSITORY/commits/<sha>/check-runs?check_name=factory-self-test&filter=all"`, jq: App
  `github-actions`, höchste `id`. Testbar über einen Fake-`gh` im PATH und `FACTORY_RELEASE_WAIT_INTERVAL=0`.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

Notizen aus `/implement`:
- Die Vorgabe `FACTORY_{LINT,TEST,COVERAGE}_COMMAND` vom Kopf der Suite nahm bisher Gruppe G zurück. Nach dem Umzug steht das
  `unset` in `run-tests.sh` an der alten Stelle (vor #55 Gruppe F); die Teilmenge setzt die Vorgabe selbst.
- `mk_start_work_fixture_431`/`run_start_work_431` (vorher Ende von Gruppe G) nutzen Suite (#55 F) und Teilmenge (Gruppe H,
  /test) – deshalb in `lib/assert-helpers.sh`. `DEFAULTS` (Stufe-2.6) und `GATE_LIB_431` (#55 F) sind dort neu gesetzt.
- Leeres `FACTORY_RELEASE_WAIT_TRIES` gilt wie nicht gesetzt (Default), wie bei `pr-check-wait.sh`.

Notizen aus `/test` (kein Coverage-Werkzeug für Bash; Abdeckung je Kriterium):
- AK2–AK14 und F1–F6 haben je mindestens einen Positiv- und einen Negativtest in `factory-lock-110-tests.sh`, `release.yml`
  (AK11) in der Projekt-Suite. Ergänzt: weitere Conclusions (`neutral`, `skipped`, `timed_out`) brechen sofort ab, ohne gh
  bzw. ohne jq gibt es sofort Exit 2, eine nicht lesbare Suite ergibt Exit 2, ein yq ohne Versionsausgabe ist ein Fund.
- AK1 (Teilmenge allein startbar, Exit nur ohne Rot) prüft kein eigener Test: Der Abschluss läuft über `test_group_finish`
  (Vertrag aus #52/ADR-066, dort getestet). Den Einzellauf belegt der CI-Job beim Konsumenten und `/review` (201 bzw.
  185 grün). Ein Einzellauf in der Testgruppe würde die Suite um ~30 s verlängern.
- Alle Tests sind deterministisch: Wartestufe mit `FACTORY_RELEASE_WAIT_INTERVAL=0`, Fake-gh/-yq nur mit Builtins, kein Netz.

Notizen aus `/refactor` (kein neues Verhalten, Testgruppe vorher und nachher 78/0):
- `factory-release-check.sh`: `wait_for_self_test` aufgeteilt in `require_wait_environment` (Einstellungen und Werkzeuge,
  Exit 2), `tag_commit` und die Warteschleife. Die App ist als Konstante `SELF_TEST_APP` benannt, statt als Literal im jq-Filter.
- `factory-lock-110-tests.sh`: Die vier rohen Aufrufe der Wartestufe laufen jetzt über `release_wait_110` mit optionalen
  Argumenten. Die Fälle „ohne GITHUB_REPOSITORY" und „Tag ohne Commit" prüfen nun auch die Ursache. Ein falsch platzierter
  Kommentar steht wieder am richtigen Testfall.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/110-konsumenten-teilmenge-self-test`
Erstellt: 2026-12-13 17:51

PR-Shepherd 2026-12-13: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.
