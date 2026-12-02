# Task 76: status-checkboxen-gate

## Status
- [x] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Bug (Issue #76): Die Status-Checkboxen in `tasks/task-<id>-*.md` werden nicht verlässlich gesetzt, und kein Gate fängt
offene Haken vor dem Merge ab (PR #74 und #75 liefen mit offenen Haken durch). Der PR-Shepherd schrieb in #67
„Merge freigegeben", obwohl der PR Draft war und Auto-Merge nicht eingeschaltet. Einstieg über `/bug-fix 76`.

## Akzeptanzkriterien
- [x] AK1 – `review.md` und `implement.md` benennen den jeweils zu setzenden Status-Haken (zusätzlich `test.md`,
  `refactor.md`, `security-review.md`, `codify.md`, `pr-shepherd.md`, `bug-fix.md`: sonst bliebe das neue Gate für
  jeden Pipeline-PR rot)
- [x] AK2 – ein Gate (Skript, kein Agenten-Schritt) lehnt eine Task-Datei mit offenen Checkboxen vor dem Merge ab
- [x] AK3 – Mutationsbeleg: das Gate ist rot gegen eine Task-Datei mit offener Checkbox
- [x] AK4 – `/pr-shepherd` schreibt keine Freigabe-Notiz, solange der Endzustand nicht hergestellt ist

## Technische Notizen
Root Cause 2026-12-02: `.github/workflows/factory-ci.yml` (kein Job) – die Guardrail „keine offenen Checkboxen → kein Done"
hatte nur `completion-check.sh` als Stop-Hook mit `exit 0` (Hinweis, kein Gate), und kein Skill-Text wies die
Status-Haken einem Schritt zu (`implement.md:109` meinte die Akzeptanzkriterien, `review.md` erwähnte sie gar nicht).
Root Cause AK4: `.claude/commands/pr-shepherd.md:119` – die Notiz „Merge freigegeben" stand vor dem Merge-Befehl, ohne
anschließenden Nachweis des Endzustands.

Fix:
- `scripts/checks/task-checkboxes-check.sh` (neu): Task-ID aus `PR_HEAD_REF` (`<typ>/<id>-…`), rot bei
  `^[[:space:]]*[-*] \[ \]` in `tasks/task-<id>-*.md` und bei unlesbarer Datei (fail-closed); grün ohne Task-ID im Branch
  oder ohne Task-Datei. `completion-check.sh` nutzt dasselbe Muster.
- `.github/workflows/factory-task-checkboxes.yml` (neu, eigener Workflow): Job `task-checkboxes`, nur Nicht-Draft-PRs,
  Trigger inkl. `ready_for_review` – startet beim Draft-Wechsel nur das Gate, nicht die Jobs aus `factory-ci.yml`.
- Skill-Texte: je Status-Haken der zuständige Skill (Name in Backticks; Test mit Tabelle Haken → Skill-Datei, gegen die
  Vorlage in `start-work.sh`); `/requirements` ersetzt die Vorlagen-Zeile `- [ ] GIVEN …`.
- `pr-shepherd.md` Schritt 6 (Review-Runde 1): Haken + Notiz → Gate lokal prüfen → Commit/Push → erst dann `gh pr ready`
  (Schritt 5b verweist dorthin) → Merge → Endzustand über `bash scripts/lib/verify-final-state.sh` (neuer Direktaufruf
  der Lib, dieselbe Prüfung wie am Ende von `run-pipeline.sh`), sonst `INCOMPLETE_OUTCOME`.
- Doku: OPERATING.md §1.2/§2.2/Interrupt-Tabelle, Factory-ADR-029 Nachtrag (`task-checkboxes` als Required Check),
  CONTRIBUTING.md, CHANGELOG (Neu + Behoben, Konsumenten-Folgen), `run-pipeline.sh`-Abschlusshinweis bei `PR_SHEPHERD=false`.

Offen:
- `task-checkboxes` als Required Check in `protect-main` eintragen (serverseitige Einstellung, Mensch) – erst nach dem
  Merge dieses PRs (Reihenfolge laut ADR-029-Nachtrag).

Hinweis für `/codify`: Muster „Guardrail nur als Prosa + nicht blockierender Hook" – eine Regel ohne zuständigen Schritt
und ohne fail-closed Gate hängt am Zufall des Agenten. Zweites Muster: eine Erfolgsmeldung, die vor dem Nachweis
geschrieben wird.

## Offene Fragen
<!-- keine – Required-Check-Frage per ADR-029-Nachtrag entschieden -->

## Review-Findings
Runde 1 (`tasks/review-76.md`, NEEDS_REWORK): 1 kritisch, 7 wichtig, 8 Nitpicks – alle in der Rework-Iteration 1
adressiert (siehe Fix oben); Ruleset-Eintrag bleibt Handgriff nach dem Merge.

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `fix/76-status-checkboxen-gate`
Erstellt: 2026-12-02 17:57
