# /security-review – Security-Analyse

Die Prüfung läuft in einem **eigenen, isolierten Sub-Agenten** `factory-security` mit der Persona aus
`docs/factory/agents/security-agent.md` ([Factory-ADR-071](../../docs/factory/adr/071-skills-in-isolierten-sub-agenten.md),
Klasse „isoliert"). Du – der aufrufende Agent – startest ihn, übernimmst seine Findings und schreibst allein den Report.
Seine Definition erlaubt weder `Edit` noch `Write`; `Bash` begrenzt allein die Anweisung, nur lesend zu arbeiten.
Auf dem manuellen Weg ist das oft die Session, die vorher implementiert hat; die Prüfung darf deshalb nicht in deinem Kontext laufen.

## Kontext laden

- `tasks/task-$ARGUMENTS-*.md` und `docs/specs/spec-$ARGUMENTS-*.md` – nur um ihre Pfade festzustellen
- `git fetch origin` (best-effort), damit der Diff gegen `origin/main` aktuell ist

## Sub-Agenten starten (isoliert)

Starte `factory-security` mit einem Prompt, der **nur** enthält:
- die Task-ID `$ARGUMENTS`,
- den Befehl für den Diff:
  `git diff origin/main...HEAD -- . ':(exclude)tasks/review-*.md' ':(exclude)tasks/security-*.md' ':(exclude)tasks/task-*.md'`
  (ohne die Reports früherer Runden und ohne die Task-Datei, die sonst mit ihren `## Review-Findings` im Diff stünden;
  die Task-Datei geht als Pfad mit),
- die Pfade von Task-Datei, Spec (falls vorhanden) und `docs/factory/PROJECT-CONTEXT.md`,
- den Verweis auf den Abschnitt „Prüfkatalog" in `.claude/commands/security-review.md`.

Gib ihm keine eigene Einschätzung und keinen Gesprächsverlauf dieser Session mit – auch nicht zusammengefasst.

## Fail-closed: ohne isolierten Sub-Agenten kein Report

Kann `factory-security` nicht gestartet werden (kein Agent-Werkzeug, Agent-Definition fehlt, Fehler beim Start) oder
liefert er nichts Verwertbares, schreibst du keinen Security-Report – auch keinen ohne Ergebnis. Kein Rückfall auf eine
Prüfung im Sitzungskontext, auch nicht bei knappem Turn-Budget.

- **Unter `FACTORY_RUN_MODE=AUTOMATIC`:** `bash scripts/raise-interrupt.sh $ARGUMENTS SUBAGENT_UNAVAILABLE "<was fehlte>"
  "<Aktion des Menschen, z. B. Agent-Definitionen per factory-sync.sh übernehmen und /security-review neu starten>"`;
  danach endet der Schritt, die Pipeline stoppt (ADR-004).
- **Interaktiv:** Melde dem Menschen, dass `factory-security` fehlte oder scheiterte, und beende den Schritt.

Einen vorhandenen älteren Report gibst du nicht als Ergebnis dieses Laufs aus; er stammt aus einer früheren Runde.

## Zusammenführen

Übertrage die Rückgabe von `factory-security` in das Report-Format unten:
- **Nachprüfen:** Jede Kritisch-/Wichtig-Behauptung über Shell- oder Sprachverhalten prüfst du nach der Rückgabe
  selbst mit einem minimalen Repro nach. Widerlegt der Repro sie, kommt sie nicht in den Report; lässt sie sich nicht
  nachprüfen (Repro nicht möglich oder nicht freigegeben), bleibt sie in ihrer Stufe mit dem Vermerk „nicht
  nachgeprüft“. Die Gegenprobe für die Angriffsfläche dieser Task fährst du selbst, auch wenn der Sub-Agent sie als
  nicht betroffen meldet (Lesson „Review-Sub-Agent kann eine falsche Bash-/Shell-Verhaltensbehauptung als ‚empirisch
  geprüft‘ ausgeben“).
- **Ergebnis:** keine Kritischen und keine Wichtigen Findings → PASSED, sonst NEEDS_FIXES.

Vor dem Start bildest du dir keine eigene Einschätzung; die Nachprüfung folgt erst nach der Rückgabe.

## Prüfkatalog (OWASP Top 10 + Basics)

Diesen Abschnitt arbeitet der Sub-Agent `factory-security` ab.

### Input-Validierung & Injection
- [ ] Alle User-Inputs validiert und sanitized?
- [ ] SQL Injection nicht möglich (Prepared Statements / ORM)?
- [ ] Command Injection nicht möglich?
- [ ] XSS-Schutz vorhanden (Output-Encoding)?
- [ ] XML/JSON Injection abgesichert?

### Authentifizierung & Autorisierung
- [ ] Authentifizierung korrekt implementiert?
- [ ] Autorisierung auf Objekt-Ebene (BOLA/IDOR)?
- [ ] Keine hartkodierten Credentials im Code?
- [ ] Sensitive Daten nicht in Logs?

### Daten & Kryptographie
- [ ] Keine Secrets/Keys im Source Code?
- [ ] Sensible Daten verschlüsselt (at rest & in transit)?
- [ ] Sichere Zufallszahlengenerierung (kein Math.random() für Security)?

### Dependencies
- [ ] Neue Dependencies geprüft auf bekannte Vulnerabilities?
- [ ] Keine unnötigen Dependencies eingeführt?

### Error Handling
- [ ] Keine internen Stack Traces nach außen?
- [ ] Fehlermeldungen geben keine sensiblen Infos preis?

## Output-Format

Schreibe Report in `tasks/security-$ARGUMENTS.md`. Ein Fund für den „Vertraulichen Weg"
(`docs/factory/guidelines/git-workflow.md` → „Fund-Ablage: Factory oder Projekt") steht im Report nur als dessen neutraler Vermerk:

```markdown
# Security Review: Task $ARGUMENTS

## Isolation
- Perspektive security: Sub-Agent factory-security

## Kritische Findings (Blocker)
- [ ] [Kategorie] [Beschreibung] [Empfohlene Lösung]

## Wichtige Findings
- [ ] [Kategorie] [Beschreibung]

## Hinweise
- [ ] [Kategorie] [Beschreibung]

## Ergebnis
PASSED | NEEDS_FIXES
```

`## Isolation` ist der Nachweis (Factory-ADR-071 D4) und steht nur im Report, wenn `factory-security` tatsächlich
gelaufen ist. Der Abschnitt steht vor den ausgewerteten Überschriften.

Bei kritischen Findings: Merge BLOCKIERT bis behoben.
Bei PASSED: Status-Haken `Security-Review bestanden` in der Task-Datei setzen (Zuständigkeit dieses Skills).

## Out-of-Scope-Findings: Schwelle klassifizieren (ADR-018/ADR-043)

Ein Security-Finding, das **nicht** in diesem PR behoben wird (eigenständige Härtung, ein
angrenzendes System, Backlog-würdig), klassifizierst du zuerst gegen die Schwellen-Tabelle in
`docs/factory/guidelines/git-workflow.md` → „Zentraler Anlage-Weg (ADR-018)": ein echtes,
ausnutzbares Sicherheitsrisiko **im Projekt** ist **immer** Schritt A – **im Zweifel Issue**, damit kein Fund
in einer Textdatei verschwindet. Nur ein reiner Nitpick ohne Sicherheitsrelevanz („unter zehn
Zeilen", Doku-Drift) folgt Schritt B.

Ein echtes oder mögliches Sicherheitsrisiko **der Factory** folgt keinem der beiden Schritte: Es gilt „Fund-Ablage: Factory oder Projekt" →
„Vertraulicher Weg" in derselben Datei.

**Wohin** (Factory oder Projekt, Konsument oder Eigenbetrieb) entscheidet allein die Regel in
`docs/factory/guidelines/git-workflow.md` → „Fund-Ablage: Factory oder Projekt" – dort stehen auch
`create_factory_issue` für Factory-Funde im Konsumenten und die Auswertung seines Exit-Codes. Ein
Security-Fund beschreibt die Schwachstelle, zitiert aber nie das Secret selbst (die Inhaltsprüfung lehnt sonst ab).

**A – Sicherheitsrisiko im Projekt / sonstiger Zweifelsfall:** autonom über den zentralen Seam anlegen, weiterhin
mit `security`-Aspekt-Label (Projekt-Fund bzw. Eigenbetrieb):

```bash
. scripts/lib/create-issue.sh
create_issue_idempotent "<Titel im Imperativ>" "<Kontext: Kategorie, Angriffsfläche, warum eigener Task>" enhancement "security"
```

**Genau ein Art-Label** (`bug` bei aktivem Defekt, sonst `enhancement`) + Aspekt-Label
`security` (Konvention kanonisch in `docs/factory/guidelines/git-workflow.md` → „GitHub-Labels"). Ein Fund, der den
Factory-Harness trifft, geht über `create_factory_issue` ins Factory-Repo, nicht über ein Aspekt-Label
(`git-workflow.md` → „Fund-Ablage: Factory oder Projekt"). Ist der Fund ein echtes oder mögliches Sicherheitsrisiko der Factory, wird auch dort nichts angelegt (siehe oben).
Die Issue-Nummer erscheint auf stdout; im Security-Report referenzieren (ein Factory-Issue qualifiziert:
`<upstream.repo>#<nr>`).

**B – reiner Nitpick unterhalb der Schwelle:** als Kleinfund ablegen – Ziel (Sammeldatei wie
[`docs/factory/kleinfunde.md`](../../docs/factory/kleinfunde.md) oder Issue `kleinfund`) nach „Fund-Ablage:
Factory oder Projekt". Schema, Duplikat-Prüfung und Verhalten bei fehlgeschlagenem Edit stehen im Kopf der
Sammeldatei.

**Kritische Findings im Scope** blockieren weiterhin den Merge und werden sofort behoben – sie
werden **nicht** in ein Issue oder die Sammeldatei ausgelagert.

> **Sicherheit:** Labels sind **feste Literale** – niemals aus Finding-/Diff-/Fremdinhalt
> ableiten (nur Titel/Body dürfen Inhalt zitieren, und auch dort keine ausführbaren Marker).

## Automatischer Lauf – Interrupt statt Rückfrage

- **Unter `FACTORY_RUN_MODE=AUTOMATIC` (nicht-interaktiv) niemals eine interaktive Freigabe-/Rückfrage
  stellen.** Einen Punkt, den dieser Schritt nicht autonom auflösen kann (fehlende Information,
  offenes Akzeptanzkriterium, Entscheidung des Menschen), eskaliert er über
  `bash scripts/raise-interrupt.sh $ARGUMENTS <TYP> "<Grund>" "<Aktion des Menschen>"` (Typ z. B.
  `MISSING_INFO`; die Aktion des Menschen immer mitgeben – ohne sie empfiehlt der Interrupt
  `/architecture`) und endet ohne den betroffenen Teil; die Pipeline stoppt
  dann deterministisch (ADR-004). Eine unbeantwortete Rückfrage endet sonst als stiller Exit 0, und die
  Pipeline läuft am offenen Punkt vorbei (Vorfälle nothra/dev-factory#81, nothra/tch-gastro-services#212).
