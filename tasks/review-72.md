# Review: Task 72

Runde 2 (Review↔Implement-Iteration 2 von max. 3). Geprüft: `git diff origin/main...HEAD` plus der noch
**uncommittete** Fix in `scripts/checks/tests/run-tests.sh` (Working Tree). Diff: `docs/factory/OPERATING.md` (Anhang
neu gefasst), `scripts/checks/tests/run-tests.sh` (Guard „#72"), Spec und Task-Datei. Runden: Logik → Code-Qualität →
Architektur/Projektregeln.

**Status der Findings aus Runde 1:**
- Wichtig „Fehlerszenario wirkungslos (`-s <(…)`)" → **behoben**: der Ausschnitt wird in `$TMP_72/renamed-cut.md`
  geschrieben und mit `[ ! -s … ]` auf der Datei geprüft, analog zur Vorbedingung; Kommentar nennt den Grund.
  Statische Gegenprobe: wird das awk-Muster auf `/^## Anhang: Branch-Protection/` gelockert, trifft es die Fixture-Zeile
  `## Anhang: Branch-Protection umbenannt` → Ausschnitt nicht leer → Assertion rot. Der Test kann also rot werden.
- Nitpick „`'int-'`/`'prd'` zu breit" → **behoben**: `'int-'` entfällt (INT-E2E fängt weiter `'e2e'`), `'prd'` →
  `'prd-'` (fängt weiter „PRD-Migration").

## Kritische Findings (müssen behoben werden)

_keine_

## Wichtige Findings (sollten behoben werden)

_keine_

## Nitpicks (optional)

- [ ] [tasks/task-72-operating-branch-protection-adr-029.md:35] Der Mutationsbeleg nennt noch den Stand vor dem
  Review-Fix: „18 rot … 9 Abwesenheiten". Nach dem Streichen von `'int-'` sind es gegen den alten Anhang **8**
  rote Abwesenheiten (production, e2e, prd-, nothra/tch-gastro-services#38, optional, priorität: niedrig,
  komfort obendrauf, kein produktions-sicherheitsthema), also **17** rote Assertions. Zahl anpassen oder einen
  Satz „nach Review-Runde 1: `'int-'` gestrichen, `'prd'`→`'prd-'`" ergänzen.
- [ ] [scripts/checks/tests/run-tests.sh] Den Fix vor dem Commit einmal mit der vollen Suite bzw. dem
  `pre-push.sh`-Gate laufen lassen (AK9). In dieser Review-Session ließ sich der Block nicht ausführen, weil jede
  Skript-Ausführung eine Freigabe braucht. Die Bewertung oben ist statisch.

## Positives

- Der Fix ist minimal und folgt dem Muster der Vorbedingung direkt darüber (Datei statt Prozess-Substitution). Der
  Kommentar hält das Linux-Verhalten (`st_size` einer Pipe = 0) fest und verhindert so einen Rückfall.
- Anhang trifft alle Kernaussagen der Spec knapp und korrekt: „Voraussetzung", „fail-closed", „auch für Admins, ohne
  Bypass-Actors", pre-push-Hook „umgehbar (`--no-verify`, zweiter Clone)" – deckungsgleich mit Factory-ADR-029.
- Keine Kopie der Ruleset-Definition (AK2): nur Stichworte + Verweis auf Factory-ADR-029, kein JSON, keine Check-Liste.
- §0.7-Anker stimmt mit der Überschrift überein (AK3); Überschrift und Inhaltsverzeichnis-Link Z. 32 unverändert (AK6).
- Projektspezifisches (Production-Branch, INT-E2E, PRD-Migration, nothra/tch-gastro-services#38) restlos entfernt,
  Deploy-Gate nur generisch mit Verweis auf `docs/project/betrieb.md` (AK4) – entspricht der Projektregel „keine
  projektspezifischen Begriffe".
- Guard folgt dem etablierten Muster: Ausschnitt statt Ganzdatei, `flat_286` für Mehrwort-Anker, `assert_absent` über
  Here-String, Abwesenheit kleingeschrieben, Anwesenheits-Vorbedingung vor den Abwesenheiten (AK7).
- Guard in der ausgelieferten Suite richtig platziert: setzt nur `OPERATING.md` (Seite `factory`) voraus.
- Ownership: Spec und Task-Datei fallen unter `docs/specs/**` bzw. `tasks/**`, keine neue Zeile nötig.
  Out-of-Scope-Funde: keine.

## Empfehlung
APPROVED
