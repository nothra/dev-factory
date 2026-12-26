# Task 141: pipeline-modelle-auf-5-6-heben

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Die Modell-Defaults der Pipeline von 5.5 auf 5.6 heben (`factory.defaults.yml`, Fallbacks in `scripts/run-pipeline.sh`).

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] GIVEN keine eigene `model_tiers`-Konfiguration WHEN die Pipeline ein Modell wählt THEN nimmt sie
      `claude-opus-5-6` (heavy) bzw. `claude-sonnet-5-6` (light).

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->

- **Refactoring:** keine Änderung nötig. Die Fallback-IDs in `run-pipeline.sh` bleiben neben `factory.defaults.yml`
  bestehen (Entfernen änderte das Verhalten bei leerem Config-Wert); der #141-Test vergleicht beide Stellen.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
<!-- Wird durch /review befüllt -->

## Testunabhängigkeit
- Tests: Sub-Agent factory-test

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->
Zwei Lessons: Fallback-Test bei doppeltem Wert (`testing.md`), zsh und `$VAR:` (`factory-workflow.md`). Report: `tasks/codify-141.md`.

PR-Shepherd 2026-12-26: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `chore/141-pipeline-modelle-auf-5-6-heben`
Erstellt: 2026-12-24 12:47
