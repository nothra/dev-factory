# Task 83: skill-pfade-namenszusatz

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Skills unter `.claude/commands/` nennen `tasks/task-$ARGUMENTS.md` / `docs/specs/spec-$ARGUMENTS.md`, die echten
Dateien heißen aber `task-<id>-<slug>.md` / `spec-<id>-<slug>.md` (Factory-ADR-013). Die Skills sollen das Muster mit
Namenszusatz nennen; ein Guard-Test verhindert den Rückfall. Spec: `docs/specs/spec-83-skill-pfade-namenszusatz.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [ ] AK1 – kein Skill nennt mehr `task-$ARGUMENTS.md`, `spec-$ARGUMENTS.md`, `task-<id>.md` oder `spec-<id>.md`; alle Stellen der Bestandstabelle nennen das Muster mit Namenszusatz
- [ ] AK2 – das Muster trifft genau die eine Datei, auch neben einer längeren ID desselben Präfixes (`task-6-…` / `task-67-…`)
- [ ] AK3 – Guard-Test in `scripts/checks/tests/run-tests.sh` grün, scannt alle `*.md` unter `.claude/commands/`
- [ ] AK4 – Mutationsbeleg: eingesetztes `tasks/task-$ARGUMENTS.md` bzw. `docs/specs/spec-$ARGUMENTS.md` macht den Guard rot mit Datei und Zeile
- [ ] AK5 – kein Fehlalarm auf `task-$ARGUMENTS` ohne `.md` (Commit-Messages)
- [ ] AK6 – fail-closed: keine `*.md` unter `.claude/commands/` → Guard rot

## Technische Notizen
- Kein ADR-Trigger (Konvention steht in Factory-ADR-013); `/architecture` übersprungen.
- `.claude/**` nur über den Patch-Workflow (`tasks/patch-83.diff`).
- Lösungsweg Muster statt aufgelöster Pfad aus `run-pipeline.sh` – Begründung in der Spec.

## Offene Fragen
Keine – siehe Spec, „Offene Fragen" (alle geklärt).

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/83-skill-pfade-namenszusatz`
Erstellt: 2026-12-12 13:04
