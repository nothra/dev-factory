# Task 81: stage3-interrupt-statt-rueckfrage

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Jeder Skill, den `run-pipeline.sh` aufruft (implement, review, test, refactor, security-review, codify,
pr-shepherd), trägt die Stage-3-Regel: unter `FACTORY_STAGE=3` keine Rückfrage, sondern
`scripts/raise-interrupt.sh`. Ein Guard-Test sichert das für alle aufgerufenen Skills ab.
Spec: `docs/specs/spec-81-stage3-interrupt-statt-rueckfrage.md`

## Akzeptanzkriterien
- [ ] AK1 – Stage-3-Regel in `review.md`, `test.md`, `refactor.md`, `security-review.md`, `codify.md`
- [ ] AK2 – `implement.md`: Regel allgemein, ADR-Sonderfall bleibt
- [ ] AK3 – `pr-shepherd.md`: bestehende Regel vom Guard erkannt, nicht abgeschwächt
- [ ] AK4 – Guard prüft jeden Skill aus `run_skill`-Aufrufen in `run-pipeline.sh` (Liste nicht hart kodiert)
- [ ] AK5 – Mutationsbeleg: Regel aus einem Skill entfernt → Guard rot mit Skill-Namen
- [ ] AK6 – leere Skill-Liste → Guard rot (fail-closed)
- [ ] AK7 – Regel nennt Grund mit Verweis auf ADR-004 und Vorfall

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `fix/81-stage3-interrupt-statt-rueckfrage`
Erstellt: 2026-12-03 22:40
