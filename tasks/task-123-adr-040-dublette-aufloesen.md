# Task 123: adr-040-dublette-aufloesen

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Unter `docs/factory/adr/` war die Nummer 040 doppelt vergeben (Idempotenter Issue-Seam und
Endzustands-Verifikation). Die Dublette wird aufgelöst, und ein Gate verhindert neue doppelte Nummern.
Herkunft: nothra/tch-gastro-services#321 / nothra/tch-gastro-services#429 (E2).

## Akzeptanzkriterien
- [x] AK1: GIVEN `docs/factory/adr/` WHEN die Dateien aufgelistet werden THEN trägt jede Nummer genau eine ADR;
  der Idempotente Issue-Seam ist ADR-069, die Endzustands-Verifikation bleibt ADR-040.
- [x] AK2: GIVEN ein Verweis `ADR-040`/`ADR-069` in einer übernommenen Datei WHEN man ihm folgt THEN zeigt er auf die
  inhaltlich gemeinte ADR (Issue-Seam-Verweise umgestellt, Endzustands- und Coverage-Verweise bleiben 040).
- [x] AK3: GIVEN zwei getrackte ADRs mit gleicher Nummer WHEN `adr-number-collision-check.sh` läuft THEN Exit 1 mit
  Nummer und beiden Dateinamen; eindeutige Nummern → Exit 0; kein git-Repo → Exit 2 (fail-closed).
- [x] AK4: GIVEN ein Push WHEN pre-push läuft THEN blockiert eine doppelte Nummer; in CI prüft die Self-Test-Suite
  dasselbe am echten Baum.
- [x] AK5: Das ADR-README nennt die Regel samt Gate; die umnummerierte ADR trägt einen Hinweis auf ihre alte Nummer.

## Technische Notizen
- Welche ADR umnummeriert wird: die Issue-Seam-ADR, weil auf die Endzustands-ADR die meisten Verweise zeigen –
  darunter die unveränderliche Fixture `lessons-split-426.tsv` (Coverage-Regel aus dem #212-Fix, gleicher PR wie
  die Endzustands-ADR). Neue Nummer 069 = nächste freie; Lücken (044, 046 …) sind historische Nummern der
  gemeinsamen Folge und werden nicht wiederverwendet.
- Gate prüft nur getrackte Dateien (ungetrackter Entwurf blockiert nicht); Verzeichnis nur `docs/factory/adr/`
  (Projekt-ADRs `docs/adr/` löst jede Seite selbst, Factory-ADR-063 D8).
- Konsumenten: Der neue Stand kommt per Release + Update-PR; dort zeigen eigene `Factory-ADR-040`-Verweise auf den
  Issue-Seam ggf. noch auf 040 und sind beim Update auf 069 umzustellen.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
Runde 1 (3 Personas: Logik, Code-Qualität, Architektur) – Empfehlung NEEDS_REWORK, danach behoben; Details: `tasks/review-123.md`.
- Wichtig, behoben: Gate übersah Nicht-ASCII-Dateinamen (`core.quotePath`) → `-c core.quotePath=false` + Test.
- Wichtig, behoben: Gate war fail-open bei scheiterndem `git ls-files` (kaputter Index) → Exit 2 + Test.
- Wichtig, behoben: CHANGELOG-Eintrag fehlte (Repo-Konvention: Feature-PRs tragen sich unter `## Unreleased` ein; die
  Technische Notiz „erst im Release-PR“ war falsch) → Abschnitt samt „Für Konsumenten zu tun“ ergänzt.
- Wichtig, behoben: Testblock stand mitten im #426-Block und nutzte dessen Variable `ADR_DIR_426` → hinter den
  #426-Block verschoben, eigene Fixture-Variable.
- Nitpicks, behoben: Verdrahtungstest prüft `FAILED=1`; Exit-2-Test mit echtem Verzeichnis ohne git; Test für drei
  Dateien gleicher Nummer; überflüssiges `grep` entfernt; pre-push mit Ankündigungszeile, neutraler Rot-Meldung und
  Nummer „6a2“; README „Numbering“ nennt die Ausnahme 040.
- Nitpick, bewusst offen: Klammerhinweis in ADR-063 Q3 zur aufgelösten 040 (historischer Entscheidungstext bleibt unverändert).

## Refactoring
Clean-Code-Pass über den Diff: Gate-Skript (eine Funktion `list_numbered_adrs`, Hauptteil ~15 Zeilen, keine Magic Strings
außer dem einmaligen `ADR_DIR`), Check 6a2 in `pre-push.sh` (gleiche Form wie Nachbar-Checks), Testblock (eigene
Fixture-Variable, keine Fremdkopplung, nach Review-Runde 1). Kein weiterer Bedarf – keine Änderung, kein neues Verhalten.

## Codify-Notizen
Details: `tasks/codify-123.md`.
- Neue Lesson (testing.md, INDEX): Gate über getrackte Pfade mit `ls-files -z` + fail-closed bei Zeilenumbruch von Anfang an;
  Fixture-Pfade im Testcode nicht als volles `docs/…/NNN-x.md`-Literal (`adr-links-check` scannt `run-tests.sh`); neuer Testblock
  hinter den Nachbarblock mit eigener Fixture-Variable.
- CHANGELOG-Pflicht und Pfad-Lesson existierten bereits (Task #70, #63) – nicht geladen, deshalb in Review-Runde 1 gefunden.

---
Branch: `fix/123-adr-040-dublette-aufloesen`
Erstellt: 2026-12-13 15:56

PR-Shepherd 2026-12-13: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.
