# Task 60: Factory-Lessons aus nothra/tch-gastro-services#427 und #428 nachtragen (#60, #64)

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Sammel-Task für die Issues **#60** (Floor-Bump-Mutationsbeleg und Wegwerf-Artefakte, aus nothra/tch-gastro-services#428)
und **#64** (Factory-Lessons aus nothra/tch-gastro-services#427): sechs generische Learnings an ihrem kanonischen Ort
in `docs/factory/` nachtragen (`lessons/testing.md`, `lessons/build-tooling.md`, `lessons/factory-workflow.md`,
`guidelines/bash-gotchas.md`) samt Zeilen in `lessons/INDEX.md`. Ein Branch, ein PR (#77); der PR-Body schließt beide
Issues (`Closes #60`, `Closes #64`).

Spec: [`docs/specs/spec-60-lessons-nachtragen-427-428.md`](../docs/specs/spec-60-lessons-nachtragen-427-428.md)

## Akzeptanzkriterien
<!-- Von /requirements befüllt; Volltext in der Spec -->
**Aus #60**
- [ ] AK1 – L1 Floor-Bump-Mutationsbeleg als eigener Eintrag in `lessons/testing.md` (aus nothra/tch-gastro-services#447)
- [ ] AK2 – L2 Wegwerf-Artefakte: sechstes (nothra/tch-gastro-services#447) und siebtes (nothra/tch-gastro-services#444) Vorkommnis + verschärfte Regel in `lessons/build-tooling.md`, Factory-Zählung
- [ ] AK3 – `lessons/INDEX.md`: L1 als neue letzte Zeile der Gruppe `testing.md`, L2 in der Gruppe `build-tooling.md`

**Aus #64**
- [ ] AK4 – L3 Prozess-Substitution verschluckt den Exit-Code: neuer Abschnitt 21 in `guidelines/bash-gotchas.md` (vor der „Querregel")
- [ ] AK5 – L4 `factory-commit.sh` macht `git add -A`: Eintrag in `lessons/factory-workflow.md`
- [ ] AK6 – L5 Kleinfunde an Factory-Dateien bei Änderungsverbot: Report-Vermerk + Issue statt `kleinfunde.md`, Eintrag in `lessons/factory-workflow.md`
- [ ] AK7 – L6 Rezidiv Abwesenheits-Assertion braucht Anwesenheits-Vorbedingung: Nachtrag an bestehender Lesson in `lessons/testing.md`
- [ ] AK8 – `lessons/INDEX.md`: L4 und L5 je neue Zeile mit Trigger in der Gruppe `factory-workflow.md`; Anker-Zeile aus AK7 nennt das Rezidiv

**Gemeinsam**
- [ ] AK9 – Herkunft qualifiziert (`nothra/tch-gastro-services#<nr>`), keine Herkunftsbegriffe in neuen Texten
- [ ] AK10 – `scripts/checks/tests/run-tests.sh`, `scripts/project/tests/run-tests.sh`, `scripts/checks/pre-push.sh` grün
- [ ] AK11 – PR-Body von #77 enthält `Closes #60` und `Closes #64`

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->
- Kein ADR-Trigger: reine Doku-Nachträge in bestehende Dateien, keine neue Struktur, kein Verhalten.
- Keine Konvention für Sammel-Tasks gefunden (`start-work.sh`, `git-workflow.md`): Task-ID = erstes Issue (60),
  `Closes #64` von Hand im PR-Body ergänzt (bereits erledigt beim Anlegen).
- **Andockstellen:**
  - L2: Eintrag „Debug-/Lint-Artefakte nicht durch .gitignore gedeckt" in `lessons/build-tooling.md`; dort ist der
    letzte Nachtrag (Factory-Task #24) bereits das fünfte Vorkommnis → die beiden neuen sind das sechste und siebte
    (die Projekt-Kopie zählte parallel ab vier). Querverweis Content-Scan-Guard: `lessons/factory-workflow.md` →
    „Content-scannender Anti-Regressions-Guard in run-tests.sh ist blind für Tracked-Status".
  - L6 (AK7): Anker ist „Ein Feindcode-Test beweist nur etwas, wenn der feindliche Code nachweislich lief"
    (`lessons/testing.md`, aus Factory-Task #37) – gleiche Fehlerklasse (Test grün, weil das Geprüfte nie
    entstand/lief).
  - L3: `guidelines/bash-gotchas.md` endet mit Abschnitt 20 + „Querregel" → neuer Abschnitt 21 davor.
- Herkunft im Text immer qualifiziert; „X1" (Ursprungs-Task-Bezeichner) nicht übernehmen, sondern generisch
  „Task mit Änderungsverbot für Factory-Dateien".
- Keine neuen Tests nötig (keine Skripte/Gates geändert); abgesichert über die bestehenden Guards (Lessons-Index,
  Herkunftsbegriffe, `@import`-Deckel).

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->
- [x] Skill-Anpassung (`/review`, `/security-review`, `/codify`) zu L5 in dieser Task? → Nein, nur das Learning;
  Skill-Änderung bei Bedarf als eigenes Issue.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `docs/60-lessons-nachtragen-427-428`
Erstellt: 2026-11-29 08:18
