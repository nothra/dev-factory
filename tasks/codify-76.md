## Codify-Report: Task 76

Quellen: `tasks/task-76-status-checkboxen-gate.md` (Root Cause, Test-, Refactoring- und Security-Notizen),
`tasks/review-76.md` (drei Iterationen und das Nachreview nach dem Circuit Breaker), `tasks/security-76.md` (PASSED).

### Neue Regeln hinzugefügt
- `docs/factory/lessons/factory-workflow.md` **Guardrail ohne zuständigen Schritt und ohne Gate hängt am Zufall.** Grund ist die
  Root Cause des Bugs: Die Regel „keine offenen Checkboxen → kein Done“ stand nur als Prosa da, dazu ein Hook mit `exit 0`, und
  kein Skill war für einen Status-Haken zuständig.
- `docs/factory/lessons/factory-workflow.md` **Erfolgsmeldung erst nach dem Nachweis; ein übersprungener Required Check zählt als
  grün.** Es gab zwei Gründe:
  - „Merge freigegeben“ stand vor dem Merge.
  - Der Fix öffnete selbst ein Zeitfenster: Ein Draft-Job wird übersprungen und zählt dann als grün. Review-Iteration 1 fand das
    als kritisches Finding.
- `docs/factory/lessons/testing.md` **Ein Stub, der seine Argumente ignoriert, kann Filter und Wiederholung nicht testen.** Grund:
  Fünf Mutanten von `pr-check-wait.sh` überlebten; das war das einzige wichtige Finding in Iteration 3.
- `docs/factory/lessons/testing.md` **Vorrang zweier Eingabequellen nur mit widersprechenden Quellen testen.** Grund: `/test`
  stellte fest, dass eine umgedrehte Reihenfolge von `PR_HEAD_REF` und Git-Branch das Gate in CI immer grün gemacht hätte.
- `docs/factory/lessons/INDEX.md`: je eine Zeile pro Lesson mit Trigger, ans Ende der jeweiligen Gruppe.

### Keine Änderungen nötig
- **CLAUDE.md und Guidelines:** Die Muster sind Lessons mit engem Adressatenkreis. Factory-ADR-047 deckelt den `@import`-Kontext,
  deshalb kommt keine Kern-Kurzregel dazu.
- **Neuer Check:** Der Check, der das Muster abfängt, ist das Ergebnis dieser Task selbst (`task-checkboxes-check.sh` plus
  Required Check `task-checkboxes`).
- **Out-of-Scope:** Das SHA-Pinning der Actions im ganzen Repo steht bereits als #85. Die Lib-Meldung von `verify-final-state.sh`
  steht in `docs/factory/kleinfunde.md`. Neue Issues sind nicht nötig.

### Empfehlung für nächste Features
- Der Circuit Breaker griff, weil jede Review-Runde neue Schwächen in den **Tests der Fixes** fand, nicht im Fix selbst. Wer
  `/implement` für Rework fährt, sollte für jeden neuen Helfer gleich Mutanten bauen; dann bleibt eine dritte Iteration
  vermeidbar.
- Nach dem Merge muss ein Mensch `task-checkboxes` als Required Check im Ruleset `protect-main` eintragen (OPERATING §0.8). Erst
  dann ist das Gate wirksam.
