# Task 166: release-v0140

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Release-PR nach Factory-ADR-063 Q1: Versionszeile in `docs/factory/FACTORY.md` auf v0.14.0, CHANGELOG-Abschnitt
„Unreleased" → `## v0.14.0 – 2026-12-29`. Gebündelt: #94, #117, #118, #156, #157, #158, #164.

## Akzeptanzkriterien
- [x] GIVEN der Release-Branch WHEN `bash scripts/factory-release-check.sh v0.14.0` läuft THEN Exit 0
- [x] GIVEN der CHANGELOG WHEN ein Eintrag je Änderung seit v0.13.0 gesucht wird THEN stehen alle darin

## Technische Notizen
- MINOR (neues Verhalten, Umbenennung `FACTORY_STAGE` bricht; Factory 0.x) → v0.14.0.
- Kein Produktionscode, nur Version und CHANGELOG: Review, Test, Refactoring und Security-Review entfallen inhaltlich;
  der Release-Check und die CI-Suiten sind der Test.
- Freigabe: Auftrag „Erstelle ein neues Release"; `release.yml` legt das Release nach dem Tag an.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
Kein Review (nur Version und CHANGELOG).

## Codify-Notizen
Keine neuen Regeln.

---
Branch: `docs/166-release-v0140`
Erstellt: 2026-12-29 01:44
