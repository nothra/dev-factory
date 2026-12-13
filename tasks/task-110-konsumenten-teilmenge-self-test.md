# Task 110: konsumenten-teilmenge-self-test

## Status
- [x] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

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
- [ ] AK12
- [x] AK13
- [x] AK14
- [x] F1
- [x] F2
- [x] F3
- [x] F4
- [x] F5
- [x] F6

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
- Offen: AK12 für `.claude/commands/setup-project.md` – der Satz zu `commands.test` steht noch aus (Freigabe für die
  Skill-Datei nötig); `OPERATING.md` ist erledigt.

Notizen aus `/implement`:
- Die Vorgabe `FACTORY_{LINT,TEST,COVERAGE}_COMMAND` vom Kopf der Suite nahm bisher Gruppe G zurück. Nach dem Umzug steht das
  `unset` in `run-tests.sh` an der alten Stelle (vor #55 Gruppe F); die Teilmenge setzt die Vorgabe selbst.
- `mk_start_work_fixture_431`/`run_start_work_431` (vorher Ende von Gruppe G) nutzen Suite (#55 F) und Teilmenge (Gruppe H,
  /test) – deshalb in `lib/assert-helpers.sh`. `DEFAULTS` (Stufe-2.6) und `GATE_LIB_431` (#55 F) sind dort neu gesetzt.
- Leeres `FACTORY_RELEASE_WAIT_TRIES` gilt wie nicht gesetzt (Default), wie bei `pr-check-wait.sh`.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/110-konsumenten-teilmenge-self-test`
Erstellt: 2026-12-13 17:51
