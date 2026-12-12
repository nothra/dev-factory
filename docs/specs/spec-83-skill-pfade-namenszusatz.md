# Spec: Skill-Pfade auf Task-/Spec-Dateinamen mit Namenszusatz anpassen

## Kontext

`start-work.sh` legt Task- und Spec-Dateien seit Factory-ADR-013 mit Namenszusatz an:
`tasks/task-<id>-<slug>.md`, `docs/specs/spec-<id>-<slug>.md`. Die Skills unter `.claude/commands/` verweisen im
Abschnitt „Kontext laden" (und an einigen weiteren Stellen) aber auf `tasks/task-$ARGUMENTS.md` bzw.
`docs/specs/spec-$ARGUMENTS.md` – ein Pfad, den es nie gibt.

Belegt im Pipeline-Lauf zu #55: Die Agenten fanden die Dateien nur per Suche. Das hängt vom Agenten ab, nicht von
der Regel, und kostet Turns – `/codify` scheiterte dort am Turn-Limit 8. Dieselbe Fehlerklasse hatte schon
`pipeline_summary()` (#67, Lesson in `docs/factory/lessons/factory-workflow.md`); im Skript ist sie behoben, in den
Skills nicht.

Bestand (2026-12-12, `grep -nE '(task|spec)-(\$ARGUMENTS|<id>)\.md' .claude/commands/*.md`):

| Skill | Stellen |
|-------|---------|
| `architecture.md` | Spec |
| `bug-fix.md` | Task (2×) |
| `codify.md` | Task |
| `implement.md` | Task, Spec |
| `pipeline.md` | Task (2×), Spec |
| `pr-shepherd.md` | Task |
| `refactor.md` | Task |
| `release-notes.md` | Task (Platzhalter `<id>`) |
| `requirements.md` | Task |
| `review.md` | Task, Spec |
| `security-review.md` | Task |
| `test.md` | Task, Spec |

## Lösungsweg (Entscheidung)

Die Skills nennen das Muster mit Namenszusatz: `tasks/task-$ARGUMENTS-*.md` und `docs/specs/spec-$ARGUMENTS-*.md`
(bei `release-notes.md` entsprechend `tasks/task-<id>-*.md`).

Begründung gegenüber der Alternative „`run-pipeline.sh` übergibt den aufgelösten Pfad":
- Die Skills laufen auch manuell (Stage 2, `/implement 83` von Hand) – dort gibt es kein `run-pipeline.sh`, das
  einen Pfad auflösen könnte. Nur das Muster wirkt in beiden Stufen.
- Kein Eingriff in die Argument-Schnittstelle zwischen `run-pipeline.sh` und den Skills.
- Das Muster ist kollisionsfrei: `task-6-*.md` trifft `task-67-…md` nicht, weil nach der ID der Bindestrich folgt
  (die Präfix-Kollision aus #67 entsteht erst bei `task-6*.md`).

## Scope

**Inbegriffen:**
- Alle Pfadangaben `tasks/task-$ARGUMENTS.md`, `docs/specs/spec-$ARGUMENTS.md` und `tasks/task-<id>.md` /
  `docs/specs/spec-<id>.md` in `.claude/commands/*.md` auf das Muster mit Namenszusatz umstellen (Tabelle oben).
- Ein Guard-Test in der ausgelieferten Suite `scripts/checks/tests/run-tests.sh`, der jeden Skill unter
  `.claude/commands/` auf einen Rückfall prüft, mit Mutationsbeleg.
- Die Änderungen an `.claude/**` laufen über den Patch-Workflow (`tasks/patch-83.diff`, Lesson aus
  nothra/tch-gastro-services#91).

**Nicht inbegriffen:**
- Änderungen an `run-pipeline.sh` oder an der Argumentübergabe an die Skills.
- Der Bezeichner `task-$ARGUMENTS` in Commit-Messages (`bug-fix.md`, `pr-shepherd.md`, z. B.
  `"fix: … (task-$ARGUMENTS)"`) – das ist kein Dateipfad und bleibt.
- Andere Dateinamen unter `tasks/` (`review-<id>.md`, `codify-<id>.md`, `security-<id>.md`, `patch-<id>.diff`):
  sie tragen keinen Namenszusatz und sind korrekt.
- Historische Erwähnungen in `CHANGELOG.md`, `tasks/*.md`, `docs/specs/*.md`, Lessons und Testkommentaren.
- Die übrigen Punkte aus dem #49-Nitpick zu `pipeline.md` (Vorbedingung „mindestens ein AK").

## Akzeptanzkriterien

- [ ] AK1 – GIVEN die Command-Dateien unter `.claude/commands/` WHEN man sie nach `task-$ARGUMENTS.md`,
  `spec-$ARGUMENTS.md`, `task-<id>.md` oder `spec-<id>.md` durchsucht THEN gibt es keinen Treffer; jede in der
  Bestandstabelle genannte Stelle nennt stattdessen das Muster mit Namenszusatz (`task-$ARGUMENTS-*.md`,
  `spec-$ARGUMENTS-*.md` bzw. `task-<id>-*.md`).
- [ ] AK2 – GIVEN eine Task-Datei `tasks/task-<id>-<slug>.md` und eine Spec `docs/specs/spec-<id>-<slug>.md`
  WHEN man das Muster aus einem Skill auf das Repo anwendet THEN trifft es genau diese eine Datei, auch wenn
  zusätzlich eine Datei mit längerer ID desselben Präfixes existiert (z. B. `task-6-…` neben `task-67-…`).
- [ ] AK3 – GIVEN der Guard-Test in `scripts/checks/tests/run-tests.sh` WHEN er gegen den Stand des Repos läuft
  THEN ist er grün; er prüft alle `*.md` unter `.claude/commands/`, nicht eine hart kodierte Skill-Liste.
- [ ] AK4 – GIVEN eine Kopie der Command-Dateien, in die in genau einem Skill wieder `tasks/task-$ARGUMENTS.md`
  (bzw. in einem zweiten Fall `docs/specs/spec-$ARGUMENTS.md`) eingesetzt wurde WHEN der Guard läuft THEN
  schlägt er fehl und nennt Datei und Zeile (Mutationsbeleg).
- [ ] AK5 – GIVEN eine Command-Datei mit `task-$ARGUMENTS` in einer Commit-Message (ohne `.md`) WHEN der Guard
  läuft THEN bleibt er grün (kein Fehlalarm auf Bezeichner, die keine Pfade sind).
- [ ] AK6 – GIVEN der Guard WHEN er unter `.claude/commands/` keine einzige `*.md` findet THEN schlägt er fehl
  statt grün durchzulaufen (fail-closed).

## Fehlerszenarien

- [ ] Verzeichnis `.claude/commands/` leer oder falsch aufgelöst → Guard rot (AK6).
- [ ] Rückfall in einem neu hinzugefügten Skill → Guard rot, weil er alle Dateien scannt, nicht eine Liste (AK3).
- [ ] Bezeichner ohne `.md` (Commit-Message) → kein Fehlalarm (AK5).

## Offene Fragen

- [x] Muster in den Skills oder aufgelöster Pfad aus `run-pipeline.sh`? → Muster (siehe „Lösungsweg"): wirkt auch
  in Stage 2, keine Schnittstellenänderung.
- [x] Ausgelieferte Suite oder Projekt-Suite? → ausgeliefert: der Guard prüft nur ausgelieferte Dateien
  (`.claude/commands/**`, Seite `factory`) und setzt nichts Projektspezifisches voraus (Factory-ADR-064 D6).
- [x] ADR nötig? → nein: keine Technologie-, Architektur-, Schnittstellen- oder irreversible Entscheidung; die
  Namenskonvention selbst steht bereits in Factory-ADR-013.
