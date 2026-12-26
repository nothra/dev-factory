# Task 141: pipeline-modelle-auf-5-6-heben

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Die Modell-Defaults der Pipeline von 5.5 auf 5.6 heben (`factory.defaults.yml`, Fallbacks in `scripts/run-pipeline.sh`).

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] GIVEN keine eigene `model_tiers`-Konfiguration WHEN die Pipeline ein Modell wählt THEN nimmt sie
      `claude-opus-5-6` (heavy) bzw. `claude-sonnet-5-6` (light).

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
<!-- Wird durch /review befüllt -->

## Testunabhängigkeit
- Tests: Sub-Agent factory-test

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `chore/141-pipeline-modelle-auf-5-6-heben`
Erstellt: 2026-12-24 12:47
