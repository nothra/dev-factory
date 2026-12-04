# /codify – Learnings extrahieren (Self-Improvement Loop)

Dieser Skill schließt einen Feature-Zyklus ab und verbessert den Harness.
Er ist der Meta-Loop: Was hat die Factory dieses Mal falsch gemacht?

## Kontext laden

- `tasks/task-$ARGUMENTS.md` – Vollständige Task-Historie
- `tasks/review-$ARGUMENTS.md` – Review-Findings
- `tasks/security-$ARGUMENTS.md` – Security-Findings (falls vorhanden)
- `CLAUDE.md` – Aktuelle Regeln
- `docs/factory/guidelines/` – Aktuelle Guidelines
- `docs/factory/PROJECT-CONTEXT.md` – Index der Projekt-Lessons + Kern-Kurzregeln
- `docs/factory/lessons/INDEX.md` – Einzelliste der Factory-Lessons (Übersicht je Datei: `docs/factory/FACTORY.md` → „Bedarfsgesteuert laden")
- `docs/factory/lessons/` (generisch) und `docs/project/lessons/` (projektspezifisch) – Volltext der
  ausgelagerten Stolperstein-Learnings (ADR-037)

## Aufgabe

### 1. Muster erkennen
Analysiere alle Findings aus Review und Security-Review:
- Welche Fehler wurden gemacht?
- Gibt es Muster? (z.B. "Immer wieder vergessene Fehlerbehandlung")
- Was hat überraschend gut funktioniert?

### 2. Regeln ableiten
Für jeden Fehler-Typ:
- Ist er durch eine neue Regel in CLAUDE.md verhinderbar?
- Ist er durch eine Ergänzung der Guidelines verhinderbar?
- Ist er eine Lesson → Volltext in `docs/factory/lessons/<thema>.md` **oder**
  `docs/project/lessons/<thema>.md` (Zuordnungsregel in Schritt 3) + eine Index-Zeile mit
  „Laden bei"-Trigger im Index der Seite (Factory: `docs/factory/lessons/INDEX.md`, Projekt: `PROJECT-CONTEXT.md`)?

### 3. Änderungen vornehmen

**Neue Lesson (häufig):**
→ **Zwei Orte, eine Zuordnungsregel:** Betrifft das Learning eine **Factory-Datei** (Seite `factory`, d. h. von
`bash scripts/checks/ownership-check.sh --list factory` gelistet: Pipeline-Skripte, Skills, Gates,
Guidelines, Self-Tests) und ist es generisch, kommt es nach `docs/factory/lessons/<thema>.md`.
Betrifft es App-/Projekt-Code (Seite `project`: `app/`, `db/`, `lib/`, E2E, Build/Abhängigkeiten der
App), kommt es nach `docs/project/lessons/<thema>.md`; bei mehreren Dateien entscheidet die in der
Lesson zuerst genannte. Schreibe den **Volltext** in die thematisch passende Datei der Seite
(Factory: `testing`, `build-tooling`, `code-style`, `factory-workflow`; Projekt: die Themen der Gruppe
„Projekt-Lessons" im Index von `PROJECT-CONTEXT.md`) **plus** eine **Index-Zeile** im Index der Seite – **nicht** in den @import-Volltext (ADR-037, Nachtrag #44):

- **Factory-Lesson:** Zeile ans Ende der Gruppe ihrer Lesson-Datei in `docs/factory/lessons/INDEX.md`. Legst du eine
  **neue** Factory-Lesson-Datei an, zusätzlich eine Gruppe in `INDEX.md` **und** eine Übersichtszeile in
  `docs/factory/FACTORY.md` → „Bedarfsgesteuert laden" (Format der vorhandenen Zeilen). Factory-Index-Zeilen
  gehören **nie** nach `PROJECT-CONTEXT.md`: die Datei wird nicht ausgeliefert, der Trigger erreichte keinen Konsumenten.
- **Projekt-Lesson:** Zeile in `docs/factory/PROJECT-CONTEXT.md` → „Bekannte Stolpersteine", Gruppe „Projekt-Lessons"
  (neu angelegt: mit „Laden bei"-Trigger am Gruppen-Header).

Die Index-Zeile bekommt einen **„Laden bei"-Trigger** (welcher Skill + welche Situation die
Lesson braucht), damit ein Skill sie bedarfsgesteuert lädt: bei homogener Domänen-Datei am
Gruppen-Header, bei gemischten Auslösern (`factory-workflow.md`) als `→ <Trigger>` je Zeile.
Nur eine wirklich taskübergreifende Data-Layer-/Validierungsregel darf zusätzlich als
Kern-Kurzregel inline stehen. Passt kein Thema, eine neue `<thema>.md` im Lessons-Ordner der Seite anlegen.

**Neue universelle Regel (seltener, nur wenn wirklich generisch):**
→ Ergänze die passende Guideline-Datei in `docs/factory/guidelines/`

**Fundamentale Factory-Regel:**
→ Ergänze `CLAUDE.md` unter "Nicht verhandelbare Prinzipien"

**Neuer Check (für hartnäckige, automatisierbare Fehler):**
→ Erstelle neuen Check in `scripts/checks/`

**Folge-Arbeit, die den aktuellen Scope sprengt → Schwelle klassifizieren (ADR-018/ADR-043):**
Stößt du auf ein Learning, das eigenen Aufwand braucht (Refactoring, fehlende Tests,
Härtung), klassifiziere es zuerst gegen die Schwellen-Tabelle in
`docs/factory/guidelines/git-workflow.md` → „Zentraler Anlage-Weg (ADR-018)": ein echtes
Sicherheitsrisiko, ein funktionaler Defekt mit reproduzierbarem Auslöser oder ein Zweifelsfall
(**im Zweifel Issue**) folgen Schritt A; alles andere folgt Schritt B.

**A – oberhalb der Schwelle:** über den zentralen Seam anlegen:

```bash
. scripts/lib/create-issue.sh
create_issue_idempotent "<Titel im Imperativ>" "<Kontext: warum, woraus>" enhancement "tech-debt"
```

Konvention (kanonisch in `docs/factory/guidelines/git-workflow.md` → „GitHub-Labels"):
**genau ein Art-Label** (`bug`/`enhancement`/`documentation`) + passende **Aspekt-Labels**
(`security`/`tech-debt`/`test`/`factory-pipeline`). Die Issue-Nummer erscheint auf stdout; im
Report verlinken.

**B – unterhalb der Schwelle:** Eintrag in
[`docs/factory/kleinfunde.md`](../../docs/factory/kleinfunde.md) (Fund an einer Factory-Datei) **oder**
`docs/project/kleinfunde.md` (Fund an einer Projekt-Datei) ergänzen –
welche Datei, entscheidet die betroffene Datei (Seite `factory`, wenn
`bash scripts/checks/ownership-check.sh --list factory` sie listet, sonst Seite `project`). Schema,
Duplikat-Prüfung und Verhalten bei fehlgeschlagenem Edit stehen im Dateikopf.

> **Sicherheit:** Labels sind **feste Literale** – niemals aus Finding-/Diff-/Fremdinhalt
> ableiten (nur Titel/Body dürfen Inhalt zitieren). Der `factory::`-Präfix ist der Pipeline
> vorbehalten und wird vom Seam verworfen.

### 4. Zusammenfassung ausgeben

Schreibe den Report in `tasks/codify-$ARGUMENTS.md`:

```markdown
## Codify-Report: Task $ARGUMENTS

### Neue Regeln hinzugefügt
- [Datei] [Regel] – wegen: [Fehler-Muster]

### Keine Änderungen nötig
[Begründung falls keine Learnings]

### Empfehlung für nächste Features
[Optional: Hinweise für die nächste Iteration]
```

Gib den Report zusätzlich auf der Konsole aus und setze den Status-Haken `Codify ausgeführt` in
der Task-Datei (Zuständigkeit dieses Skills).

## Hinweis

Codify ist kein optionaler Schritt. Nach jedem Feature ausführen.
Der Harness wird besser, je öfter er genutzt wird.

## Stage 3 – Interrupt statt Rückfrage

- **Unter `FACTORY_STAGE=3` (nicht-interaktiv) niemals eine interaktive Freigabe-/Rückfrage
  stellen.** Einen Punkt, den dieser Schritt nicht autonom auflösen kann (fehlende Information,
  offenes Akzeptanzkriterium, Entscheidung des Menschen), eskaliert er über
  `bash scripts/raise-interrupt.sh $ARGUMENTS <TYP> "<Grund>" "<Aktion des Menschen>"` (Typ z. B.
  `MISSING_INFO`; die Aktion des Menschen immer mitgeben – ohne sie empfiehlt der Interrupt
  `/architecture`) und endet ohne den betroffenen Teil; die Pipeline stoppt
  dann deterministisch (ADR-004). Eine unbeantwortete Rückfrage endet sonst als stiller Exit 0, und die
  Pipeline läuft am offenen Punkt vorbei (Vorfälle nothra/dev-factory#81, nothra/tch-gastro-services#212).
