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
- [x] AK1 · Entscheidung je Funktion mit Beleg und Testkosten in ADR-068 §1
- [x] AK2 · Beleglücke und Neubewertungs-Kriterium für Telemetrie, Modell-Tier, Prozess-Metriken (ADR-068 §1)
- [x] AK3 · Umfang „factory-poll entfällt“ inkl. CI-Weg `FACTORY_CREATE_ISSUE_TOKEN` (ADR-068 §2)
- [x] AK4 · Issue-Einordnung für T3 (ADR-068 §6), deckungsgleich mit §1
- [x] AK5 · Grundsatz Konsumenten-Teilmenge (ADR-068 §5)
- [x] AK6 · ADR-Index, Herkunftsbegriffe nur qualifiziert, ADR-Links gültig
- [x] AK7 · Folge-Tasks A und B benannt (ADR-068 §7); Anlage nur nach Freigabe

## Technische Notizen
- ADR-068 (neu), Zeile in `docs/factory/adr/README.md`. Für Spec und ADR greifen die vorhandenen Glob-Zeilen in
  `OWNERSHIP.md` (`docs/specs/**`, `docs/factory/adr/**`).
- ADR-008 bleibt bis zum Merge von Folge-Task A „Accepted“; erst dann „Superseded by ADR-068“.
- Guard `#426 AK-B1` (`scripts/checks/tests/run-tests.sh`, feste ADR-Nummernliste) um `068` ergänzt – wie bei ADR-067.
- Kein Produktionscode, keine Config. `run-pipeline.sh` bleibt unverändert.
- /implement (2026-12-12): Entscheidungs-Task ohne Produktionscode – der „Test“ sind die Guards `#426 AK-B1/B3/B4`
  (B1 mit `068` in der Nummernliste). AK1–AK5/AK7 per Abgleich ADR-068 ↔ Spec, AK4-Deckung §6↔§1 geprüft (nothra/tch-gastro-services#288 und
  nothra/tch-gastro-services#290 → schließen). Alle 11 ADR-Links in ADR-068 zeigen auf vorhandene Dateien; Herkunftsbegriffe nur qualifiziert.
  Factory-Suite im Container: 3628 grün, 0 rot.

## Offene Fragen
- [x] Entscheidungen je Funktion – vom Maintainer bestätigt (2026-12-12)
- Randbefunde (Turn-Budget invertiert bei statischem Override; `/codify` mit 8 Turns zu knapp): als Issue nur nach Freigabe

## Review-Findings
<!-- Wird durch /review befüllt -->
- Runde 1 (`tasks/review-46.md`, NEEDS_REWORK): alle 8 wichtigen Findings behoben – ADR-068 §2 um „Zweites Token“,
  `factory::`-Denylist und veraltende Verweise ergänzt; §5 um Verhältnis zu ADR-064 D6, nicht erzwungene
  Release-Bedingung und weitere offene Punkte für B; Banner in ADR-008, Gegenverweise in ADR-063/064; Ursprungs-Referenzen
  qualifiziert; „Turn-Budget (Turn-Limit-Retry)“; Messherkunft angeglichen. 7 von 11 Nitpicks umgesetzt; offen: Auslöser
  der Neubewertung und Empfehlungs-Wortlaut (Maintainer-Entscheidung), Template-Abschnitt und README-Beziehung (bewusst).
  Suite im Container danach 3628 grün, 0 rot.

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/46-feature-inventur-zusatzfunktionen`
Erstellt: 2026-12-12 14:34
