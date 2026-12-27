# Task 153: release-v0130

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Release-PR nach Factory-ADR-063 Q1: Versionszeile in `docs/factory/FACTORY.md` auf v0.13.0, CHANGELOG-Abschnitt
„Unreleased" → `## v0.13.0 – 2026-12-27`. Gebündelt: #99, #145, #147.

## Akzeptanzkriterien
- [x] GIVEN der Release-Branch WHEN `bash scripts/factory-release-check.sh v0.13.0` läuft THEN Exit 0
- [x] GIVEN der CHANGELOG WHEN ein Eintrag je Issue seit v0.12.0 gesucht wird THEN stehen alle drei darin

## Technische Notizen
- MINOR (neues Verhalten im Gate, Factory 0.x) → v0.13.0.
- Kein Produktionscode, nur Version und CHANGELOG: Review, Test, Refactoring und Security-Review entfallen inhaltlich;
  der Release-Check und die CI-Suiten sind der Test.
- Freigabe: Auftrag „erstelle ein neues Release"; `release.yml` legt das Release nach dem Tag an.

## Offene Fragen
-

## Review-Findings
Kein Review (nur Version und CHANGELOG).

## Codify-Notizen
Keine neuen Regeln.

---
Branch: `docs/153-release-v0130`
Erstellt: 2026-12-27 04:26
