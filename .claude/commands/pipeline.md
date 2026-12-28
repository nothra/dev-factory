# /pipeline – Vollständige Pipeline (automatischer Lauf)

Dieser Skill ist der Einstieg in die automatisierte Pipeline aus einer interaktiven Session: Er startet
`scripts/run-pipeline.sh` und gibt dessen Statuszeilen weiter. Die Orchestrierung bleibt im Skript, das sich ebenso
direkt im Terminal starten lässt.

**Argument:** Task-ID (z.B. `/pipeline 42`)

## Voraussetzungen prüfen

Bevor die Pipeline startet:
- [ ] Task-Datei vorhanden: `tasks/task-$ARGUMENTS-*.md`?
- [ ] Spec vorhanden: `docs/specs/spec-$ARGUMENTS-*.md`?
- [ ] PROJECT-CONTEXT.md vollständig befüllt (keine `{{PLATZHALTER}}` mehr)?

Falls Voraussetzungen nicht erfüllt: Stoppen und Entwickler informieren.

## Pipeline-Ausführung

Starte `bash scripts/run-pipeline.sh $ARGUMENTS` im Hintergrund, mit `timeout: 7200000` (2 Stunden, das höchste zulässige
Zeitlimit). Ohne diese Angabe beendet das Bash-Werkzeug den Lauf nach 10 Minuten mitten in einem Schritt, und eine
Abbruchzeile ist dann nicht zugesichert. Dauert der Lauf voraussichtlich länger als 2 Stunden, bitte den Benutzer vor dem
Start, ihn im eigenen Terminal zu starten oder `BASH_MAX_TIMEOUT_MS` zu erhöhen.

Verfolge die Ausgabe, solange der Lauf dauert. Gib jede Status- und Abbruchzeile unverändert an den Benutzer weiter, sobald
sie erscheint:

```
14:32:07 /review abgeschlossen (4m12s) · gesamt 18m03s · als Nächstes: /test
14:41:30 /test abgebrochen (5m11s) · gesamt 27m26s
```

Die Schritte und Haltepunkte der Pipeline beschreibt
[`OPERATING.md` → „Die zwei Phasen der Factory"](../../docs/factory/OPERATING.md#die-zwei-phasen-der-factory). Schritt 7
(`/pr-shepherd`) läuft nur mit `PR_SHEPHERD=true`.

## Wenn der Lauf anhält

Das Skript hält an und nimmt nichts zurück. Der Exit-Code nennt die Art des Stopps:

- **Exit 1:** Lint oder Tests rot, Coverage-Gate rot, Tests nach dem Refactoring rot, Security-Verdict ungleich `PASSED`,
  Interrupt eines Agenten oder ein anderer Fehler.
- **Exit 2:** Circuit Breaker, das Review hat zum dritten Mal `NEEDS_REWORK` ergeben.

Nenne dem Benutzer den Schritt, den Exit-Code und die Meldung des Skripts. Behebe die Ursache nicht von dir aus: Der Mensch
entscheidet, behebt sie und startet neu. Der neue Lauf beginnt wieder bei Schritt 1.

## Output

- Feature implementiert, reviewed, getestet, refactored
- `tasks/task-$ARGUMENTS-*.md` vollständig abgehakt
- `tasks/review-$ARGUMENTS.md` archiviert
- `CLAUDE.md` / Guidelines durch Codify aktualisiert
