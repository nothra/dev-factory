# Task 113: start-work-help-und-flag-argumente

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
`start-work.sh` gibt bei `--help`/`-h` an jeder Argument-Position nur die Hilfe aus (Exit 0) und lehnt eine mit `-`
beginnende Beschreibung in beiden Modi ab (Exit 1). In beiden Fällen wird nichts angelegt.

Spec: `docs/specs/spec-113-start-work-help-und-flag-argumente.md`

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] AK1 – GIVEN ein Repo WHEN `start-work.sh --help` oder `start-work.sh -h` aufgerufen wird THEN steht die Hilfe mit
  beiden Aufrufformen und den erlaubten Branch-Typen auf stdout, ohne die Zeile „Fehler:", der Exit-Code ist 0 und es
  wird nichts angelegt.
- [x] AK2 – GIVEN ein Repo WHEN `--help` oder `-h` als eigenes Argument an einer späteren Position steht
  (`113 --help`, `demo --help`, `113 demo fix -h`) THEN gilt dasselbe Ergebnis wie in AK1.
- [x] AK3 – GIVEN ein Aufruf, der zusätzlich einen anderen Argumentfehler enthält (`--labels unbekannt --help`,
  `--labels --help`, `demo ungueltiger-typ --help`) WHEN er ausgeführt wird THEN hat die Hilfe Vorrang: Ergebnis
  wie in AK1.
- [x] AK4 – GIVEN eine Umgebung ohne `gh` und ohne `yq` im `PATH` WHEN `start-work.sh --help` aufgerufen wird THEN gilt
  dasselbe Ergebnis wie in AK1.
- [x] AK5 – GIVEN ein Repo WHEN im Beschreibungs-Modus das erste Argument mit `-` beginnt und weder `--help` noch `-h`
  ist (`--force`, `-x`, `-`, `--`) THEN nennt die Ausgabe das abgelehnte Argument als ungültige Beschreibung und die
  Aufrufformen, der Exit-Code ist 1 und es wird nichts angelegt.
- [x] AK6 – GIVEN ein bestehendes Issue WHEN im ID-Modus die Beschreibung mit `-` beginnt (`113 --force`) THEN gilt
  dasselbe Ergebnis wie in AK5.
- [x] AK7 – GIVEN eine Beschreibung, die einen Bindestrich oder `--help` nur im Inneren trägt (`user-login`,
  `"start-work --help behandeln"`) WHEN `start-work.sh` damit aufgerufen wird THEN läuft es wie bisher durch (Exit 0,
  Worktree und Task-Datei angelegt).
- [x] AK8 – GIVEN gültige Aufrufe mit `--labels a,b` bzw. `--labels=a,b` vor oder nach den Positionsargumenten WHEN sie
  ausgeführt werden THEN bleiben Verhalten und Exit-Code unverändert.
- [x] AK9 – GIVEN eine Kopie des Skripts, in der die Hilfe-Erkennung bzw. die Bindestrich-Prüfung entfernt ist WHEN die
  zugehörigen Tests gegen sie laufen THEN schlagen sie fehl (Mutationsbeleg), ohne ein echtes Issue anzulegen.

## Technische Notizen
- Kein ADR nötig (Begründung in der Spec).
- Betroffen: `scripts/start-work.sh` (Abschnitt „Argumente & Modus"), Tests in `scripts/checks/tests/run-tests.sh`.
- `usage()` gibt heute immer „Fehler:" aus und endet mit Exit 1; die `--labels`-Schleife und
  `validate_aspect_labels` laufen vor der Positions-Auswertung (relevant für AK3).
- `usage()` gibt die Meldung per `echo -e` aus – Backslash-Folgen im Argument würden interpretiert (Fehlerszenario 2).
- **Umsetzung (2027-01-01):** Die Punkte oben beschreiben den Stand davor. Die Hilfe-Erkennung läuft jetzt als eigene
  Schleife vor `--labels`; `usage_error()` (bis zum Refactoring `usage()`) gibt die Meldung per `printf %s` wörtlich aus.
- Tests als eigene Gruppe `scripts/checks/tests/factory-lock-113-tests.sh` (59 Assertions, die Suite nimmt sie per Glob
  auf) statt direkt in `run-tests.sh`. Der Rot-Beleg sind die beiden Mutanten aus AK9.
- `--labels --help` zeigt die Hilfe (AK3). `--help` ist damit auch als Label-Wert nicht möglich; die Config kennt kein
  solches Label.

## Offene Fragen
Keine – beide Fragen sind entschieden (Spec → „Offene Fragen").

## Review-Findings
<!-- Wird durch /review befüllt -->

## Refactoring
- `usage()` heißt jetzt `usage_error()`: Die Funktion meldet einen Fehler und endet mit Exit 1, die reine Hilfe ist
  `print_help`. Kommentare, Testnamen und der Eintrag in `kleinfunde.md` sind nachgezogen.
- Testgruppe #113: Die `gh`-Prüfung ist eine eigene Assertion (`assert_gh_received_113`) statt eines optionalen
  Parameters von `assert_created_113`.
- Nicht geändert, weil es Verhalten ändern würde: `echo -e` in der Branch-Typ-Meldung und die Optionen in `print_help`
  (beide Nitpicks in `tasks/review-113.md`).

## Testunabhängigkeit
- Tests: Sub-Agent factory-test

## Codify-Notizen
Keine neue Regel oder Lesson; offene Nitpicks als Kleinfunde abgelegt. Report: `tasks/codify-113.md`.

## Abschluss-Notizen
PR-Shepherd 2027-01-01: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `fix/113-start-work-help-und-flag-argumente`
Erstellt: 2026-12-31 17:23
