# Spec: Stage-3-Regel in allen Pipeline-Skills – Interrupt statt Rückfrage

## Kontext

Im nicht-interaktiven Pipeline-Lauf (`FACTORY_STAGE=3`, `run-pipeline.sh`) ist kein Mensch da, der eine
Rückfrage beantwortet. Stellt ein Skill trotzdem eine, endet der Schritt mit Exit 0 und die Pipeline meldet
ihn als abgeschlossen – der offene Punkt geht still verloren.

Belegt im Pipeline-Lauf zu #55 (2026-12-02): `/test` listete drei Akzeptanzkriterien korrekt als offen,
endete mit einer Rückfrage („Soll ich … abhaken?") und die Pipeline lief zu `/refactor` weiter.

Die Regel „unter `FACTORY_STAGE=3` nie rückfragen, Blocker über `scripts/raise-interrupt.sh` eskalieren"
steht heute allgemein nur in `.claude/commands/pr-shepherd.md` (Vorfall nothra/tch-gastro-services#212);
`.claude/commands/implement.md` trägt sie nur für den Sonderfall ADR-Trigger. In `review.md`, `test.md`,
`refactor.md`, `security-review.md` und `codify.md` fehlt sie ganz.

## Scope

**Inbegriffen:**
- Allgemeine Stage-3-Regel (keine Rückfrage/Freigabe-Frage, stattdessen `scripts/raise-interrupt.sh`)
  in **jedem** Skill, den `run-pipeline.sh` aufruft: `implement`, `review`, `test`, `refactor`,
  `security-review`, `codify`, `pr-shepherd` (Entscheidung Entwickler 2026-12-03: alle sieben, nicht nur
  `test`/`review` wie im Issue-AK1).
- Ein Guard-Test, der für jeden von `run-pipeline.sh` aufgerufenen Skill prüft, dass dessen Command-Datei
  die Regel trägt – mit Mutationsbeleg.

**Nicht inbegriffen:**
- Änderungen an `run-pipeline.sh`, `raise-interrupt.sh` oder `interrupt-check.sh` (der Stopp-Mechanismus
  existiert und funktioniert, ADR-004).
- Erkennung von Rückfragen in der Agenten-Ausgabe durch die Pipeline (Heuristik auf Freitext).
- Skills, die `run-pipeline.sh` nicht aufruft (`requirements`, `architecture`, `bug-fix`, `pipeline`,
  `post-merge-verify`, `daily-metrics`, `release-notes`, `setup-project`, `configure-factory`) – Phase 1
  ist immer interaktiv.
- Das Gate gegen offene Checkboxen vor dem Merge (#76, bereits gemergt).

## Akzeptanzkriterien

- [ ] AK1 – GIVEN die Command-Dateien `review.md`, `test.md`, `refactor.md`, `security-review.md`,
  `codify.md` WHEN man sie liest THEN enthält jede die allgemeine Stage-3-Regel: unter `FACTORY_STAGE=3`
  keine Rückfrage an den Menschen, ein nicht autonom auflösbarer Punkt wird über
  `scripts/raise-interrupt.sh` eskaliert und der Schritt endet ohne den betroffenen Teil.
- [ ] AK2 – GIVEN `implement.md` WHEN man sie liest THEN gilt die Stage-3-Regel allgemein für jeden nicht
  autonom auflösbaren Punkt, nicht nur für den ADR-Trigger; der bestehende ADR-Sonderfall bleibt erhalten.
- [ ] AK3 – GIVEN `pr-shepherd.md` WHEN der Guard läuft THEN erkennt er die bestehende Regel ohne
  inhaltliche Abschwächung der Datei.
- [ ] AK4 – GIVEN die Liste der Skills, die `run-pipeline.sh` per `run_skill` aufruft WHEN der Guard-Test
  läuft THEN prüft er für jeden dieser Skills die Command-Datei auf die Regel; die Skill-Liste wird aus
  `run-pipeline.sh` gewonnen, nicht hart kodiert, sodass ein neu aufgerufener Skill ohne Regel den Guard rot
  macht.
- [ ] AK5 – GIVEN eine Kopie der Command-Dateien, in der die Regel aus genau einem Skill entfernt wurde WHEN
  der Guard läuft THEN schlägt er fehl und nennt den betroffenen Skill (Mutationsbeleg); mit Regel ist er
  grün.
- [ ] AK6 – GIVEN der Guard WHEN er die Skill-Liste aus `run-pipeline.sh` nicht ermitteln kann (leere
  Liste) THEN schlägt er fehl statt grün durchzulaufen (fail-closed).
- [ ] AK7 – GIVEN die Regel in einem Skill WHEN man ihre Begründung liest THEN nennt sie den Grund (stiller
  Exit 0 bei unbeantworteter Rückfrage) mit Verweis auf ADR-004 und einen der Vorfälle (#81 bzw.
  nothra/tch-gastro-services#212).

## Fehlerszenarien

- [ ] Skill-Liste leer (Muster in `run-pipeline.sh` geändert) → Guard rot, nicht grün (AK6).
- [ ] Command-Datei eines aufgerufenen Skills fehlt → Guard rot mit Skill-Namen.
- [ ] Regel nur im interaktiven Teil formuliert (z. B. „frage nach") ohne Stage-3-Ausnahme → Guard rot.

## Offene Fragen

- [x] Welche Skills? → alle sieben von `run-pipeline.sh` aufgerufenen (Entwickler, 2026-12-03).
- [x] Gehört der Guard in die ausgelieferte Suite (`scripts/checks/tests/run-tests.sh`) oder die
  Projekt-Suite? → ausgeliefert: er prüft nur ausgelieferte Dateien (`.claude/commands/`, `run-pipeline.sh`)
  und setzt nichts Projektspezifisches voraus (Factory-ADR-064 D6). Konkrete Form klärt `/implement`.
