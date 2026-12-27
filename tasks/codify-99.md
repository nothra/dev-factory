## Codify-Report: Task 99

### Neue Regeln hinzugefügt
- `docs/factory/lessons/testing.md` „Anleitung mit Befehlen: Blöcke wörtlich aus der Datei ausführen, auch den Abbruch" – wegen: In drei Review-Runden je ein Fehler im Ablauf für bestehende Projekte, weil der Test nur den Weg ohne Störung abbildete.
- `docs/factory/lessons/factory-workflow.md` „Abschnitte umnummerieren" – wegen: Der neue Link-Test war grün, das Ablaufdiagramm nannte trotzdem die alte Nummer.
- `docs/factory/lessons/factory-workflow.md` „`git check-ignore -v` meldet auch Ausnahmen" – wegen: Die Prüfung aus Runde 1 meldete nicht ignorierte Dateien und verleitete dazu, die Ausnahme zu löschen.

### Was gut funktioniert hat
- Isolierte Perspektiven: Jede Runde fand Fehler, die der umsetzende Agent übersehen hatte.
- Drift-Guards hielten die doppelten Befehle in `QUICKSTART.md` und `INSTALL.md` über alle Korrekturen gleich.

### Empfehlung für nächste Features
- Bald ein Release erstellen: Bis dahin lädt der Quickstart v0.12.0, dort heißt `INSTALL.md` noch `NEW-PROJECT.md`.
