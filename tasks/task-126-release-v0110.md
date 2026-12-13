# Task 126: release-v0110

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Release-PR nach Factory-ADR-063 Q1: Versionszeile in `docs/factory/FACTORY.md` auf v0.11.0, CHANGELOG-Abschnitt
„Unreleased" → `## v0.11.0 – 2026-12-13`. Gebündelt: #104/#95 (PR #105), #103 (PR #106), #83 (PR #107), #46 (PR #108),
#109 (PR #111), #124 (PR #125).

## Akzeptanzkriterien
- [x] GIVEN der Release-Branch WHEN `bash scripts/factory-release-check.sh v0.11.0` läuft THEN Exit 0 (lokal geprüft 2026-12-13)
- [x] GIVEN der CHANGELOG WHEN ein Eintrag je Issue seit v0.10.0 gesucht wird THEN stehen #46, #83, #95, #103, #104, #109
  und #124 darin (ergänzt: #46, #83, #103 `pr-check-wait.sh`; Einleitung mit Konsumenten-Schritten: `factory-poll`-Dateien
  löscht der Sync, Environment/Secret/Labels/PAT aufräumen, `--labels`-Ablehnung)

## Technische Notizen
- **Nummer:** MINOR (sechs `feat:` seit v0.10.0, Factory 0.x) → v0.11.0. Breaking nur für Konsumenten, die über
  `factory::run` gestartet haben. Reihenfolge laut Epic nothra/tch-gastro-services#424: erst dieses Release, dann der
  Update-PR im Konsumenten.
- Kein Produktionscode, nur Version und CHANGELOG: Review/Test/Refactor/Security-Review entfallen inhaltlich; der
  Release-Check ist der Test.
- Tag erst nach ausdrücklicher Freigabe durch Ralf; `release.yml` legt das Release mit dem CHANGELOG-Abschnitt als Notes
  und dem Manifest an.

## Offene Fragen
-

## Review-Findings
- Pre-Push rot (4×, `scripts/project/tests/run-tests.sh` #109 AK109.7): der Test las den Abschnitt `## Unreleased`, den das
  Release in `## v0.11.0` umbenennt. Jetzt liest er den Abschnitt über `factory-release-check.sh --notes v0.11.0`
  (dieselbe Extraktion wie die Release Notes); Projekt-Suite 517 grün, 0 rot.

## Codify-Notizen
Keine neuen Regeln.

---
Branch: `docs/126-release-v0110`
Erstellt: 2026-12-13 14:34
