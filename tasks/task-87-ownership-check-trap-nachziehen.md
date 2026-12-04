# Task 87: ownership-check-trap-nachziehen

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig (im Review-Nachzug: Matrix beide Modi × Exit 0/1/2, `--list`, SIGTERM, beide `mktemp`-Pfade; kein eigener `/test`-Lauf)
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen (Review-Nitpicks aus #63 und #87 umgesetzt, Test-Helfer statt Wiederholung; kein eigener `/refactor`-Lauf)
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Nachzug zu #63 (PR #74): `load_git_tracked_files` in `scripts/checks/ownership-check.sh` räumt seine Temp-Datei nur per
`rm -f` je Ausgangspfad auf. Bei Abbruch per Signal bleibt die Pfadliste liegen, ein scheiterndes `mktemp` endet mit Exit 1
statt 2. Dazu die zwei Review-Nitpicks aus `tasks/review-63.md` (Kommentar, `tr`-Kette) und in `tasks/task-63-*.md` der
AK8-Beleg (Byte-Vergleich alt gegen neu) sowie die Checkbox „Refactoring abgeschlossen“. Issue #87.

## Akzeptanzkriterien
<!-- Manuell (Nachzug, Scope aus Issue #87) -->
- [x] AK1 – GIVEN ein eigenes `TMPDIR`, WHEN der Check im Tabellen- oder Lock-Modus mit Exit 0, 1 oder 2 endet, THEN bleibt
  keine Datei im `TMPDIR` zurück (Regression).
- [x] AK2 – GIVEN ein `git ls-files`, das noch läuft, WHEN der Check `SIGTERM` bekommt, THEN endet er mit Exit ≠ 0 und im
  `TMPDIR` bleibt keine Datei zurück.
- [x] AK3 – GIVEN ein `mktemp`, das scheitert (`TMPDIR` existiert nicht bzw. nur das Arbeitsverzeichnis des Lock-Modus ist
  nicht anlegbar), WHEN der Check läuft, THEN Exit 2 mit Meldung auf stderr (fail-closed, kein „Fund“), und eine schon
  angelegte Temp-Datei ist wieder entfernt.
- [x] AK4 – Mutationsbeleg: jede der zwei Änderungen ist durch einen roten Test belegt (Kommandos und Ergebnis unten). Gegen
  `main` selbst ist nur AK3 rot: macOS-`mktemp` ohne Template übergeht `TMPDIR`, die Temp-Datei landete dort also gar nicht im
  Test-`TMPDIR` – deshalb Mutationen der neuen Fassung statt `main`.
- [x] AK5 – Verhalten sonst unverändert: Byte-Vergleich von Check, `--list factory` und `--list project` gegen `main` auf
  diesem Repo, Suite grün. Byte-Vergleich: ✓ (siehe unten); Factory-Suite im Container (`factory-suite-gate.sh`):
  3065 grün, 0 rot.
- [x] AK6 – `tasks/task-63-*.md`: AK8-Beleg nachgetragen, „Refactoring abgeschlossen“ mit Verweis auf #87 gesetzt.

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->
- Kein ADR-Trigger (lokale Härtung eines Skripts, kein neues Format).
- **Umsetzung:** eine Aufräum-Stelle `cleanup_temp` als EXIT-Trap, gesetzt vor dem ersten `mktemp`; sie ersetzt die
  `rm -f` je Ausgang und die bisherige EXIT-Trap in `lock_open_workspace`. Eigene Signal-Traps sind unnötig: bash führt die
  EXIT-Trap auch bei SIGTERM/SIGHUP/SIGINT aus (geprüft mit `/bin/bash` 3.2.57 auf macOS: `rc=143`, Trap lief). `make_temp`
  legt mit explizitem Template unter `${TMPDIR:-/tmp}` an und endet bei Fehler mit Exit 2. Review-Nitpicks aus
  `tasks/review-63.md`: Kommentar zur Temp-Datei klargestellt, Zeilenumbruch-Prüfung als `tr -cd '\n' | wc -c`.
- **Mutationsbeleg** (Runner führt die Blöcke #63 und #87 der Suite gegen ein Prüfverzeichnis aus, Grundlage wie
  `run63.sh` aus #63; Stand nach dem Review-Nachzug): neue Fassung `PASS=62 FAIL=0`; ohne `trap cleanup_temp EXIT` →
  9 rot (AK1 ×7, AK2, AK3 Arbeitsverzeichnis); ohne Template in `make_temp` → 4 rot (AK3, Pfadliste beide Modi);
  `WORK_DIR` per bloßem `mktemp -d` statt `make_temp` → 2 rot (AK3 Arbeitsverzeichnis: Exit 1 statt 2).
- **Byte-Vergleich gegen `main`** (`aab73dc`) auf diesem Worktree: ohne Parameter, `--list factory` (136 Zeilen),
  `--list project` (166 Zeilen) – je byte-gleich, Exit 0/0.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
<!-- Wird durch /review befüllt -->
- Review Iteration 1 (2026-12-04): **APPROVED** in allen drei Runden – 0 kritisch, 1 wichtig (AK3-Lock-Test traf den
  `WORK_DIR`-Pfad nicht), 8 Nitpicks; wichtig + 7 Nitpicks im selben Branch nachgezogen, 1 bewusst offen, 2 Out-of-Scope-Funde
  in `docs/factory/kleinfunde.md`. Details: `tasks/review-87.md`.
- Security-Review (2026-12-04): **PASSED** – 0 kritisch, 0 wichtig, 4 Hinweise (2 behoben: `|| true` in `cleanup_temp`,
  Kommentar auf SIGTERM eingeschränkt; 2 dokumentiert: Restfenster, `TMPDIR` mit `-`). Details: `tasks/security-87.md`.

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->
- 3 neue Lessons (2 × `testing.md`, 1 × `factory-workflow.md`, je mit Index-Zeile). Details: `tasks/codify-87.md`.

---
Branch: `improvement/87-ownership-check-trap-nachziehen`
Erstellt: 2026-12-04 08:07
