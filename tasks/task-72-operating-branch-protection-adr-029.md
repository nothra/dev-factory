# Task 72: operating-branch-protection-adr-029

## Status
- [x] In Bearbeitung
- [ ] Review bestanden
- [x] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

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
  `2859 grün, 18 rot` – alle 18 roten Assertions aus „#72" (9 positive Anker AK1/AK3/AK4, 9 Abwesenheiten
  AK4/AK5; nach Review-Runde 1 ist `'int-'` gestrichen und `'prd'` → `'prd-'` enger gefasst, also 17 rote Assertions
  mit 8 Abwesenheiten – Stand jetzt: Suite `2876 grün, 0 rot`); grün blieben nur die Vorbedingung, das Fehlerszenario und die zwei schon vorher erfüllten AK2-Abwesenheiten
  (kein Code-Block, kein `issue-sync`).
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

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/72-operating-branch-protection-adr-029`
Erstellt: 2026-11-29 18:26
