# /security-review – Security-Analyse

Spawne einen spezialisierten Security-Agenten mit der Persona aus
`docs/factory/agents/security-agent.md`.

## Kontext laden

- `docs/factory/PROJECT-CONTEXT.md`
- Git diff: `git fetch origin` (best-effort), dann `git diff origin/main...HEAD`
- `tasks/task-$ARGUMENTS-*.md`

## Prüfkatalog (OWASP Top 10 + Basics)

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

Schreibe Report in `tasks/security-$ARGUMENTS.md`:

```markdown
# Security Review: Task $ARGUMENTS

## Kritische Findings (Blocker)
- [ ] [Kategorie] [Beschreibung] [Empfohlene Lösung]

## Wichtige Findings
- [ ] [Kategorie] [Beschreibung]

## Hinweise
- [ ] [Kategorie] [Beschreibung]

## Ergebnis
PASSED | NEEDS_FIXES
```

Bei kritischen Findings: Merge BLOCKIERT bis behoben.
Bei PASSED: Status-Haken `Security-Review bestanden` in der Task-Datei setzen (Zuständigkeit dieses Skills).

## Out-of-Scope-Findings: Schwelle klassifizieren (ADR-018/ADR-043)

Ein Security-Finding, das **nicht** in diesem PR behoben wird (eigenständige Härtung, ein
angrenzendes System, Backlog-würdig), klassifizierst du zuerst gegen die Schwellen-Tabelle in
`docs/factory/guidelines/git-workflow.md` → „Zentraler Anlage-Weg (ADR-018)": ein echtes,
ausnutzbares Sicherheitsrisiko ist **immer** Schritt A – **im Zweifel Issue**, damit kein Fund
in einer Textdatei verschwindet. Nur ein reiner Nitpick ohne Sicherheitsrelevanz („unter zehn
Zeilen", Doku-Drift) folgt Schritt B.

**Wohin** (Factory oder Projekt, Konsument oder Eigenbetrieb) entscheidet allein die Regel in
`docs/factory/guidelines/git-workflow.md` → „Fund-Ablage: Factory oder Projekt" – dort stehen auch
`create_factory_issue` für Factory-Funde im Konsumenten und die Auswertung seines Exit-Codes. Ein
Security-Fund beschreibt die Schwachstelle, zitiert aber nie das Secret selbst (die Inhaltsprüfung lehnt sonst ab).

**A – Sicherheitsrisiko / Zweifelsfall:** autonom über den zentralen Seam anlegen, weiterhin
mit `security`-Aspekt-Label (Projekt-Fund bzw. Eigenbetrieb):

```bash
. scripts/lib/create-issue.sh
create_issue_idempotent "<Titel im Imperativ>" "<Kontext: Kategorie, Angriffsfläche, warum eigener Task>" enhancement "security"
```

**Genau ein Art-Label** (`bug` bei aktivem Defekt, sonst `enhancement`) + Aspekt-Label
`security` (Konvention kanonisch in `docs/factory/guidelines/git-workflow.md` → „GitHub-Labels"). Ein Fund, der den
Factory-Harness trifft, geht über `create_factory_issue` ins Factory-Repo, nicht über ein Aspekt-Label
(`git-workflow.md` → „Fund-Ablage: Factory oder Projekt").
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

## Stage 3 – Interrupt statt Rückfrage

- **Unter `FACTORY_STAGE=3` (nicht-interaktiv) niemals eine interaktive Freigabe-/Rückfrage
  stellen.** Einen Punkt, den dieser Schritt nicht autonom auflösen kann (fehlende Information,
  offenes Akzeptanzkriterium, Entscheidung des Menschen), eskaliert er über
  `bash scripts/raise-interrupt.sh $ARGUMENTS <TYP> "<Grund>" "<Aktion des Menschen>"` (Typ z. B.
  `MISSING_INFO`; die Aktion des Menschen immer mitgeben – ohne sie empfiehlt der Interrupt
  `/architecture`) und endet ohne den betroffenen Teil; die Pipeline stoppt
  dann deterministisch (ADR-004). Eine unbeantwortete Rückfrage endet sonst als stiller Exit 0, und die
  Pipeline läuft am offenen Punkt vorbei (Vorfälle nothra/dev-factory#81, nothra/tch-gastro-services#212).
