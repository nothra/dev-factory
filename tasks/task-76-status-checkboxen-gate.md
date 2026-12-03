# Task 76: status-checkboxen-gate

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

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
- `pr-shepherd.md` Schritt 6: Haken + Notiz → Gate lokal prüfen → Commit/Push → erst dann `gh pr ready` (Schritt 5b
  verweist dorthin) → `scripts/checks/pr-check-wait.sh task-checkboxes` (neu: wartet auf einen bestandenen Lauf, schließt
  das Zeitfenster „übersprungen = grün" nach dem Draft-Wechsel) → Merge → `scripts/checks/final-state-check.sh` (neu:
  Wrapper über `lib/verify-final-state.sh`, dieselbe Prüfung wie am Ende von `run-pipeline.sh`), sonst `INCOMPLETE_OUTCOME`.
- `bug-fix.md`: setzt `In Bearbeitung` und hakt nur Akzeptanzkriterien ab, nie fremde Status-Haken.
- Doku: OPERATING.md §0.8 (neu, Einrichtung des Required Checks), §1.2/§2.2/Interrupt-Tabelle, Factory-ADR-029 Nachtrag
  und Decision-Liste, CONTRIBUTING.md, CHANGELOG (Neu + Behoben, Konsumenten-Folgen), `run-pipeline.sh`-Abschlusshinweis
  bei `PR_SHEPHERD=false`; out-of-scope-Fund der Lib-Meldung in `docs/factory/kleinfunde.md`.
- Tests: Reihenfolge in Schritt 6 mit „genau ein Vorkommen je Anker", Wrapper hermetisch mit gh-Stub und Mutant
  (`pr_shepherd=false`), Warte-Skript mit gh-Stub, `* [ ]`-Fall.

PR-Shepherd 2026-12-03: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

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
Iteration 2 (NEEDS_REWORK): 0 kritisch, 6 wichtig, 10 Nitpicks – alle in der Rework-Iteration 2 adressiert; der
out-of-scope-Fund steht in `docs/factory/kleinfunde.md`. Nächstes `/review` ist die letzte Iteration (Circuit Breaker).
Iteration 3 (NEEDS_REWORK, Circuit Breaker): 0 kritisch, 1 wichtig, 11 Nitpicks. Nach Entscheidung des Menschen
(„Fix + kurzes Nachreview") behoben: das wichtige Finding (gh-Stub wendet den `-q`-Ausdruck mit `jq` auf Fixtures je
Aufruf an, `sleep`-Stub protokolliert; sieben Mutanten von `pr-check-wait.sh` rot) und die Nitpicks „fail vor pass",
„Exit-2-Grund auf stdout" samt Test, Usage-Präfix und Test für nicht-numerisches `FACTORY_CHECK_WAIT_TRIES`. Die übrigen
Nitpicks bleiben bewusst offen (Doku-Feinschliff, optionales Umbenennen, out-of-scope `factory-poll.yml`).

## Test-Notizen
`/test` 2026-12-03: Abdeckung je AK geprüft; keine Zeilen-Coverage (Bash), Maßstab ist das Suite-Gate. Ergänzt
(8 Assertions, je per Mutant rot belegt): Meldung bei unlesbarer Datei, `[X]` gilt als gesetzt, mehrere Task-Dateien zur
ID, `PR_HEAD_REF` vor Git-Branch und Rückfall auf den Git-Branch (umgedrehte Reihenfolge wäre in CI stets grün gewesen),
Workflow: `github.head_ref` nur über `env:`, `persist-credentials: false`. Bewusst offen: detached HEAD/ungepushter Commit
am Wrapper (prüft die Lib direkt, #212-Block), Checkbox im Code-Fence (dokumentierte Grenze).

## Refactoring-Notizen
`/refactor` 2026-12-03: In `task-checkboxes-check.sh` den doppelten Ausdruck für den relativen Dateipfad in die Variable
`task_file_relative` gezogen; Ausgabe und Exit-Codes unverändert. Sonst nichts geändert. Die Muster-Zeile in zwei Skripten
bleibt bewusst doppelt (per Test bewacht), und testverankerte Textstellen in Skills und Workflow bleiben unangetastet.

## Security-Notizen
`/security-review` 2026-12-03 (`tasks/security-76.md`): PASSED, ohne Blocker und ohne wichtige Findings. Vier Hinweise:
- Ein PR-Autor kann das Gate aus dem eigenen PR-Stand umgehen. Das gilt für jeden Required Check unter `pull_request`, ist also nicht neu.
- Direkt nach `gh pr ready` bleibt ein kurzes Fenster für einen manuellen Merge. Den Shepherd-Pfad schließt `pr-check-wait.sh`.
- `pr-check-wait.sh` ist robust.
- Tag- statt SHA-Pinning der Actions betrifft das ganze Repo (out-of-scope, Issue #85).

## Codify-Notizen
`/codify` 2026-12-03 (`tasks/codify-76.md`): vier Lessons.
- `factory-workflow.md`: Guardrail ohne zuständigen Schritt und ohne Gate; Erfolgsmeldung erst nach dem Nachweis, ein übersprungener Required Check zählt als grün.
- `testing.md`: Ein Stub, der seine Argumente ignoriert, testet weder Filter noch Wiederholung; Vorrang zweier Eingabequellen nur mit widersprechenden Quellen testen.

Dazu gibt es je Lesson eine Index-Zeile. CLAUDE.md und die Guidelines bleiben unverändert (Deckel durch Factory-ADR-047).

---
Branch: `fix/76-status-checkboxen-gate`
Erstellt: 2026-12-02 17:57
