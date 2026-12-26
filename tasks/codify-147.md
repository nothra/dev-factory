## Codify-Report: Task 147

### Neue Regeln hinzugefügt
- `docs/factory/guidelines/bash-gotchas.md` §25: Gates sortieren und filtern byteweise (`LC_ALL=C`) – wegen: `sort -u` verschluckte Dubletten in UTF-8-Locales.
- `docs/factory/lessons/testing.md`: Filter-Fixture muss alle anderen Filter passieren – wegen: zweimal eine wirkungslose Unterordner-Fixture.
- `docs/factory/lessons/testing.md`: eingeengter Test, Zusagen mit anpassen – wegen: Doku versprach CI-Abdeckung, die es nicht mehr gab.

### Keine neue Regel
- ADR-Link-Check schlägt auf Beispiel- und Fixture-Pfade an (dreimal in dieser Task): Die Regel für Testcode steht schon
  in der Lesson aus Task #123, sie wurde nicht geladen bzw. nicht beachtet. Der pre-push-Hook hat jeden Fall gefangen.

### Empfehlung für nächste Features
- Vor `/implement` an Gates und Tests `lessons/testing.md` und `bash-gotchas.md` wirklich öffnen; in dieser Task
  geschah das nicht. Ein Teil der Review-Findings lag in Bereichen, die diese Dateien behandeln.
