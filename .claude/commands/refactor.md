# /refactor – Clean-Code-Pass

Spawne einen spezialisierten Refactoring-Agenten mit der Persona aus
`docs/factory/agents/refactor-agent.md`.

## Kontext laden

- `docs/factory/guidelines/clean-code.md`
- `tasks/task-$ARGUMENTS-*.md`
- `tasks/review-$ARGUMENTS.md` (Review-Findings, falls vorhanden)
- Geänderter Code: `git fetch origin` (best-effort), dann `git diff origin/main...HEAD`

## Wichtigste Regel

> **Kein neues Verhalten einführen.** Nur die interne Struktur verbessern.
> Tests müssen vor und nach dem Refactoring identisch grün sein.

## Refactoring-Checkliste

### Naming
- [ ] Variablen-/Funktionsnamen beschreiben klar, was sie sind/tun?
- [ ] Keine Abkürzungen (außer allgemein bekannte wie `id`, `url`)
- [ ] Keine irreführenden Namen?

### Funktionen & Methoden
- [ ] Funktionen machen genau eine Sache (SRP)?
- [ ] Funktions-Länge: max. ~20 Zeilen als Orientierung?
- [ ] Parameter-Anzahl: max. 3-4?
- [ ] Keine Flag-Parameter (boolean-Argumente die Verhalten steuern)?

### Struktur
- [ ] Code-Duplikation eliminiert?
- [ ] Magic Numbers/Strings durch benannte Konstanten ersetzt?
- [ ] Verschachtelungstiefe reduziert (Early Returns statt tiefer if-else)?
- [ ] Kommentare: erklärt das WHY, nicht das WHAT?

### Nach jedem Refactoring-Schritt
```bash
{{TEST_COMMAND}}
```
Wenn Tests rot werden: Refactoring rückgängig machen, kleiner aufteilen.

### Funde außerhalb des Diffs
Ein Refactoring-Bedarf in Code, den diese Task nicht ändert, gehört nicht in diesen PR: Schwelle und Ziel
(Factory oder Projekt, Konsument oder Eigenbetrieb) nach `docs/factory/guidelines/git-workflow.md` →
„Fund-Ablage: Factory oder Projekt"; die Issue-Nummer bzw. den Eintrag in der Task-Datei vermerken.

## Output

- Refactored Code (kein neues Verhalten)
- Alle Tests weiterhin grün
- Kurze Zusammenfassung der Änderungen in der Task-Datei
- Status-Haken `Refactoring abgeschlossen` in der Task-Datei gesetzt (Zuständigkeit dieses Skills)
- Committen/pushen über `bash scripts/factory-commit.sh "<message>"`
  (nicht rohes `git commit`/`git push`; fail-closed gegen main/master & `--force`, ADR-019).

## Stage 3 – Interrupt statt Rückfrage

- **Unter `FACTORY_STAGE=3` (nicht-interaktiv) niemals eine interaktive Freigabe-/Rückfrage
  stellen.** Einen Punkt, den dieser Schritt nicht autonom auflösen kann (fehlende Information,
  offenes Akzeptanzkriterium, Entscheidung des Menschen), eskaliert er über
  `bash scripts/raise-interrupt.sh $ARGUMENTS <TYP> "<Grund>" "<Aktion des Menschen>"` (Typ z. B.
  `MISSING_INFO`; die Aktion des Menschen immer mitgeben – ohne sie empfiehlt der Interrupt
  `/architecture`) und endet ohne den betroffenen Teil; die Pipeline stoppt
  dann deterministisch (ADR-004). Eine unbeantwortete Rückfrage endet sonst als stiller Exit 0, und die
  Pipeline läuft am offenen Punkt vorbei (Vorfälle nothra/dev-factory#81, nothra/tch-gastro-services#212).
