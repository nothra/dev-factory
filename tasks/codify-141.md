## Codify-Report: Task 141

### Neue Regeln hinzugefügt
- `docs/factory/lessons/testing.md` + Zeile in `lessons/INDEX.md` – „Wert steht doppelt (Default-Datei und Code-Fallback):
  der Test muss den Fallback erzwingen" – wegen: Alle drei Review-Perspektiven meldeten den fehlenden Abgleich der
  Modell-IDs; `/test` hat ihn ergänzt.
- `docs/factory/lessons/factory-workflow.md` + Zeile in `lessons/INDEX.md` – „zsh verstümmelt `$VAR:text`" – wegen: Der
  Force-Push nach dem Rebase scheiterte an einem verstümmelten Lease, sichtbar erst nach dem vollen pre-push-Lauf.

### Keine Änderungen nötig
- Security-Review: keine Findings.
- Refactoring: kein Bedarf.
- Kopfkommentar mit fester Modellversion: im PR auf einen Verweis umgestellt; Einzelfall, keine Regel.

### Empfehlung für nächste Features
- Zwei Kleinfunde liegen in `docs/factory/kleinfunde.md` (feste Modell-IDs in 14 Assertions, Kommentar „opus/20“). Beim
  nächsten Modellwechsel zuerst den ersten umsetzen, dann ändern sich nur noch Defaults, Fallbacks und CHANGELOG.
