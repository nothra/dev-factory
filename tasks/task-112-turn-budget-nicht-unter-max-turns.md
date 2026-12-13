# Task 112: turn-budget-nicht-unter-max-turns

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
`select_max_turns` senkt das Turn-Budget nie unter das statische `max_turns` des Projekts: `max(Grundbudget, Stufe)`,
auch im Fail-Safe. Dazu kommen die Doku der Semantik (`max_turns` = Grundbudget und Untergrenze, Obergrenze 80, festes
Budget über `MAX_TURNS`), ein Nachtrag in ADR-065 und ein CHANGELOG-Eintrag.
Spec: [`docs/specs/spec-112-turn-budget-nicht-unter-max-turns.md`](../docs/specs/spec-112-turn-budget-nicht-unter-max-turns.md)

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] AK1: Grundbudget 80 → `select_max_turns` liefert für jede Größe 80
- [x] AK2: Defaults 20/6:40/12:60 unverändert (20, 20, 40, 40, 60, 60)
- [x] AK3: Maximum je Stufe (50 / 6:40 / 12:70 → 50, 50, 70)
- [x] AK4: Grundbudget gleich dem Stufen-Budget → dieser Wert
- [x] AK5: Fail-Safe liefert `max(Grundbudget, high)`
- [x] AK6: E2E-Override `max_turns: 80`, 6 AK → `max 80 turns`
- [x] AK7: E2E-Override `max_turns: 80`, ab 12 AK → `max 80 turns`
- [x] AK8: E2E-Defaults 3/8/18 AK → 20/40/60
- [x] AK9: `MAX_TURNS` hat weiter Vorrang (10 bei Override 80)
- [x] AK10: Skills ohne Staffelung behalten ihr `max_turns`
- [x] AK11: Mutation ohne Maximum-Bildung lässt AK1 und AK6/AK7 rot werden (Beleg im PR)
- [x] AK12: Doku-Stellen erklären `max_turns` übereinstimmend als Grundbudget und Untergrenze
- [x] AK13: ADR-065-Nachtrag und CHANGELOG (`Unreleased` → `Behoben`)
- [x] AK14: `configure-factory.md` als `tasks/patch-112.diff` (Patch-Workflow)
- [x] F1: Grundbudget nicht numerisch → Stufen-Budget, kein stderr, Exit 0
- [x] F2: Grundbudget über allen Stufen ist gültig, keine Warnung

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->

## Offene Fragen
Keine. Variante 1 ist entschieden (2026-12-13), `/architecture` ist nicht nötig (Nachtrag in ADR-065).

## Review-Findings
<!-- Wird durch /review befüllt -->

## Refactoring-Notizen
Clean-Code-Pass über `git diff origin/main...HEAD`: Kein Code geändert. `select_max_turns` und der Helfer
`_max_turns_floor` (`scripts/lib/tier-select.sh`) sind kurz, sprechend benannt, ohne Duplikation, mit Early Returns;
Kommentare erklären das Warum (Untergrenze, Fail-Safe). Kein Fund außerhalb des Diffs.
Hinweis: Die Tests konnten in dieser Session nicht erneut ausgeführt werden (Bash-Freigabe verweigert); da kein Code
geändert wurde, gilt der grüne Stand des Test-Schritts.

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

PR-Shepherd 2026-12-13: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `fix/112-turn-budget-nicht-unter-max-turns`
Erstellt: 2026-12-13 22:06
