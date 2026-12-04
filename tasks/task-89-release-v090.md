# Task 89: Release v0.9.0

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Release-PR nach Factory-ADR-063 Q1: Versionszeile in `docs/factory/FACTORY.md` auf v0.9.0, CHANGELOG-Abschnitt
„Unreleased" → `## v0.9.0 – 2026-12-04`. Gebündelt: #41, #43, #55, #60, #61, #62, #63, #64, #66, #67, #70, #72, #76, #81, #87.

## Akzeptanzkriterien
- [x] GIVEN der Release-PR ist gemergt WHEN `bash scripts/factory-release-check.sh v0.9.0` läuft THEN Exit 0
- [x] GIVEN der CHANGELOG WHEN ein Eintrag je Issue seit v0.8.0 gesucht wird THEN stehen alle oben genannten Nummern darin (#60, #61, #63, #64, #67, #72, #87 fehlten und sind ergänzt)

## Technische Notizen
- **Nummer:** MINOR (mehrere `feat:` seit v0.8.0, Breaking nur für selbst gehostete Runner, Factory 0.x) → v0.9.0, nicht v0.8.1
  (Entscheidung Ralf). T2b (nothra/tch-gastro-services#441) übernimmt diese Version.
- Kein Produktionscode, nur Version und CHANGELOG: Review/Test/Refactor/Security-Review entfallen inhaltlich; der Release-Check
  ist der Test.
- Tag danach durch den Menschen bzw. nach Freigabe auf `main`; `release.yml` legt das Release mit dem CHANGELOG-Abschnitt als
  Notes und dem Manifest an.

## Offene Fragen
-

## Review-Findings
-

## Codify-Notizen
Keine neuen Regeln. Fund: `/release-notes` schreibt laut Skill nach `docs/CHANGELOG.md` im Keep-a-Changelog-Format; dieses
Repo führt `CHANGELOG.md` im Wurzelverzeichnis mit eigenem Format (ADR-063 D6). Für den Release wurde dem Repo-Format gefolgt.

---
Branch: `docs/89-release-v090`
Erstellt: 2026-12-04 19:43
