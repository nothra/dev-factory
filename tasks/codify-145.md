## Codify-Report: Task 145

### Neue Regeln hinzugefügt
- `docs/factory/lessons/testing.md` + Zeile in `docs/factory/lessons/INDEX.md` – Suchwörter eines Wortlisten-Guards müssen an der
  geprüften Stelle eindeutig sein, Mutation je Suchwort – wegen: `Review-` steckte in `Security-Review-Runden`, der Zusatz
  `(immer)` war ungeprüft; zwei Nitpicks aus `/review`, beide per Mutation belegt.
- `docs/factory/lessons/factory-workflow.md` + Zeile in `docs/factory/lessons/INDEX.md` – „Steht schon anderswo" beim Kürzen nur
  bei gleicher Reichweite beider Fassungen – wegen: Die Begriffsregel aus `CLAUDE.md` wäre fast entfallen, weil
  `PROJECT-CONTEXT.md` nur die engere Liste enthielt.

### Keine Änderungen nötig
- Security-Review: PASSED ohne kritische oder wichtige Findings, kein Fehlermuster.
- Dauerkontext: unverändert; beide Lessons fallen unter vorhandene „Laden bei"-Trigger in `FACTORY.md`.
- Übrige Nitpicks (Funktionsname, Zeilenlänge, Testname, Inventar-Ort, „soweit vorhanden"): Einzelfälle ohne Muster.
- Abgelehnter Push „cannot lock ref", obwohl das Remote schon auf dem eigenen Commit stand: einmalig, Ursache nicht belegt,
  daher keine Regel.

### Empfehlung für nächste Features
- Das Regel-Inventar (alter Ort, neuer Ort, Ergebnis) hat sich als Prüfgrundlage für `/review` und `/security-review` bewährt; bei
  der nächsten Kürzung wieder anlegen.
