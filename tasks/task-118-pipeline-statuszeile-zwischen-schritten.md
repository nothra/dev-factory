# Task 118: pipeline-statuszeile-zwischen-schritten

## Status
- [ ] In Bearbeitung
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
- [ ] AK118.1 · Eine Zeile je Schritt
- [ ] AK118.2 · Richtiger Nachfolger
- [ ] AK118.3 · Rework
- [ ] AK118.4 · PR Shepherd
- [ ] AK118.5 · Letzter Schritt
- [ ] AK118.6 · Dauer
- [ ] AK118.7 · Dry-Run
- [ ] AK118.8 · Bestand unverändert
- [ ] AK118.9 · Portabel
- [ ] AK118.10 · Weitergabe durch die Session
- [ ] AK118.11 · Reihenfolge in `pipeline.md`
- [ ] AK118.12 · Verhaltenstest
- [ ] FS118.1 · Abbruch in einem Schritt
- [ ] FS118.2 · Abbruch im Abschluss
- [ ] FS118.3 · Abbruch vor dem ersten Schritt
- [ ] FS118.4 · Kein Einfluss auf den Lauf

## Technische Notizen
- `.claude/commands/pipeline.md` (AK118.10, AK118.11) ist für Agenten gesperrt: Patch-Workflow, ein Mensch wendet ihn an
  (`docs/factory/lessons/factory-workflow.md`).
- Der nächste Schritt nach `/review` steht erst nach der Verdict-Auswertung und `circuit_breaker_check` fest.
- `--dry-run` ohne vorhandenen `APPROVED`-Report endet wie bisher im Circuit Breaker (Exit 2), also mit Abbruchzeile.

## Offene Fragen
Keine.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/118-pipeline-statuszeile-zwischen-schritten`
Erstellt: 2026-12-27 12:54
