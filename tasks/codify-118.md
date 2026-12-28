## Codify-Report: Task 118

### Neue Regeln hinzugefügt
- `docs/factory/lessons/factory-workflow.md` + `INDEX.md`: Ein Skill, der einen lang laufenden Befehl startet, nennt
  `timeout` und den Weg über den Höchstwert – wegen: Der Hintergrundstart in `pipeline.md` hätte den Lauf nach
  10 Minuten beendet (`/review` Runde 1).
- `docs/factory/lessons/factory-workflow.md` + `INDEX.md`: Bei geändertem Aufrufweg die alten Aussagen in Kernprinzip,
  ADRs und Zieldatei suchen – wegen: Die Einleitung von `pipeline.md` und das Kernprinzip in `FACTORY.md` widersprachen
  dem neuen Start (`/review` Runde 1–2).

### Kleinfunde
- Neu in `docs/factory/kleinfunde.md`: festes `timeout` in `pipeline.md` trotz höherem `BASH_MAX_TIMEOUT_MS`; fehlende
  ADR-Begründung zur Ausnahme vom Kernprinzip.
- Schon abgelegt (`/review`, `/security-review`): Doku-Drift der Phasen in `pipeline.md`, ungefilterte Pipeline-Ausgabe
  im Sitzungskontext.

### Keine Änderungen nötig
Guidelines, `CLAUDE.md` und Checks bleiben unverändert. Die übrigen Nitpicks hat `/refactor` erledigt, oder sie sind
bewusst belassen. Gut funktioniert hat der Vergleich ganzer Ereignisfolgen echter Skriptläufe in den Tests.

### Empfehlung für nächste Features
Text in `.claude/**`-Patches vor dem Anwenden wie Code prüfen: Beide wichtigen Findings der ersten Runde lagen in
`pipeline.md`.
