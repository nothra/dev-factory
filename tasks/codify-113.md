## Codify-Report: Task 113

### Neue Regeln hinzugefügt
Keine.

### Keine Änderungen nötig
Review (APPROVED) und Security-Review (PASSED) hatten keine kritischen oder wichtigen Findings, nur Nitpicks und
einen Hinweis. Daraus folgt keine neue Lesson, Guideline oder Prüfung.

- Im Stand des Branches behoben: `usage()` heißt `usage_error()`, der optionale Schalter in `assert_created_113` ist
  weg, die Belege für die Mutante `ohne-hilfe` prüfen `Zeile Fehler:`.
- Der erste Pipeline-Lauf wurde abgebrochen (Commit `05f22ae`). Die Ursache wurde hier nicht untersucht.

### Kleinfunde (`docs/factory/kleinfunde.md`)
- Bestehender `echo -e`-Eintrag um die Branch-Typ-Meldung erweitert.
- Neu: Die Hilfe nennt die Optionen nicht.
- Neu: `mktemp -d` ohne Fehlerzweig in Testgruppen.

Nicht abgelegt: die Dopplung des Fixture-Aufbaus gegenüber `mk_start_work_fixture_431`. Der Helfer passt laut Review
nicht unverändert, und der Nutzen trägt keinen eigenen Eintrag.

### Empfehlung für nächste Features
Keine.
