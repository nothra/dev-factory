# /pipeline – Vollständige Pipeline (Stage 3)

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

Das Skript durchläuft diese Phasen:

```
Phase 1: /implement $ARGUMENTS
  → Quality Gate: Lint + Tests grün?
  → Nein: Fehler-Report, stoppen
  → Ja: weiter

Phase 2: /review $ARGUMENTS
  → Ergebnis: APPROVED oder NEEDS_REWORK
  → NEEDS_REWORK (Versuch 1): zurück zu Phase 1
  → NEEDS_REWORK (Versuch 2): zurück zu Phase 1
  → NEEDS_REWORK (Versuch 3): CIRCUIT BREAKER – eskalieren an Mensch
  → APPROVED: weiter

Phase 3: /test $ARGUMENTS
  → Quality Gate: Coverage ≥ Schwelle?
  → Nein: Lücken schließen, nochmal
  → Ja: weiter

Phase 4: /refactor $ARGUMENTS
  → Quality Gate: Tests noch grün?
  → Ja: weiter
  → Nein: Refactoring rückgängig, eskalieren

Phase 5: /security-review $ARGUMENTS
  → Ergebnis: PASSED oder NEEDS_FIXES
  → NEEDS_FIXES: zurück zu Phase 1
  → PASSED: weiter

Phase 6: /codify $ARGUMENTS
  → Immer ausführen
  → Pipeline abgeschlossen
```

## Circuit Breaker

Bei Nicht-Konvergenz (3x dieselbe Phase gescheitert):
1. Aktuellen Stand commiten mit Prefix `WIP:`
2. Report schreiben in `tasks/pipeline-stuck-$ARGUMENTS.md`
3. An Mensch eskalieren

## Output

- Feature implementiert, reviewed, getestet, refactored
- `tasks/task-$ARGUMENTS-*.md` vollständig abgehakt
- `tasks/review-$ARGUMENTS.md` archiviert
- `CLAUDE.md` / Guidelines durch Codify aktualisiert
