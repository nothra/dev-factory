# Task 94: herkunftsblock-sichtbarkeit-entscheiden

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Der Herkunftsblock und der Fund-Text aus `create_factory_issue` sind im öffentlichen Factory-Repo sichtbar. Das wird
bewusst akzeptiert und dokumentiert, dazu kommt eine Regel zur neutralen Formulierung von Funden.

Spec: [`docs/specs/spec-94-herkunftsblock-sichtbarkeit-entscheiden.md`](../docs/specs/spec-94-herkunftsblock-sichtbarkeit-entscheiden.md)

## Akzeptanzkriterien
Wortlaut in der Spec.

- [x] AK94.1 · Sichtbarkeit benannt
- [x] AK94.2 · Bewusst akzeptiert
- [x] AK94.3 · Formulierungsregel
- [x] AK94.4 · Eine Stelle
- [x] AK94.5 · Hinweis vor der Einbindung
- [x] AK94.6 · ADR-Nachtrag
- [x] AK94.7 · Drift-Guard
- [x] AK94.8 · Verhalten unverändert
- [x] AK94.9 · Hinweis und Klausel in der Kurzanleitung
- [x] FS94.1 · Fund ohne Projektinhalt nicht verständlich

## Technische Notizen
- Reine Doku-Änderung plus Drift-Guard, kein Eingriff in `create-issue.sh` oder `content-guard.sh`.
- Vorbild für den Guard: Abschnitt „AK2.12" in `scripts/checks/tests/factory-lock-91-tests.sh`.
- ADR: Nachtrag 2026-12-27 in Factory-ADR-063 (E75, E76), kein neuer ADR. AK94.6 ist damit inhaltlich erfüllt.
- `git-workflow.md`: Regel im Abschnitt „Fund-Ablage: Factory oder Projekt" zwischen dem Aufruf-Beispiel und „Ergebnis von
  `create_factory_issue` auswerten" ergänzen (keine neue Überschrift mit dem Regelnamen, der Guard AK2.12 zählt sie).
- `INSTALL.md`: Hinweis unter „1. Voraussetzungen" → „Repo". Dort steht auch `gh repo create … --private` (Weg A).
- Drift-Guard: neue Datei `scripts/checks/tests/factory-lock-94-tests.sh` oder Ergänzung in `factory-lock-91-tests.sh`; vorher
  prüfen, wie `run-tests.sh` die Dateien einbindet und ob OWNERSHIP sie per Glob abdeckt. Mutationsprobe je Stelle (AK94.7).
- Umgesetzt als eigene Gruppe `factory-lock-94-tests.sh` (Glob in `run-tests.sh`, OWNERSHIP deckt `scripts/checks/tests/**`).
  Die Mutationsprobe entfernt je Stelle den ganzen Absatz und verlangt, dass **jede** Aussage als fehlend gemeldet wird;
  so fällt auch eine Aussage auf, die ein anderer Text im Abschnitt zufällig erfüllt.
- AK94.9 hat der Mensch nach dem Security-Review am 2026-12-27 ergänzt: Hinweis mit Zustimmungsklausel in `QUICKSTART.md`,
  `README.md` und `INSTALL.md`. Das Security-Review wurde dafür nachgeholt; Review und Test der Pipeline haben die Ergänzung nicht gesehen.

## Offene Fragen
Keine. Q1 und Q2 sind am 2026-12-27 entschieden (Spec → „Entscheidung").

## Review-Findings
<!-- Wird durch /review befüllt -->
Runde 1 (`tasks/review-94.md`), Stand nach `/implement` am 2026-12-27:
- Behoben: beide wichtigen Findings (Ablageort bei FS94.1 „Report bzw. Task-Datei", auch in der Spec; `INSTALL.md` nennt
  Learnings) und die Nitpicks zu Lessons in E76, `test_group_trap`, Absatz-Helfer, Aussagen und Neuumbruch in `INSTALL.md`.
- Nicht umgesetzt: gemeinsamer Helfer für `rule_section_94` und `fund_rule_flat_91`. Er würde die Tests zu #91 ändern, die
  nach AK94.8 ohne Anpassung grün bleiben sollen.

## Testunabhängigkeit
- Tests: Sub-Agent factory-test

## Refactoring
Kein neues Verhalten. Aus den Review-Nitpicks: Mutationsprobe zu AK94.4 hängt nicht mehr an der Array-Reihenfolge,
der Kommentar an `repeats_rule_94` nennt dessen Grenze, E43 und E45 in Factory-ADR-063 verweisen auf den Nachtrag.

## Codify-Notizen
Report in `tasks/codify-94.md`. Lesson zum Hinweis „vor" einem Schritt ergänzt; Folge-Issues #157 und #158.

## Abschluss-Notiz
PR-Shepherd 2026-12-27: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `feature/94-herkunftsblock-sichtbarkeit-entscheiden`
Erstellt: 2026-12-27 08:43
