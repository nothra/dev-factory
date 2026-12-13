# Review: Task 123

Runde 1 von max. 3, drei Personas (Logik, Code-Qualität, Architektur). Alle Findings unten sind im Folgecommit behoben.

## Kritische Findings (müssen behoben werden)
- Keine.

## Wichtige Findings (sollten behoben werden)
- [x] scripts/checks/adr-number-collision-check.sh:26-29 – Gate übersah ADR-Dateinamen mit Nicht-ASCII-Zeichen (git quotet sie, `core.quotePath`); `040-a.md` + `040-prüfung.md` ergab Exit 0. Fix: `-c core.quotePath=false`, Test mit Umlaut.
- [x] scripts/checks/adr-number-collision-check.sh:31 – fail-open: scheiterndes `git ls-files` (kaputter Index) ergab „✓ 0 ADRs“, Exit 0. Fix: Exit 2, Test mit kaputtem Index.
- [x] CHANGELOG.md – Eintrag fehlte; Repo-Konvention ist `## Unreleased` im Feature-PR (#124, #109, #108, #103). Mit „Für Konsumenten zu tun“ (Verweise ADR-040 → 069) ergänzt; falsche Task-Notiz korrigiert.
- [x] scripts/checks/tests/run-tests.sh:8487 – Testblock stand mitten im #426-Block und hing an `ADR_DIR_426`. Hinter den #426-Block verschoben, eigene Variable `ADR_FIXTURE_DIR_123`.

## Nitpicks (optional)
- [x] run-tests.sh – Verdrahtungstest prüfte nur den Pfad-String; prüft jetzt Aufruf und `FAILED=1`.
- [x] run-tests.sh – Exit-2-Test nutzte ein nicht existierendes Verzeichnis; jetzt existierendes Verzeichnis ohne git-Repo.
- [x] run-tests.sh – Test für drei ADRs mit gleicher Nummer ergänzt; ungenutztes `out_123` entfernt.
- [x] adr-number-collision-check.sh – überflüssiges `grep -E '^[0-9]{3}$'` entfernt.
- [x] pre-push.sh – Ankündigungszeile ergänzt, Rot-Meldung neutral (deckt Exit 2), Nummer „6a2“.
- [x] docs/factory/adr/README.md – Abschnitt „Numbering“ nennt die Ausnahme 040.
- [ ] ADR-063 Q3: Klammerhinweis zur aufgelösten 040 – bewusst nicht, historischer Entscheidungstext.

## Positives
- Umnummerierte ADR gut begründet (wenigste Verweise, Fixture unangetastet); Verweisprüfung über das ganze Repo ergab keine falsch zugeordneten ADR-040/069.
- Gate klein, lesbar, fail-closed, Meldung nennt Nummer, Dateien und Abhilfe; Tests prüfen Verhalten inkl. Lauf gegen den echten Baum.
- OWNERSHIP-Zeile, qualifizierte Referenzen, Konsumenten-Neutralität der Suite und Hinweis auf die alte Nummer in ADR-069 stimmen.

## Empfehlung
APPROVED
