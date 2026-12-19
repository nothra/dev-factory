# /test – Test-Suite vervollständigen

Delegiere die Arbeit an einen Sub-Agenten mit der Persona aus `docs/factory/agents/testing-agent.md`
([Factory-ADR-071](../../docs/factory/adr/071-skills-in-isolierten-sub-agenten.md), Klasse „delegiert"): Starte ihn
mit der Task-ID `$ARGUMENTS`, dem Pfad der Persona und dem Auftrag, diesen Skill (`.claude/commands/test.md`) ab
„Kontext laden" abzuarbeiten; er hat den vollen Werkzeugsatz. Den Platzhalter für die Task-ID in der Skill-Datei
ersetzt er durch diese Task-ID. Rückfragen an den Menschen kann er nicht selbst stellen: er gibt sie an dich zurück,
du stellst sie (unter `FACTORY_STAGE=3` gilt stattdessen der Interrupt) und startest ihn mit der Antwort und dem
bisherigen Stand (Task-Datei, Git-Stand, seine letzte Rückgabe) erneut. Sein Ergebnis prüfst du gegen die Task-Datei,
bevor du berichtest. Kann kein Sub-Agent gestartet werden, arbeitest du die Aufgabe selbst ab – mit derselben Persona,
ohne Abbruch.

## Kontext laden

- `docs/factory/PROJECT-CONTEXT.md` – Test-Framework, Coverage-Schwelle
- `tasks/task-$ARGUMENTS-*.md`
- `docs/specs/spec-$ARGUMENTS-*.md` – alle Akzeptanzkriterien
- Vorhandene Tests für den geänderten Code

## Aufgabe

### 1. Coverage-Analyse
```bash
{{TEST_COVERAGE_COMMAND}}
```
Liegt Coverage unter `{{COVERAGE_THRESHOLD}}`%? → Lücken identifizieren.

### 2. Test-Vollständigkeit prüfen
Für jeden Akzeptanzkriterium aus der Spec:
- [ ] Happy Path getestet?
- [ ] Fehlerfälle / Edge Cases getestet?
- [ ] Boundary-Werte getestet?

### 3. Test-Qualität prüfen
- Testen Tests das Verhalten oder die Implementierung?
- Tests sind unabhängig voneinander?
- Tests sind deterministisch (kein Flakiness-Risiko)?
- Test-Namen beschreiben klar, was getestet wird?

### 4. Fehlende Tests schreiben
TDD-Prinzip einhalten:
- Unit Tests: isoliert, schnell, viele
- Integration Tests: Schnittstellen zwischen Komponenten
- Kein Mocking von internem Code (nur externe Systeme)

### 5. Finale Test-Ausführung
```bash
{{TEST_COMMAND}}
```
Alle Tests müssen grün sein. Coverage-Schwelle muss erreicht sein.

## Output

- Vervollständigte Test-Suite
- Coverage-Report (in `tasks/coverage-$ARGUMENTS.md` falls detailliert)
- Alle Tests grün, Coverage ≥ Schwelle
- Status-Haken `Tests vollständig` in der Task-Datei gesetzt (Zuständigkeit dieses Skills)

## Regeln

- Kein Produktionscode ändern in diesem Schritt – nur Tests
- Schlägt ein Test fehl, der vorher grün war: sofort eskalieren
- Keine Test-Helfer, die Produktions-Logik duplizieren
- Fertige Tests committen und pushen über `bash scripts/factory-commit.sh "<message>"`
  (nicht rohes `git commit`/`git push`; fail-closed gegen main/master & `--force`, ADR-019).
- Ein Fund **außerhalb** des Task-Scopes (fehlende Tests an anderer Stelle, ein Defekt in fremdem Code) wird hier
  nicht behoben: Schwelle und Ziel (Factory oder Projekt, Konsument oder Eigenbetrieb) nach
  `docs/factory/guidelines/git-workflow.md` → „Fund-Ablage: Factory oder Projekt"; die Issue-Nummer bzw. den
  Eintrag in der Task-Datei vermerken.

## Stage 3 – Interrupt statt Rückfrage

- **Unter `FACTORY_STAGE=3` (nicht-interaktiv) niemals eine interaktive Freigabe-/Rückfrage
  stellen.** Einen Punkt, den dieser Schritt nicht autonom auflösen kann (fehlende Information,
  offenes Akzeptanzkriterium, Entscheidung des Menschen), eskaliert er über
  `bash scripts/raise-interrupt.sh $ARGUMENTS <TYP> "<Grund>" "<Aktion des Menschen>"` (Typ z. B.
  `MISSING_INFO`; die Aktion des Menschen immer mitgeben – ohne sie empfiehlt der Interrupt
  `/architecture`) und endet ohne den betroffenen Teil; die Pipeline stoppt
  dann deterministisch (ADR-004). Eine unbeantwortete Rückfrage endet sonst als stiller Exit 0, und die
  Pipeline läuft am offenen Punkt vorbei (Vorfälle nothra/dev-factory#81, nothra/tch-gastro-services#212).
