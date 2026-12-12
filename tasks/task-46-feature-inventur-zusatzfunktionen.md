# Task 46: feature-inventur-zusatzfunktionen

## Status
- [x] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Feature-Inventur der acht Pipeline-Zusatzfunktionen mit Nutzungsbeleg und Entscheidung je Funktion, als
ADR-068. Dazu der Grundsatz zur Self-Test-Suite beim Konsumenten (Teilmenge). Entscheidungs-Task: Entfernen und
Umsetzen folgen in eigenen Tasks. Spec: `docs/specs/spec-46-feature-inventur-zusatzfunktionen.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [ ] AK1 · Entscheidung je Funktion mit Beleg und Testkosten in ADR-068 §1
- [ ] AK2 · Beleglücke und Neubewertungs-Kriterium für Telemetrie, Modell-Tier, Prozess-Metriken (ADR-068 §1)
- [ ] AK3 · Umfang „factory-poll entfällt“ inkl. CI-Weg `FACTORY_CREATE_ISSUE_TOKEN` (ADR-068 §2)
- [ ] AK4 · Issue-Einordnung für T3 (ADR-068 §6), deckungsgleich mit §1
- [ ] AK5 · Grundsatz Konsumenten-Teilmenge (ADR-068 §5)
- [ ] AK6 · ADR-Index, Herkunftsbegriffe nur qualifiziert, ADR-Links gültig
- [ ] AK7 · Folge-Tasks A und B benannt (ADR-068 §7); Anlage nur nach Freigabe

## Technische Notizen
- ADR-068 (neu), Zeile in `docs/factory/adr/README.md`. Für Spec und ADR greifen die vorhandenen Glob-Zeilen in
  `OWNERSHIP.md` (`docs/specs/**`, `docs/factory/adr/**`).
- ADR-008 bleibt bis zum Merge von Folge-Task A „Accepted“; erst dann „Superseded by ADR-068“.
- Guard `#426 AK-B1` (`scripts/checks/tests/run-tests.sh`, feste ADR-Nummernliste) um `068` ergänzt – wie bei ADR-067.
- Kein Produktionscode, keine Config. `run-pipeline.sh` bleibt unverändert.

## Offene Fragen
- [x] Entscheidungen je Funktion – vom Entwickler bestätigt (2026-12-12)
- Randbefunde (Turn-Budget invertiert bei statischem Override; `/codify` mit 8 Turns zu knapp): als Issue nur nach Freigabe

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/46-feature-inventur-zusatzfunktionen`
Erstellt: 2026-12-12 14:34
