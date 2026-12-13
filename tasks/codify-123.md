## Codify-Report: Task 123

### Neue Regeln hinzugefügt
- `docs/factory/lessons/testing.md` + Zeile in `lessons/INDEX.md` (Gruppe Testing) – „Neues Gate über getrackte Pfade: `-z` und Test-Fixtures ohne literale Doku-Pfade“ – wegen: das Gate las Pfade erst ohne, dann mit `core.quotePath=false` (Review-Runde 1), obwohl eine Lesson (Task #63) `ls-files -z` verlangt; ein Test mit vollem `docs/factory/adr/…`-Literal färbte über `adr-links-check` einen fremden Test rot; ein Testblock mitten im Nachbarblock hing an dessen Fixture-Variable.
- Im Code umgesetzt (kein Doku-Eintrag nötig): Gate liest per `ls-files -z`, Zeilenumbruch im Pfad und scheiternder git-Aufruf → Exit 2; Tests für Umlaut, `"`, Zeilenumbruch, kaputten Index.

### Keine Änderungen nötig
- CHANGELOG-Pflicht unter `## Unreleased`: steht bereits als Lesson (Task #70, `INDEX.md` Zeile „CHANGELOG-Eintrag unter `## Unreleased` im selben PR“); die Task-Notiz „erst im Release-PR“ aus der Anlage war falsch und wurde im Review gefunden. Kein neuer Eintrag – die vorhandene Lesson trägt, sie wurde nur nicht geladen.
- Auflösung der Dublette selbst (Umnummerierung): einmalig, steht in ADR-069 und README.

### Empfehlung für nächste Features
- Beim Anlegen einer Task mit ausgelieferter Datei die Lesson-Liste „Laden bei `/implement`“ vor der Task-Datei prüfen (CHANGELOG, Pfad-Lesen), dann entfällt die Review-Runde für diese Klasse.
- Konsumenten: Beim Update auf die Version mit diesem Fix eigene `Factory-ADR-040`-Verweise, die den Issue-Seam meinen, auf 069 umstellen (steht im CHANGELOG).
