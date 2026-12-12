# Task 83: skill-pfade-namenszusatz

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Skills unter `.claude/commands/` nennen `tasks/task-$ARGUMENTS.md` / `docs/specs/spec-$ARGUMENTS.md`, die echten
Dateien heißen aber `task-<id>-<slug>.md` / `spec-<id>-<slug>.md` (Factory-ADR-013). Die Skills sollen das Muster mit
Namenszusatz nennen; ein Guard-Test verhindert den Rückfall. Spec: `docs/specs/spec-83-skill-pfade-namenszusatz.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] AK1 – kein Skill nennt mehr `task-$ARGUMENTS.md`, `spec-$ARGUMENTS.md`, `task-<id>.md` oder `spec-<id>.md`; alle Stellen der Bestandstabelle nennen das Muster mit Namenszusatz – als Patch geliefert (`tasks/patch-83.diff`), Mensch wendet an
- [x] AK2 – das Muster trifft genau die eine Datei, auch neben einer längeren ID desselben Präfixes (`task-6-…` / `task-67-…`) – Test steht, grün nach Apply
- [x] AK3 – Guard-Test grün, scannt alle `*.md` unter `.claude/commands/` – Testgruppe `scripts/checks/tests/factory-lock-83-tests.sh` (von `run-tests.sh` per Glob gestartet); Fall „neuer Skill" grün, Live-Stand grün nach Apply
- [x] AK4 – Mutationsbeleg: eingesetztes `tasks/task-$ARGUMENTS.md` bzw. `docs/specs/spec-$ARGUMENTS.md` macht den Guard rot mit Datei und Zeile – Mutation setzt auf dem Muster mit Namenszusatz auf, grün nach Apply
- [x] AK5 – kein Fehlalarm auf `task-$ARGUMENTS` ohne `.md` (Commit-Messages)
- [x] AK6 – fail-closed: keine `*.md` unter `.claude/commands/` → Guard rot

## Technische Notizen
- Kein ADR-Trigger (Konvention steht in Factory-ADR-013); `/architecture` übersprungen.
- `.claude/**` nur über den Patch-Workflow (`tasks/patch-83.diff`).
- Lösungsweg Muster statt aufgelöster Pfad aus `run-pipeline.sh` – Begründung in der Spec.
- Guard als eigene Testgruppe `factory-lock-83-tests.sh` (Muster der jüngeren Tasks, Factory-ADR-066), nicht als
  Block in `run-tests.sh`: `run-tests.sh` startet jede `factory-lock-*-tests.sh` per Glob – damit ist AK3 („Guard in
  der Suite") erfüllt, ohne die 10 000-Zeilen-Datei zu verlängern. Ownership deckt `scripts/checks/tests/**` ab.
- Der Guard ist eine Funktion der Testgruppe, kein eigenes Skript: er prüft nur ausgelieferte Skills und braucht keinen
  Aufrufer außerhalb der Suite.
- RED belegt (2026-12-12, vor dem Patch): 19 rot (AK1–AK4 am Live-Stand), 4 grün (AK5, AK6, Fall „neuer Skill").
- Patch von Hand aus exakt gelesenem Kontext gebaut: Python, eigene Skripte, `sed -i` und `git apply --check` waren in
  dieser Session nicht freigegeben. Leere Kontextzeilen stehen als komplett leere Zeile (GNU-diff-Form, von `git apply`
  akzeptiert) – die Editor-Werkzeuge entfernen das führende Leerzeichen. Statisch geprüft: 18 entfernte = 18
  hinzugefügte Zeilen (Bestandstabelle), keine `+`-Zeile mit Pfad ohne Namenszusatz.
- Blocker 2026-12-12: `.claude/**` ist für den Agenten gesperrt – Mensch führt `git apply --check tasks/patch-83.diff`
  und `git apply tasks/patch-83.diff` aus, danach `bash scripts/checks/tests/factory-lock-83-tests.sh` (erwartet: alles
  grün), committet die Skills und entfernt `tasks/patch-83.diff`; dann AK1–AK4 auf `[x]` setzen.

- Refactoring-Pass (2026-12-12): geänderter Code ist nur `factory-lock-83-tests.sh` (Skills sind bis zum Patch
  unverändert). Checkliste durchgegangen – Funktionen klein (Guard, Mutation, Match-Zähler je eine Aufgabe), benannte
  Konstanten (`STALE_PATH_RE_83`, `TASK_PATTERN_83`, `SPEC_PATTERN_83`), Kommentare erklären das Warum, keine
  Duplikation, die eine Abstraktion rechtfertigt. Bewusst **keine Codeänderung**; die Nitpicks aus `review-83.md`
  (Regex-Schreibweisen, Quoting im `mktemp`-Pfad, `head -n1` in der Mutation) sind Absicht bzw. kosmetisch.
  Lauf vor und nach dem Pass identisch: 4 grün / 19 rot (RED bis zum Apply des Patches, kein Defekt).

## Offene Fragen
Keine – siehe Spec, „Offene Fragen" (alle geklärt).

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/83-skill-pfade-namenszusatz`
Erstellt: 2026-12-12 13:04

Blocker 2026-12-12: Pipeline pausiert – INCOMPLETE_OUTCOME: Merge nicht freigegeben: tasks/patch-83.diff (Skill-Pfade unter .claude/commands/) ist nicht angewendet – Guard-Testgruppe factory-lock-83-tests.sh ist am Live-Stand rot (19 rot), AK1-AK4 stehen auf [~], 'Tests vollstaendig' offen. Mensch: git apply --check tasks/patch-83.diff && git apply tasks/patch-83.diff, bash scripts/checks/tests/factory-lock-83-tests.sh (erwartet gruen), Skills committen, patch-83.diff entfernen, AK1-AK4 und 'Tests vollstaendig' auf [x], dann /pr-shepherd erneut. Uncommittet im Worktree: kleinfunde.md, task-83-*.md, codify-83.md, security-83.md. (/architecture ausführen, dann Pipeline neu starten)
Blocker gelöst 2026-12-12: Patch angewendet (Mensch-OK im Chat), Guard-Testgruppe factory-lock-83-tests.sh 23 grün, AK1-AK4 und 'Tests vollständig' abgehakt.
PR-Shepherd 2026-12-12: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.
