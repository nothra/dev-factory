# Task 112: turn-budget-nicht-unter-max-turns

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
`select_max_turns` senkt das Turn-Budget nie unter das statische `max_turns` des Projekts: `max(Grundbudget, Stufe)`,
auch im Fail-Safe. Dazu kommen die Doku der Semantik (`max_turns` = Grundbudget und Untergrenze, Obergrenze 80, festes
Budget über `MAX_TURNS`), ein Nachtrag in ADR-065 und ein CHANGELOG-Eintrag.
Spec: [`docs/specs/spec-112-turn-budget-nicht-unter-max-turns.md`](../docs/specs/spec-112-turn-budget-nicht-unter-max-turns.md)

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [ ] AK1: Grundbudget 80 → `select_max_turns` liefert für jede Größe 80
- [ ] AK2: Defaults 20/6:40/12:60 unverändert (20, 20, 40, 40, 60, 60)
- [ ] AK3: Maximum je Stufe (50 / 6:40 / 12:70 → 50, 50, 70)
- [ ] AK4: Grundbudget gleich dem Stufen-Budget → dieser Wert
- [ ] AK5: Fail-Safe liefert `max(Grundbudget, high)`
- [ ] AK6: E2E-Override `max_turns: 80`, 6 AK → `max 80 turns`
- [ ] AK7: E2E-Override `max_turns: 80`, ab 12 AK → `max 80 turns`
- [ ] AK8: E2E-Defaults 3/8/18 AK → 20/40/60
- [ ] AK9: `MAX_TURNS` hat weiter Vorrang (10 bei Override 80)
- [ ] AK10: Skills ohne Staffelung behalten ihr `max_turns`
- [ ] AK11: Mutation ohne Maximum-Bildung lässt AK1 und AK6/AK7 rot werden (Beleg im PR)
- [ ] AK12: Doku-Stellen erklären `max_turns` übereinstimmend als Grundbudget und Untergrenze
- [ ] AK13: ADR-065-Nachtrag und CHANGELOG (`Unreleased` → `Behoben`)
- [ ] AK14: `configure-factory.md` als `tasks/patch-112.diff` (Patch-Workflow)
- [ ] F1: Grundbudget nicht numerisch → Stufen-Budget, kein stderr, Exit 0
- [ ] F2: Grundbudget über allen Stufen ist gültig, keine Warnung

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->

## Offene Fragen
Keine. Variante 1 ist entschieden (2026-12-13), `/architecture` ist nicht nötig (Nachtrag in ADR-065).

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `fix/112-turn-budget-nicht-unter-max-turns`
Erstellt: 2026-12-13 22:06
