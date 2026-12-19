# Task 122: interrupt-sentinel-gitignoren

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Das transiente Interrupt-Sentinel `tasks/INTERRUPT-<id>.md` in den Factory-Anteil der `.gitignore`
(`docs/factory/gitignore.factory`) aufnehmen, damit breites Staging es nicht in Task-PRs trägt.
Spec: [`docs/specs/spec-122-interrupt-sentinel-gitignoren.md`](../docs/specs/spec-122-interrupt-sentinel-gitignoren.md).
Push-Gate gegen getrackte Sentinels ist verworfen (Entscheidung Entwickler 2026-12-19), kein Folge-Issue.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] AK1 – Factory-Anteil `docs/factory/gitignore.factory` ignoriert `tasks/INTERRUPT-<id>.md`
- [x] AK2 – zusammengesetzte `.gitignore` ignoriert es ebenfalls, `factory-sync.sh --compose --check` ohne Drift
- [x] AK3 – `tasks/interrupt-log.jsonl`, Task-Dateien und `tasks/interrupt-<id>.md` bleiben nicht ignoriert
- [x] AK4 – Kommentar grenzt Sentinel (transient) vom getrackten `interrupt-log.jsonl` ab
- [x] AK5 – breites Staging (`git add -A`) nimmt ein vorhandenes Sentinel nicht in den Index
- [x] AK6 – bestehende Tests zu `raise-interrupt.sh`, `interrupt-check.sh`, Pre-flight `run-pipeline.sh` bleiben grün
- [x] AK7 – CHANGELOG „Unreleased" mit Eintrag zu #122 und Konsumenten-Hinweis `git rm --cached`

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->
Kein ADR-Trigger: reine Ignore-Regel im bestehenden Fragment-Mechanismus (Factory-ADR-063 Q2).

- Tests: Fragment (AK1, AK3–AK5) in der ausgelieferten Suite (Block `#122` vor dem Sammel-Schritt der Testgruppen),
  zusammengesetzte `.gitignore` (AK2, AK3) in der Projekt-Suite neben `#431 AK-E2`. Die Drift-Freiheit deckt der
  bestehende `--compose --check`-Test (`#23 AK-28b`) ab.
- `core.ignorecase false` in den Test-Repos: `git init` setzt auf macOS `core.ignorecase=true`, dann träfe
  `tasks/INTERRUPT-*.md` auch `tasks/interrupt-122.md`. Ohne diese Einstellung wäre AK3 im macOS-Job rot. Auf einem
  case-insensitiven Dateisystem sind beide Namen ohnehin dieselbe Datei.

Blocker 2026-12-19 (erledigt 2026-12-19): `bash scripts/factory-sync.sh --compose` nachgeholt, `--compose --check`
ohne Drift. Ausgelieferte Suite 3785 grün / 0 rot (Host-Lauf), Projekt-Suite 532 grün / 0 rot.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->
Keine.

## Review-Findings
<!-- Wird durch /review befüllt -->
Runde 2 (2026-12-19): NEEDS_REWORK. Kein kritisches Finding. Ein wichtiges: unqualifiziertes `#122` im ausgelieferten
`gitignore.factory`, richtig wäre `Factory-Issue #122` (danach `--compose`). Details: [`review-122.md`](review-122.md).
Behoben 2026-12-19: Fragment-Kommentar auf `Factory-Issue #122` qualifiziert, `--compose` nachgezogen (`--check` ohne
Drift). Den Nitpick (Kommentarkopf des Testblocks) gleich mit angeglichen. Kein neuer Test, weil nur ein Kommentar
geändert wurde. Ausgelieferte Suite 3785 grün / 0 rot (Container über `factory-suite-gate.sh`), Projekt-Suite 532 grün / 0 rot.
Runde 3 (2026-12-19): APPROVED. Keine kritischen und keine wichtigen Findings. Offen ist nur ein Nitpick, der zur
Kenntnis genommen wird (Spec-Checkboxen).

## Refactoring-Notizen
Refactoring-Pass 2026-12-19: keine Änderung nötig. Der Diff ist eine Ignore-Regel mit Kommentar plus zwei kurze
Testblöcke ohne Duplikat innerhalb einer Suite. Die Ähnlichkeit der beiden Blöcke (Fragment in der ausgelieferten Suite,
zusammengesetzte `.gitignore` in der Projekt-Suite) bleibt bewusst, weil ein gemeinsamer Helfer die Konsumenten-Neutralität
der ausgelieferten Suite (Factory-ADR-064 D6) aufweichen würde. Kein neues Verhalten, Tests unverändert grün.

## Codify-Notizen
Codify 2026-12-19: eine Lesson (Ignore-Muster + `core.ignorecase`, `build-tooling.md`). Report: [`codify-122.md`](codify-122.md).

## PR-Shepherd-Notizen
PR-Shepherd 2026-12-19: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `fix/122-interrupt-sentinel-gitignoren`
Erstellt: 2026-12-19 09:38
