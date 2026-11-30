# Task 72: operating-branch-protection-adr-029

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt (PR #78)

## Beschreibung
Den Anhang „Branch-Protection richtig einordnen" in `docs/factory/OPERATING.md` an Factory-ADR-029 und §0.7 angleichen:
Ruleset `protect-main` ist Voraussetzung (einzige fail-closed Durchsetzung, Required Check `factory-integrity` im
Konsumenten), nicht optionale Hygiene; projektspezifische Deploy-Gate-Aussagen raus. Plus Content-Guard in der
ausgelieferten Suite. Spec: `docs/specs/spec-72-operating-branch-protection-adr-029.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt – Volltext in der Spec -->
- [x] AK1 – Anhang stuft `protect-main` als Voraussetzung/einzige fail-closed Durchsetzung ein, pre-push-Hook umgehbar, Verweis Factory-ADR-029
- [x] AK2 – Keine eigene Check-Liste/kein Ruleset-JSON im Anhang, nur Verweis auf Factory-ADR-029
- [x] AK3 – `factory-integrity` als Required Check im Konsumenten, Verweis auf §0.7
- [x] AK4 – Keine projektspezifischen Deploy-Gate-Aussagen; Deploy-Gate höchstens generisch, Verweis `docs/project/betrieb.md`
- [x] AK5 – „optional", „Priorität: niedrig", „Komfort obendrauf", „kein Produktions-Sicherheitsthema" entfernt
- [x] AK6 – Überschrift/Anker des Anhangs unverändert, Inhaltsverzeichnis-Link gültig
- [x] AK7 – Guard „#72" in `scripts/checks/tests/run-tests.sh` (Anwesenheits-Vorbedingung, Mutationsbeleg: rot vor Textänderung)
- [x] AK8 – C1-Guard grün, keine Herkunftsbegriffe im neuen Anhang
- [x] AK9 – Factory-Suite, Projekt-Suite und `pre-push.sh` grün
- [x] AK10 – PR #78 enthält `Closes #72`

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->
- **ADR-Trigger-Check:** keine Kategorie trifft zu (reine Doku-Angleichung an das bestehende Factory-ADR-029, kein neues ADR).
- **Mutationsbeleg (AK7):** Guard „#72" gegen den alten Anhang gelaufen (volle Suite, vor der Textänderung):
  `2859 grün, 18 rot`. Nach Review-Runde 1 (`'int-'` gestrichen, `'prd'` → `'prd-'`) sind es 17 rote Assertions
  (9 positive Anker AK1/AK3/AK4, 8 Abwesenheiten AK4/AK5). Grün blieben nur Vorbedingung, Fehlerszenario und die zwei
  schon vorher erfüllten AK2-Abwesenheiten (kein Code-Block, kein `issue-sync`). Stand jetzt: Suite `2876 grün, 0 rot`.
- **Guard-Aufbau:** Ausschnitt per `awk` von der Anhang-Überschrift bis zur nächsten `## `-Überschrift; Vorbedingung
  „Ausschnitt nicht leer" plus Fehlerszenario (umbenannte Überschrift → leerer Ausschnitt). Abwesenheiten laufen auf dem
  kleingeschriebenen Ausschnitt, damit „Optional"/„E2E" in jeder Schreibweise fallen.
- **C1:** der Abwesenheits-Anker auf das alte Issue steht qualifiziert (`nothra/tch-gastro-services#38`) – unqualifiziert
  hätte der C1-Guard der Projekt-Suite ihn als Herkunftsbegriff an unerlaubter Stelle gemeldet.
- **AK6:** Überschrift unverändert; Inhaltsverzeichnis-Zeile 32 zeigt weiter auf `#anhang-branch-protection-richtig-einordnen`.
- **Hinweis Laufzeit:** die volle Factory-Suite braucht hier über 10 Minuten (Testgruppe `factory-lock-66-tests` allein ~17 min).

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->
- [x] Neu fassen statt streichen, Guard in der ausgelieferten Suite, Branch-Typ `feature/` bleibt – Begründung in der Spec.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Refactoring-Notizen
- Kein Code-Refactoring nötig: Guard „#72" und der OPERATING-Anhang sind klein, benannt und folgen dem Suite-Muster
  (Ausschnitt-Funktion, Schleife statt Wiederholung, Kommentar erklärt das Warum). Kein Verhalten geändert.
- Review-Nitpick behoben: Mutationsbeleg in den Technischen Notizen auf den Stand nach Runde 1 (17 rote Assertions) gezogen.

## Codify-Notizen
- Neue Lesson in `docs/factory/lessons/testing.md`: Fehlerszenario-Test mit `-s <(…)` kann nie rot werden. Details: `tasks/codify-72.md`.

## PR-Shepherd
- PR-Shepherd 2026-11-30: Merge freigegeben – alle Gates grün (ohne menschliches GitHub-Approval, Auto-Merge nach grüner CI).

---
Branch: `feature/72-operating-branch-protection-adr-029`
Erstellt: 2026-11-29 18:26
