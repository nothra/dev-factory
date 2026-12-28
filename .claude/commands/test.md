# /test – Test-Suite vervollständigen

Die Abschnitte bis „Kontext laden" richten sich an dich als aufrufenden Agenten. Die Tests schreibt ein eigener
Sub-Agent, der die Implementierung nicht verantwortet hat
([Factory-ADR-072](../../docs/factory/adr/072-ausfuehrungsklasse-unabhaengig-fuer-test.md), Klasse „unabhängig"): Wer
den Code nicht geschrieben hat, findet eher die Lücken in seinen Tests.

## Test-Agenten starten

Starte den Sub-Agenten `factory-test` (Agent-Definition `.claude/agents/factory-test.md`, Persona
`docs/factory/agents/testing-agent.md`), nie als Fork dieser Session. Er arbeitet diesen Skill
(`.claude/commands/test.md`) ab „Kontext laden" ab; den Platzhalter für die Task-ID in der Skill-Datei ersetzt er durch
die Task-ID aus dem Prompt.

**Vor dem Start:** Prüfe mit `git status --porcelain`, ob die Implementierung committet ist. Uncommittetes fehlt im
Diff `origin/main...HEAD`, der Sub-Agent sähe die Implementierung dann nicht. Committe sie in diesem Fall zuerst über
`bash scripts/factory-commit.sh "<message>"`.

Der Prompt enthält **nur**:
- die Task-ID `$ARGUMENTS`,
- den Befehl für den Diff:
  `git diff origin/main...HEAD -- . ':(exclude)tasks/review-*.md' ':(exclude)tasks/security-*.md' ':(exclude)tasks/task-*.md'`,
- die Pfade von Spec (falls vorhanden), Task-Datei und `docs/factory/PROJECT-CONTEXT.md`.

Gib keinen Gesprächsverlauf dieser Session mit und keine Einschätzung zur Implementierung oder zu vorhandenen
Testlücken – auch nicht zusammengefasst, auch nicht, wenn du selbst implementiert hast. Die Task-Datei samt Notizen
und `## Review-Findings` liest der Sub-Agent selbst über ihren Pfad.

**Rückfragen:** Der Sub-Agent kann den Menschen nicht selbst fragen. Er gibt die Frage an dich zurück, du stellst sie
(unter `FACTORY_RUN_MODE=AUTOMATIC` gilt stattdessen der Interrupt, siehe unten) und startest ihn mit Frage, Antwort und
bisherigem Stand (Git-Stand, seine letzte Rückgabe) neu, weiterhin ohne Implementierungsverlauf.

## Ohne Sub-Agent: weiterarbeiten mit Vermerk

Kann `factory-test` nicht gestartet werden (kein Agent-Werkzeug, Agent-Definition fehlt, Fehler beim Start), arbeitest
du die Aufgabe selbst ab – mit derselben Persona, ohne Abbruch und ohne Interrupt. Scheitert der Sub-Agent mittendrin
oder liefert er nichts Verwertbares, meldest du das und gibst seinen Teilstand nicht als vollständig aus; arbeitest du
danach selbst weiter, gilt derselbe Vermerk.

## Nachweis und Abschluss

Prüfe die Rückgabe gegen die Task-Datei. Trage danach im Abschnitt `## Testunabhängigkeit` der Task-Datei genau eine
Zeile für diesen Lauf ein; lege den Abschnitt an, falls er fehlt; frühere Zeilen bleiben stehen:

```markdown
## Testunabhängigkeit
- Tests: Sub-Agent factory-test
- Tests: nicht unabhängig – <Grund>
```

Die erste Form gilt, wenn `factory-test` die Tests geschrieben hat, die zweite, wenn du selbst gearbeitet hast (mit
Grund). Der Nachweis gehört zu jedem Lauf, auch zu einem unvollständigen.

Den Status-Haken `Tests vollständig` setzt du nur, wenn alles zutrifft: die Tests sind grün, kein Fehler im
Produktionscode ist gemeldet, keine Rückfrage ist offen, kein Interrupt ist ausgelöst, die Coverage-Schwelle ist erreicht
und der Sub-Agent hat die Aufgabe als abgeschlossen gemeldet (ohne Sub-Agent: du selbst hast sie abgeschlossen).
Sonst bleibt der Haken offen:
einen gemeldeten Fehler im Produktionscode legst du dem Menschen vor, eine offene Rückfrage stellst du (siehe
„Rückfragen"); unter `FACTORY_RUN_MODE=AUTOMATIC` löst du für beides den Interrupt aus (siehe „Automatischer Lauf"). Funde außerhalb des
Task-Scopes legst du ab (siehe „Regeln"). Committe Nachweis und Haken über `bash scripts/factory-commit.sh "<message>"`;
der Sub-Agent committet nur seine Tests.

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
- Nachweis `## Testunabhängigkeit` und Status-Haken `Tests vollständig` in der Task-Datei: beides setzt der aufrufende
  Agent nach seiner Prüfung (siehe „Nachweis und Abschluss"), nicht der Sub-Agent

## Regeln

- Kein Produktionscode ändern in diesem Schritt – nur Tests
- Schlägt ein Test fehl, der vorher grün war: Der aufrufende Agent eskaliert sofort; der Sub-Agent `factory-test`
  eskaliert nicht selbst, er gibt den Punkt in seiner Rückgabe zurück.
- Keine Test-Helfer, die Produktions-Logik duplizieren
- Fertige Tests committen und pushen über `bash scripts/factory-commit.sh "<message>"`
  (nicht rohes `git commit`/`git push`; fail-closed gegen main/master & `--force`, ADR-019).
- Ein Fund **außerhalb** des Task-Scopes (fehlende Tests an anderer Stelle, ein Defekt in fremdem Code) wird hier
  nicht behoben. Ablegen tut ihn der aufrufende Agent, der Sub-Agent meldet ihn nur in seiner Rückgabe. Schwelle und
  Ziel (Factory oder Projekt, Konsument oder Eigenbetrieb) nach
  `docs/factory/guidelines/git-workflow.md` → „Fund-Ablage: Factory oder Projekt"; die Issue-Nummer bzw. den
  Eintrag in der Task-Datei vermerken.

## Automatischer Lauf – Interrupt statt Rückfrage

- **Unter `FACTORY_RUN_MODE=AUTOMATIC` (nicht-interaktiv) niemals eine interaktive Freigabe-/Rückfrage
  stellen – diese Regel richtet sich an dich als aufrufenden Agenten.** Einen Punkt, den dieser Schritt nicht
  autonom auflösen kann (fehlende Information, offenes Akzeptanzkriterium, Entscheidung des
  Menschen), eskaliert der aufrufende Agent über
  `bash scripts/raise-interrupt.sh $ARGUMENTS <TYP> "<Grund>" "<Aktion des Menschen>"` (Typ z. B.
  `MISSING_INFO`; die Aktion des Menschen immer mitgeben – ohne sie empfiehlt der Interrupt
  `/architecture`) und endet ohne den betroffenen Teil; die Pipeline stoppt
  dann deterministisch (ADR-004). Eine unbeantwortete Rückfrage endet sonst als stiller Exit 0, und die
  Pipeline läuft am offenen Punkt vorbei (Vorfälle nothra/dev-factory#81, nothra/tch-gastro-services#212).
- **Den Interrupt löst der aufrufende Agent aus.** Der Sub-Agent `factory-test` löst keinen aus: er gibt den offenen
  Punkt in seiner Rückgabe zurück.
