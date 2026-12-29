## Codify-Report: Task 164

### Neue Regeln hinzugefügt
- `docs/factory/lessons/factory-workflow.md` + Zeile in `lessons/INDEX.md`: CI-Job ohne Schritte und Log abgebrochen –
  erst Annotation und Wartezeit prüfen, dann die Testlaufzeit. Wegen: Der macOS-Job wirkte wie eine zu langsame Suite, 20
  von 76 Jobs hatten aber nie einen Runner.

### Keine Änderungen nötig
- Review Runde 1 (Zuständigkeit für einen roten Tageslauf): Einzelfall, per Entscheidung des Menschen im ADR geklärt.
- Review Runde 2 („blockiert nichts“ zu weit gefasst): deckt die Lesson „CI-Verhalten aus `on:`/`if:` ableiten“ ab.
- Security-Review: keine kritischen oder wichtigen Findings.

### Empfehlung für nächste Features
Nach dem Merge den macOS-Job einmal von Hand starten (`gh workflow run ci.yml --ref main`) und am nächsten Tag prüfen, ob
der Zeitplan gegriffen hat.
