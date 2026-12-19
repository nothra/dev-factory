# Task 122: interrupt-sentinel-gitignoren

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Das transiente Interrupt-Sentinel `tasks/INTERRUPT-<id>.md` in den Factory-Anteil der `.gitignore`
(`docs/factory/gitignore.factory`) aufnehmen, damit breites Staging es nicht in Task-PRs trägt.
Spec: [`docs/specs/spec-122-interrupt-sentinel-gitignoren.md`](../docs/specs/spec-122-interrupt-sentinel-gitignoren.md).
Push-Gate gegen getrackte Sentinels ist bewusst nicht im Scope (Entscheidung Entwickler 2026-12-19).

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [ ] AK1 – Factory-Anteil `docs/factory/gitignore.factory` ignoriert `tasks/INTERRUPT-<id>.md`
- [ ] AK2 – zusammengesetzte `.gitignore` ignoriert es ebenfalls, `factory-sync.sh --compose --check` ohne Drift
- [ ] AK3 – `tasks/interrupt-log.jsonl`, Task-Dateien und `tasks/interrupt-<id>.md` bleiben nicht ignoriert
- [ ] AK4 – Kommentar grenzt Sentinel (transient) vom getrackten `interrupt-log.jsonl` ab
- [ ] AK5 – breites Staging (`git add -A`) nimmt ein vorhandenes Sentinel nicht in den Index
- [ ] AK6 – bestehende Tests zu `raise-interrupt.sh`, `interrupt-check.sh`, Pre-flight `run-pipeline.sh` bleiben grün
- [ ] AK7 – CHANGELOG „Unreleased" mit Eintrag zu #122 und Konsumenten-Hinweis `git rm --cached`

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->
Kein ADR-Trigger: reine Ignore-Regel im bestehenden Fragment-Mechanismus (Factory-ADR-063 Q2).

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->
- [ ] Push-Gate gegen getrackte Sentinels als Folge-Issue oder `kleinfunde.md`? Entscheidung bei `/codify`.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `fix/122-interrupt-sentinel-gitignoren`
Erstellt: 2026-12-19 09:38
