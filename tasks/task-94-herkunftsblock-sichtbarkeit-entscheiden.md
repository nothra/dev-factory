# Task 94: herkunftsblock-sichtbarkeit-entscheiden

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Der Herkunftsblock und der Fund-Text aus `create_factory_issue` sind im öffentlichen Factory-Repo sichtbar. Das wird
bewusst akzeptiert und dokumentiert, dazu kommt eine Regel zur neutralen Formulierung von Funden.

Spec: [`docs/specs/spec-94-herkunftsblock-sichtbarkeit-entscheiden.md`](../docs/specs/spec-94-herkunftsblock-sichtbarkeit-entscheiden.md)

## Akzeptanzkriterien
Wortlaut in der Spec.

- [ ] AK94.1 · Sichtbarkeit benannt
- [ ] AK94.2 · Bewusst akzeptiert
- [ ] AK94.3 · Formulierungsregel
- [ ] AK94.4 · Eine Stelle
- [ ] AK94.5 · Hinweis vor der Einbindung
- [ ] AK94.6 · ADR-Nachtrag
- [ ] AK94.7 · Drift-Guard
- [ ] AK94.8 · Verhalten unverändert
- [ ] FS94.1 · Fund ohne Projektinhalt nicht verständlich

## Technische Notizen
- Reine Doku-Änderung plus Drift-Guard, kein Eingriff in `create-issue.sh` oder `content-guard.sh`.
- Vorbild für den Guard: Abschnitt „AK2.12" in `scripts/checks/tests/factory-lock-91-tests.sh`.
- ADR: Nachtrag in Factory-ADR-063 (zu E45), kein neuer ADR.

## Offene Fragen
Keine. Q1 und Q2 sind am 2026-12-27 entschieden (Spec → „Entscheidung").

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/94-herkunftsblock-sichtbarkeit-entscheiden`
Erstellt: 2026-12-27 08:43
