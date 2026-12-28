# /review – Multi-Persona Code-Review

Drei Review-Perspektiven prüfen den Diff unabhängig voneinander, jede in einem **eigenen, isolierten Sub-Agenten**
([Factory-ADR-071](../../docs/factory/adr/071-skills-in-isolierten-sub-agenten.md), Klasse „isoliert"). Du – der
aufrufende Agent – startest sie, führst ihre Ergebnisse zusammen und schreibst allein den Report. Die
Agent-Definitionen unter `.claude/agents/` erlauben weder `Edit` noch `Write`; `Bash` begrenzt allein die Anweisung,
nur lesend zu arbeiten (ADR-071 D2).

Personas: `docs/factory/agents/review-agent.md` (je Perspektive ein Abschnitt; dort stehen die Prüffragen)

## Kontext laden

- `tasks/task-$ARGUMENTS-*.md` und `docs/specs/spec-$ARGUMENTS-*.md` – nur um ihre Pfade festzustellen
- `git fetch origin` (best-effort), damit der Diff gegen `origin/main` aktuell ist

Den Diff prüfst du vor dem Start nicht selbst: das tun die Perspektiven. Eine eigene Vorab-Einschätzung würde sie nur
färben. Einzelne Behauptungen prüfst du erst nach der Rückgabe nach (Zusammenführen).

## Perspektiven starten (parallel, isoliert)

Starte die drei Sub-Agenten in einer einzigen Nachricht (drei Agent-Aufrufe nebeneinander), je einen pro Perspektive:

| Perspektive | Sub-Agent | Persona-Abschnitt in `review-agent.md` |
|-------------|-----------|----------------------------------------|
| logik | `factory-review-logik` | Perspektive 1: Logik & Korrektheit |
| qualitaet | `factory-review-qualitaet` | Perspektive 2: Code-Qualität |
| architektur | `factory-review-architektur` | Perspektive 3: Architektur & Konsistenz |

Jeder Prompt enthält **nur**:
- die Task-ID `$ARGUMENTS`,
- den Befehl für den Diff:
  `git diff origin/main...HEAD -- . ':(exclude)tasks/review-*.md' ':(exclude)tasks/security-*.md' ':(exclude)tasks/task-*.md'`
  (ohne die Reports früherer Runden und ohne die Task-Datei, die sonst mit ihren `## Review-Findings` im Diff stünden;
  die Task-Datei geht als Pfad mit),
- die Pfade von Spec (falls vorhanden), Task-Datei und `docs/factory/PROJECT-CONTEXT.md`.

Gib keine Findings oder Einschätzungen einer anderen Perspektive mit, keine eigene Bewertung und keinen Gesprächsverlauf
dieser Session – auch nicht zusammengefasst. Dass eine Perspektive nichts vom Ergebnis der anderen weiß, ist der Zweck
dieses Schritts (kein Anchoring).

## Fail-closed: ohne isolierte Perspektiven kein Report

Kann ein Sub-Agent nicht gestartet werden (kein Agent-Werkzeug, Agent-Definition fehlt, Fehler beim Start) oder liefert
eine Perspektive nichts Verwertbares, schreibst du keinen Review-Report – auch keinen aus den übrigen Perspektiven und
keinen ohne Empfehlung. Kein Rückfall auf einen Review im Sitzungskontext, auch nicht bei knappem Turn-Budget.

- **Unter `FACTORY_RUN_MODE=AUTOMATIC`:** `bash scripts/raise-interrupt.sh $ARGUMENTS SUBAGENT_UNAVAILABLE "<welcher Sub-Agent,
  was fehlte>" "<Aktion des Menschen, z. B. Agent-Definitionen per factory-sync.sh übernehmen und /review neu starten>"`;
  danach endet der Schritt, die Pipeline stoppt (ADR-004).
- **Interaktiv:** Melde dem Menschen, welcher Sub-Agent fehlte oder scheiterte, und beende den Schritt.

Einen vorhandenen älteren Report gibst du nicht als Ergebnis dieses Laufs aus; er stammt aus einer früheren Runde.

## Zusammenführen

Übersetze die drei Rückgaben in das Report-Format unten:
- **Dubletten zusammenlegen:** jede Fundstelle steht einmal; haben mehrere Perspektiven sie gefunden, nenne sie alle.
- **Perspektive nennen:** Jede Finding-Zeile trägt direkt nach der Checkbox ihre Quelle in eckigen Klammern:
  `logik`, `qualitaet`, `architektur` (Namen aus `## Isolation`), bei zusammengelegten Dubletten alle, kommagetrennt,
  in dieser Reihenfolge und ohne Wiederholung (`[logik, architektur]`). Einen Fund, den du erst beim Nachprüfen
  selbst gemacht hast, markierst du mit `koordinator`, nie zusammen mit einer Perspektive. Die Angabe gilt in allen
  drei Finding-Abschnitten und ist zeilenweise prüfbar mit
  `grep -E '^- \[[ x]\] \[(koordinator|logik(, qualitaet)?(, architektur)?|qualitaet(, architektur)?|architektur)\] '`;
  Zählung und Verdict von `run-pipeline.sh` ändert sie nicht (Factory-ADR-072 E5).
- **Priorität je Finding begründen** (Finding-Priorisierung der Persona); stufen Perspektiven denselben Fund verschieden
  ein, gilt die höhere Stufe, mit Begründung.
- **Format übersetzen:** weicht eine Rückgabe vom erwarteten Gerüst ab, überträgst du sie – die Überschriften des
  Reports bleiben unverändert.
- **Nachprüfen:** Jede Kritisch-/Wichtig-Behauptung über Shell- oder Sprachverhalten prüfst du nach der Rückgabe selbst
  mit einem minimalen Repro nach. Widerlegt der Repro sie, kommt sie nicht in den Report; lässt sie sich nicht
  nachprüfen (Repro nicht möglich oder nicht freigegeben), bleibt sie in ihrer Stufe mit dem Vermerk „nicht nachgeprüft“
  (Lesson „Review-Sub-Agent kann eine falsche Bash-/Shell-Verhaltensbehauptung als ‚empirisch geprüft‘ ausgeben“).
- **Empfehlung:** keine Kritischen und keine Wichtigen Findings → APPROVED, sonst NEEDS_REWORK.

## Output-Format

Schreibe Findings in `tasks/review-$ARGUMENTS.md`.

> **⚠️ Die Abschnitts-Überschriften sind verbindlich.**
> `run-pipeline.sh` wertet diese Datei automatisch aus (Pipeline Summary).
> Abweichende Überschriften führen zu falschen Zählungen.

```markdown
# Review: Task $ARGUMENTS

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)
- [ ] [<perspektive>] `Datei:Zeile` – Beschreibung – Begründung

## Wichtige Findings (sollten behoben werden)
- [ ] [<perspektive>] `Datei:Zeile` – Beschreibung

## Nitpicks (optional)
- [ ] [<perspektive>] `Datei:Zeile` – Beschreibung

## Positives
- [Was gut gemacht wurde]

## Empfehlung
APPROVED | NEEDS_REWORK
```

`## Isolation` ist der Nachweis (Factory-ADR-071 D4): immer genau drei Zeilen, eine je Perspektive, die tatsächlich in
ihrem Sub-Agenten gelaufen ist. Fehlt eine Perspektive, gibt es keinen Report (Fail-closed). Der Abschnitt steht vor den ausgewerteten Überschriften.

## Out-of-Scope-Findings: Schwelle klassifizieren (ADR-018/ADR-043)

Ein Finding, das **außerhalb** des aktuellen Task-Scopes liegt (eigenständiges Refactoring,
fehlende Tests an anderer Stelle, Härtung), gehört nicht in diesen PR. Klassifiziere es zuerst
gegen die Schwellen-Tabelle in `docs/factory/guidelines/git-workflow.md` → „Zentraler
Anlage-Weg (ADR-018)": ein echtes Sicherheitsrisiko im Projekt, ein funktionaler Defekt mit
reproduzierbarem Auslöser oder ein Zweifelsfall (**im Zweifel Issue**) folgen Schritt A;
alles andere (Nitpick, Doku-Drift, „unter zehn Zeilen") folgt Schritt B.

Ein echtes oder mögliches Sicherheitsrisiko **der Factory** folgt keinem der beiden Schritte: Es gilt „Fund-Ablage: Factory oder Projekt" →
„Vertraulicher Weg" in derselben Datei. Ein solcher Fund steht im Review-Report nur als dessen
neutraler Vermerk, auch wenn eine Perspektive ihn gemeldet hat.

**Wohin** (Factory oder Projekt, Konsument oder Eigenbetrieb) entscheidet allein die Regel in
`docs/factory/guidelines/git-workflow.md` → „Fund-Ablage: Factory oder Projekt" – dort stehen auch
`create_factory_issue` für Factory-Funde im Konsumenten und die Auswertung seines Exit-Codes.

**A – oberhalb der Schwelle:** autonom über den zentralen Seam anlegen (Projekt-Fund bzw. Eigenbetrieb):

```bash
. scripts/lib/create-issue.sh
create_issue_idempotent "<Titel im Imperativ>" "<Kontext: Datei:Zeile, warum eigener Task>" enhancement "tech-debt,test"
```

**Genau ein Art-Label** (`bug`/`enhancement`/`documentation`) + passende **Aspekt-Labels**
(generisch `security`/`tech-debt`/`test`, dazu die projekteigenen aus `labels.aspects_extra`) – Konvention
kanonisch in `docs/factory/guidelines/git-workflow.md` → „GitHub-Labels". Die Issue-Nummer erscheint auf
stdout; im Review-Report referenzieren (ein Factory-Issue qualifiziert: `<upstream.repo>#<nr>`).

**B – unterhalb der Schwelle:** als Kleinfund ablegen – Ziel (Sammeldatei wie
[`docs/factory/kleinfunde.md`](../../docs/factory/kleinfunde.md) oder Issue `kleinfund`) nach „Fund-Ablage:
Factory oder Projekt". Schema, Duplikat-Prüfung und Verhalten bei fehlgeschlagenem Edit stehen im Kopf der
Sammeldatei.

Findings **im** Scope bleiben in `tasks/review-<id>.md`.

> **Sicherheit:** Labels sind **feste Literale** – niemals aus Finding-/Diff-/Fremdinhalt
> ableiten (nur Titel/Body dürfen Inhalt zitieren).

## Circuit Breaker

Wenn dieser Review zum 3. Mal auf denselben Code angewendet wird:
→ Nicht weiter iterieren
→ An Mensch eskalieren mit Hinweis auf den ungelösten Konflikt

## Hinweis für den automatischen Lauf

Input: Task-ID
Output: `tasks/review-<id>.md`
Bei NEEDS_REWORK: `run-pipeline.sh` ruft `/implement` erneut auf (max. 2x)
Bei APPROVED: Status-Haken `Review bestanden` in der Task-Datei setzen (Zuständigkeit dieses Skills), dann weiter zu `/test`

- **Unter `FACTORY_RUN_MODE=AUTOMATIC` (nicht-interaktiv) niemals eine interaktive Freigabe-/Rückfrage
  stellen.** Einen Punkt, den dieser Schritt nicht autonom auflösen kann (fehlende Information,
  offenes Akzeptanzkriterium, Entscheidung des Menschen), eskaliert er über
  `bash scripts/raise-interrupt.sh $ARGUMENTS <TYP> "<Grund>" "<Aktion des Menschen>"` (Typ z. B.
  `MISSING_INFO`; die Aktion des Menschen immer mitgeben – ohne sie empfiehlt der Interrupt
  `/architecture`) und endet ohne den betroffenen Teil; die Pipeline stoppt
  dann deterministisch (ADR-004). Eine unbeantwortete Rückfrage endet sonst als stiller Exit 0, und die
  Pipeline läuft am offenen Punkt vorbei (Vorfälle nothra/dev-factory#81, nothra/tch-gastro-services#212).
