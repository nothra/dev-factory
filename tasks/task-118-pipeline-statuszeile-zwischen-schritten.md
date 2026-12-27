# Task 118: pipeline-statuszeile-zwischen-schritten

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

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
- Stand der Prüfungen nach der zweiten Rework-Runde (2026-12-27, macOS): ausgelieferte Suite samt Gruppe #118 4216 grün,
  0 rot, Projekt-Suite 669 grün, 0 rot, `pre-commit.sh` samt Lint grün.
- Stand nach `/test` (2026-12-28, macOS): ausgelieferte Suite 4223 grün, 0 rot, Projekt-Suite 669 grün, 0 rot. Die 7 neuen
  Prüfungen sind nicht per Mutation belegt. Eine Coverage-Zahl gibt es nicht, die Suite steht stellvertretend.

## Blocker
Keine offenen. 2026-12-27: Beide Patches für die gesperrte `.claude/commands/pipeline.md` wurden von Hand angewendet.

## Offene Fragen
Keine.

## Review-Findings
<!-- Wird durch /review befüllt -->
Rework zu `tasks/review-118.md` (2026-12-27):
- Per Patch angewendet: Zeitlimit beim Hintergrundstart und Einleitung von `pipeline.md` (beide wichtigen Findings).
- Umgesetzt: Kommentar an `begin_step` in `run_skill`, eigene Dauer je Rework-Runde getestet, AK118.10-Prüfung am ganzen
  Anweisungssatz, FS118.3-Prüfung über `assert_events_118`, Statuszeile in `OPERATING.md`, Verweis auf `commit_310`.
- Offen für `/refactor`: `measure_process_metrics_on_exit` umbenennen, Prädikat für `PR_SHEPHERD`.
- Bewusst belassen: Die Prüfungen an `format_duration` und `print_step_status` scheitern bei einer Umbenennung laut.

Rework zur zweiten Review-Runde (2026-12-27):
- Wichtiges Finding umgesetzt: `FACTORY.md` nennt beim Kernprinzip den Start über `/pipeline` als einzige Ausnahme (mit Test).
  Factory-ADR-002 und -004 bleiben als historische Entscheidungen unverändert.
- Umgesetzt: Kommentar an `finish_step`, Testort in der Spec, Dry-Run-Fälle unabhängig von der Reihenfolge.
- Offen für `/refactor`: unverändert die beiden Punkte oben.
- Offen, optional, nur von Hand möglich (`.claude/**` gesperrt, auch der Patch-Entwurf wurde abgelehnt): in
  `.claude/commands/pipeline.md:23` nach „`BASH_MAX_TIMEOUT_MS` zu erhöhen" ergänzen: „; setze `timeout` dann auf den
  erhöhten Wert".
- Bewusst belassen: Namen und Voraussetzungen der geteilten Test-Helfer, sie entsprechen dem Bestand.

Refactoring (2026-12-28), beide für `/refactor` offenen Punkte erledigt:
- `measure_process_metrics_on_exit` heißt `on_pipeline_exit`; die Namensprüfungen in `run-tests.sh` und die Erwähnung in
  `bash-gotchas.md` §12 sind nachgezogen.
- `pr_shepherd_enabled` bündelt die Auswertung von `PR_SHEPHERD`.
- Dazu ein Kommentar zur Rückreferenz `\4` in `events_118`.
- Stand danach (macOS): ausgelieferte Suite 4223 grün, 0 rot, Projekt-Suite 669 grün, 0 rot, `pre-commit.sh` grün.

## Testunabhängigkeit
- Tests: Sub-Agent factory-test

## PR-Shepherd
PR-Shepherd 2026-12-28: keine offenen Review-Kommentare, Branch auf Stand von `main`, CI läuft noch – Draft wird nach
diesem Commit aufgelöst und der Merge angefordert.

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->
Zwei Factory-Lessons und zwei Kleinfunde, siehe `tasks/codify-118.md`.

---
Branch: `feature/118-pipeline-statuszeile-zwischen-schritten`
Erstellt: 2026-12-27 12:54
