# Task 72: operating-branch-protection-adr-029

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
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
- [ ] AK1 – Anhang stuft `protect-main` als Voraussetzung/einzige fail-closed Durchsetzung ein, pre-push-Hook umgehbar, Verweis Factory-ADR-029
- [ ] AK2 – Keine eigene Check-Liste/kein Ruleset-JSON im Anhang, nur Verweis auf Factory-ADR-029
- [ ] AK3 – `factory-integrity` als Required Check im Konsumenten, Verweis auf §0.7
- [ ] AK4 – Keine projektspezifischen Deploy-Gate-Aussagen; Deploy-Gate höchstens generisch, Verweis `docs/project/betrieb.md`
- [ ] AK5 – „optional", „Priorität: niedrig", „Komfort obendrauf", „kein Produktions-Sicherheitsthema" entfernt
- [ ] AK6 – Überschrift/Anker des Anhangs unverändert, Inhaltsverzeichnis-Link gültig
- [ ] AK7 – Guard „#72" in `scripts/checks/tests/run-tests.sh` (Anwesenheits-Vorbedingung, Mutationsbeleg: rot vor Textänderung)
- [ ] AK8 – C1-Guard grün, keine Herkunftsbegriffe im neuen Anhang
- [ ] AK9 – Factory-Suite, Projekt-Suite und `pre-push.sh` grün
- [ ] AK10 – PR #78 enthält `Closes #72`

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->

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
