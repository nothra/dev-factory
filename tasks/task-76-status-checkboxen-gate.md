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
- [ ] AK4 – `/pr-shepherd` schreibt keine Freigabe-Notiz, solange der Endzustand nicht hergestellt ist

## Technische Notizen
Root Cause 2026-12-02: `.github/workflows/factory-ci.yml` (kein Job) – die Guardrail „keine offenen Checkboxen → kein Done"
hatte nur `completion-check.sh` als Stop-Hook mit `exit 0` (Hinweis, kein Gate), und kein Skill-Text wies die
Status-Haken einem Schritt zu (`implement.md:109` meinte die Akzeptanzkriterien, `review.md` erwähnte sie gar nicht).
Root Cause AK4: `.claude/commands/pr-shepherd.md:119` – die Notiz „Merge freigegeben" stand vor dem Merge-Befehl, ohne
anschließenden Nachweis des Endzustands.

Fix:
- `scripts/checks/task-checkboxes-check.sh` (neu): Task-ID aus `PR_HEAD_REF` (`<typ>/<id>-…`), rot bei
  `^[[:space:]]*[-*] \[ \]` in `tasks/task-<id>-*.md`; grün ohne Task-ID im Branch oder ohne Task-Datei.
- `factory-ci.yml`: Job `task-checkboxes`, nur `pull_request` und Nicht-Draft; Trigger-Typen um `ready_for_review`
  ergänzt. Der Draft-Filter vermeidet Dauer-Rot während der Arbeit; der letzte Commit (pr-shepherd-Notiz) kommt nach
  `gh pr ready`, das Gate läuft also auf dem finalen Head.
- Skill-Texte: je Status-Haken der zuständige Skill (Name in Backticks; Drift-Guard gegen die Vorlage in `start-work.sh`).
- `pr-shepherd.md` Schritt 6.1: Notiz nennt nur Nachgewiesenes, Vorbedingung `isDraft == false` + Gate grün.
- Test-Guard #431 AK-F1 (Job-Liste von `factory-ci.yml`) um `task-checkboxes` erweitert.

Offen:
- `pr-shepherd.md` Schritt 6.4 (Endzustand nach dem Merge-Befehl per `state`/`autoMergeRequest` nachweisen, sonst
  `raise-interrupt.sh … INCOMPLETE_OUTCOME`): Edit vom Auto-Mode-Klassifikator abgelehnt, wartet auf Freigabe.
- `task-checkboxes` als Required Check in `protect-main` eintragen (serverseitige Einstellung, Mensch) und ADR-029
  nachtragen.

Hinweis für `/codify`: Muster „Guardrail nur als Prosa + nicht blockierender Hook" – eine Regel ohne zuständigen Schritt
und ohne fail-closed Gate hängt am Zufall des Agenten. Zweites Muster: eine Erfolgsmeldung, die vor dem Nachweis
geschrieben wird.

## Offene Fragen
- Soll `task-checkboxes` im Factory-Repo Required Check werden (Ruleset-Änderung + ADR-029-Nachtrag)?

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `fix/76-status-checkboxen-gate`
Erstellt: 2026-12-02 17:57
