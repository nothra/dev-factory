# Task 171: pr-shepherd-turn-limit-und-endzustand

## Status
- [x] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Scheitert `/pr-shepherd` in der Pipeline am Turn-Limit, obwohl der PR gemergt oder Auto-Merge eingeschaltet ist, soll der Schritt
als Erfolg zählen. Dazu steigt das Limit von 8 auf 30, ein Interrupt stoppt sofort, und der Skill-Text vermeidet vergeudete Turns.

Spec: `docs/specs/spec-171-pr-shepherd-turn-limit-und-endzustand.md`

## Akzeptanzkriterien
Wortlaut (GIVEN/WHEN/THEN) in der Spec.

- [x] AK1: Endzustand erreicht
- [x] AK2: auch im letzten Versuch
- [x] AK3: Endzustand nicht erreicht
- [x] AK4: Interrupt hat Vorrang
- [x] AK5: Hinweis zum Fortsetzen
- [x] AK6: andere Skills unverändert
- [x] AK7: Turn-Limit 30
- [x] AK8: Skill-Regeln

## Technische Notizen
Kein ADR-Trigger; Nachtrag in Factory-ADR-040 genügt. `.claude/commands/pr-shepherd.md` über den Patch-Workflow ändern.

- Tests: `scripts/checks/tests/factory-lock-171-tests.sh` (echte Pipeline-Läufe mit `claude`- und `gh`-Stub).
- Der Hinweis zum Fortsetzen erscheint auch, wenn `/pr-shepherd` mit Exit 0 endet und einen Interrupt signalisiert hat.
## Offene Fragen
Keine.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `fix/171-pr-shepherd-turn-limit-und-endzustand`
Erstellt: 2027-01-01 22:29
