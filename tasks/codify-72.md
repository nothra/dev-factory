## Codify-Report: Task 72

### Neue Regeln hinzugefügt
- `docs/factory/lessons/testing.md` + Zeile in `lessons/INDEX.md` – Fehlerszenario-Test `[ ! -s <(…) ]` war wirkungslos
  (Prozess-Substitution hat Größe 0, Test nie rot); Review-Runde 1 fand es statisch. Regel: Dateitests nur auf geschriebene
  Dateien, jedes Fehlerszenario mit Gegenprobe, die es rot macht.

### Keine Änderungen nötig
- Nitpick „Mutationsbeleg-Zahl nach Review-Fix nachziehen": Einzelfall, durch die bestehende Lesson „Mutationsbeleg muss denselben
  Assert-Ausdruck ausführen" mit abgedeckt; kein neuer Eintrag.
- Security-Review ohne Findings; keine Issues, keine `kleinfunde.md`-Einträge.
- Gut gelaufen: Anwesenheits-Vorbedingung vor Abwesenheits-Assertions, Ausschnitt statt Ganzdatei, Mutationsbeleg (17 rot gegen alten Anhang).

### Empfehlung für nächste Features
Bei Doku-Angleichungen mit Content-Guard den Guard zuerst rot gegen den alten Text laufen lassen (hier gelungen) und jedes
Fehlerszenario ebenfalls einmal bewusst rot sehen.
