# Task 109: factory-poll-entfernen

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
factory-poll (Skript, Workflow, Tests), die Label-Zustandsmaschine `factory::*`, `FACTORY_CREATE_ISSUE_TOKEN` und die
`factory::`-Denylist im Issue-Seam entfernen; Doku, ADR-Status und CHANGELOG nachziehen (Factory-ADR-068 §2, Folge-Task A).
Spec: `docs/specs/spec-109-factory-poll-entfernen.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] AK109.1 · Grep-Regel erfüllt (nur Historie, ADR-Statusnotizen und CHANGELOG)
- [x] AK109.2 · factory-poll.sh, factory-poll.yml, factory-lock-103-tests.sh gelöscht; OWNERSHIP/Manifest konsistent
- [x] AK109.3 · Seam ohne Token-Override und ohne `factory::`-Denylist, per Test belegt
- [x] AK109.4 · Skills review/codify/security-review ohne `factory::`-Satz (Patch-Workflow)
- [x] AK109.5 · ADR-008 superseded; Nachträge in ADR-013, -045, -018, -063; ADR-068 nennt E-A1..E-A3
- [x] AK109.6 · OPERATING/FACTORY/git-workflow ohne Async-Start, Labels, zweites Token; Metriken nur lokal
- [x] AK109.7 · CHANGELOG „Unreleased“ mit Konsumenten-Hinweis zur Entfernung
- [x] AK109.8 · Beide Suiten und Syntaxprüfung grün

## Technische Notizen
- Kein neuer ADR: ADR-068 deckt die Entfernung ab; die zwei offenen Punkte stehen als Nachtrag 2026-12-12 (E-A1..E-A3)
  in ADR-068, in Phase 1 geschrieben.
- Löschen getrackter Dateien und `.claude/**` laufen headless über `tasks/patch-109.diff`.
- Blocker 2026-12-12 aufgelöst: `tasks/patch-109.diff` ist angewendet und in `d2d9002` committet (Löschungen +
  `.claude/**`). Nachweis nach dem Apply: AK109.1-Grep trifft nur `CHANGELOG.md` (Unreleased + releaste Abschnitte),
  `ownership-check.sh` grün (359 Dateien), `factory-release-manifest.sh HEAD` fehlerfrei ohne die Poll-Dateien,
  ausgelieferte Suite im Container 3530 grün / 0 rot, Projekt-Suite 495 grün / 0 rot.
- AK109.8: Syntaxprüfung grün im pre-commit (Lint) und pre-push (Typecheck) von `302b96c`; dort auch Suite 3530/0 und
  Projekt-Check grün.
- `factory-commit.sh` hatte die untracked `tasks/patch-109.diff` in `302b96c` mit eingesammelt. Erledigt
  (Review-Finding kritisch, Runde 1 und 2): Mit Freigabe per `git rm` in `d5b9498` entfernt; `git ls-files tasks/`
  zeigt keine `patch-109.diff` mehr.
- AK109.3: Tests im Seam-Test 13 (`run-tests.sh`) und in `factory-lock-91-tests.sh`; Label-Präfix und Variablenname
  entstehen zur Laufzeit, damit die Grep-Regel AK109.1 die Tests nicht trifft.
- ADR-Index `docs/factory/adr/README.md`: ADR-008 auf „Superseded by ADR-068“ gesetzt (AK109.5).
- Nach dem Merge (E-A3, nur mit Freigabe): Labels `factory::*` in dev-factory und nothra/tch-gastro-services löschen,
  dort Environment `factory-poll` samt Secret entfernen und den Fine-grained PAT dahinter widerrufen (Security-Review).

## Offene Fragen
Keine – E-A1 (Token ganz entfernen), E-A2 (Denylist entfernen), E-A3 (Aufräumen nach Merge) am 2026-12-12 entschieden.

## Review-Findings
<!-- Wird durch /review befüllt -->
Review-Runde 1 (`tasks/review-109.md`): wichtig (Task-Datei uncommittet) behoben; kritisch (`patch-109.diff`
getrackt) in `d5b9498` behoben. Nitpicks ADR-018-Absatz, OPERATING §0.4-Begründung und §5.2-Halbsatz übernommen. Der tote Anker im
historischen ADR-008-Text bleibt bewusst (ADR-Text ist Historie, AK109.1).
Review-Runde 2: Task-Datei meldet den offenen Punkt jetzt wahrheitsgemäß; Nitpick Zeilenlänge OPERATING §5.2
umgebrochen. Keine offenen Findings mehr.
Review-Runde 3 (Circuit Breaker, Eskalation `git rm`) und Runde 4 (Bestätigung nach `d5b9498`): APPROVED.

## Refactoring-Notizen
Clean-Code-Pass über den Diff (`origin/main...HEAD`): Der Diff besteht fast nur aus Löschungen. Es gibt keine
Duplikation, keine toten Helfer (`_cri_is_reserved_label`, `_cri_use_issue_token`, `_cri_warn_upstream_failed` und
alle Aufrufer sind weg, `grep` findet keine Reste) und keine irreführenden Namen oder Kommentare. Die Aspekt-Schleife
in `create_issue` ist durch das Entfernen des Guards bereits flacher geworden (ein `[ -n "$token" ] && …` statt
verschachteltem if/else). Es war kein weiterer Umbau nötig, daher keine Code-Änderung und kein neues Verhalten. Funde
außerhalb des Diffs: keine.

## Codify-Notizen
Neue Lesson zur Patch-Datei im Commit (`lessons/INDEX.md`, Gruppe `factory-workflow`). Die Korrektur in `factory-commit.sh`
ist noch als Issue anzulegen (Anlage brauchte eine Freigabe, siehe `tasks/codify-109.md`).

## PR-Shepherd-Notizen
PR-Shepherd 2026-12-12: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `feature/109-factory-poll-entfernen`
Erstellt: 2026-12-12 21:46
