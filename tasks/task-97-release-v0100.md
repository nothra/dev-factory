# Task 97: Release v0.10.0

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Release-PR nach Factory-ADR-063 Q1: Versionszeile in `docs/factory/FACTORY.md` auf v0.10.0, CHANGELOG-Abschnitt
„Unreleased" → `## v0.10.0 – 2026-12-06`. Gebündelt: #91 (PR #93), #92 (PR #96).

## Akzeptanzkriterien
- [x] GIVEN der Release-PR ist gemergt WHEN `bash scripts/factory-release-check.sh v0.10.0` läuft THEN Exit 0
- [x] GIVEN der CHANGELOG WHEN ein Eintrag je Issue seit v0.9.0 gesucht wird THEN stehen #91 und #92 darin (Einleitung
  mit Konsumenten-Hinweis ergänzt, `pre-commit.sh`-Eintrag um AK92.15, `/setup-project`-Stand ergänzt)

## Technische Notizen
- **Nummer:** MINOR (zwei `feat:` seit v0.9.0, nicht breaking, Factory 0.x) → v0.10.0. Reihenfolge laut Epic
  nothra/tch-gastro-services#424: erst dieses Release, dann der Update-PR im Konsumenten, dann nothra/tch-gastro-services#441 Phase 2.
- Kein Produktionscode, nur Version und CHANGELOG: Review/Test/Refactor/Security-Review entfallen inhaltlich; der Release-Check
  ist der Test.
- Tag erst nach ausdrücklicher Freigabe durch Ralf; `release.yml` legt das Release mit dem CHANGELOG-Abschnitt als Notes und
  dem Manifest `factory-release.json` an.

## Offene Fragen
-

## Review-Findings
-

## Codify-Notizen
Keine neuen Regeln.

---
Branch: `docs/97-release-v0100`
Erstellt: 2026-12-06 08:05
