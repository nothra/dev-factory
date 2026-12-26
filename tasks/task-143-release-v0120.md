# Task 143: release-v0120

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Release-PR nach Factory-ADR-063 Q1: Versionszeile in `docs/factory/FACTORY.md` auf v0.12.0, CHANGELOG-Abschnitt
„Unreleased" → `## v0.12.0 – 2026-12-26`. Gebündelt: #101, #110, #112, #122, #123, #134, #138, #141.

## Akzeptanzkriterien
- [x] GIVEN der Release-Branch WHEN `bash scripts/factory-release-check.sh v0.12.0` läuft THEN Exit 0
- [x] GIVEN der CHANGELOG WHEN ein Eintrag je Issue seit v0.11.0 gesucht wird THEN stehen alle acht darin

## Technische Notizen
- MINOR (neue Funktionen, Factory 0.x) → v0.12.0. Breaking nur für Umgebungen ohne Sub-Agenten.
- Kein Produktionscode, nur Version und CHANGELOG: Review, Test, Refactoring und Security-Review entfallen inhaltlich;
  der Release-Check und die Suiten sind der Test.
- Tag erst nach ausdrücklicher Freigabe; `release.yml` legt das Release an.

## Offene Fragen
-

## Review-Findings
Kein Review (nur Version und CHANGELOG).

## Codify-Notizen
Keine neuen Regeln.

---
Branch: `docs/143-release-v0120`
Erstellt: 2026-12-26 02:02
