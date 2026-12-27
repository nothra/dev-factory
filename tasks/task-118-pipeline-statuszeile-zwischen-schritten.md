# Task 118: pipeline-statuszeile-zwischen-schritten

## Status
- [x] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
`scripts/run-pipeline.sh` gibt an jedem Übergang zwischen zwei Skills eine einzeilige Statusinformation aus (Uhrzeit, Schritt,
Dauer, Gesamtlaufzeit, nächster Schritt) und bei einem Abbruch eine Abbruchzeile.

Spec: `docs/specs/spec-118-pipeline-statuszeile-zwischen-schritten.md`

## Akzeptanzkriterien
Wortlaut in der Spec.
- [x] AK118.1 · Eine Zeile je Schritt
- [x] AK118.2 · Richtiger Nachfolger
- [x] AK118.3 · Rework
- [x] AK118.4 · PR Shepherd
- [x] AK118.5 · Letzter Schritt
- [x] AK118.6 · Dauer
- [x] AK118.7 · Dry-Run
- [x] AK118.8 · Bestand unverändert
- [x] AK118.9 · Portabel
- [x] AK118.10 · Weitergabe durch die Session
- [x] AK118.11 · Reihenfolge in `pipeline.md`
- [x] AK118.12 · Verhaltenstest
- [x] FS118.1 · Abbruch in einem Schritt
- [x] FS118.2 · Abbruch im Abschluss
- [x] FS118.3 · Abbruch vor dem ersten Schritt
- [x] FS118.4 · Kein Einfluss auf den Lauf

## Technische Notizen
- `.claude/commands/pipeline.md` (AK118.10, AK118.11) ist für Agenten gesperrt: Patch-Workflow, ein Mensch wendet ihn an
  (`docs/factory/lessons/factory-workflow.md`).
- Der nächste Schritt nach `/review` steht erst nach der Verdict-Auswertung und `circuit_breaker_check` fest.
- `--dry-run` ohne vorhandenen `APPROVED`-Report endet wie bisher im Circuit Breaker (Exit 2), also mit Abbruchzeile.
- Die Tests stehen als eigene Gruppe in `scripts/checks/tests/factory-lock-118-tests.sh`, die `run-tests.sh` per Glob startet
  (die Spec nennt nur `run-tests.sh`): so sind sie allein startbar. `_mk_pipe_repo`, `scaffold_310` und `commit_310` sind
  dafür inhaltlich unverändert nach `scripts/checks/tests/lib/assert-helpers.sh` umgezogen.
- Schritt und Startzeit liegen in `CURRENT_STEP`/`STEP_STARTED_AT`. `finish_step` meldet den Schritt und setzt den Nachfolger;
  die Abbruchzeile kommt aus dem bestehenden EXIT-Trap und entfällt, sobald der Endzustand verifiziert ist.
- Die Telemetrie-Ernte nach `/codify` läuft hinter der Statuszeile und zählt nicht zur Schrittdauer.
- Stand der Prüfungen (2026-12-27): ausgelieferte Suite im Container 4210 grün, 3 rot (nur AK118.10/AK118.11, vor dem Patch),
  Projekt-Suite 669 grün, 0 rot, `pre-commit.sh` samt Lint grün, Gruppe #118 auch auf macOS mit bash 3.2 gelaufen.
  Nach Anwenden des Patches: Gruppe #118 auf macOS 48 grün, 0 rot.

## Blocker
Keine offenen. 2026-12-27: Der Patch für die gesperrte `.claude/commands/pipeline.md` wurde von Hand angewendet.

## Offene Fragen
Keine.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/118-pipeline-statuszeile-zwischen-schritten`
Erstellt: 2026-12-27 12:54
