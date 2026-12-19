# Task 134: review-subagenten-isolieren

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Skills, die laut Text „einen spezialisierten …-Agenten spawnen", führen ihre Rolle in echten Sub-Agenten aus.
`/review` prüft je Perspektive in einem eigenen, isolierten Sub-Agenten, `/security-review` in einem eigenen
Sub-Agenten – beide fail-closed und mit Isolations-Nachweis im Report. `/implement`, `/bug-fix`, `/test` und
`/refactor` delegieren an einen Sub-Agenten ohne Abbruchpflicht; `/requirements` und `/architecture` bleiben in
der Session (interaktiv), ihr Skill-Text wird ehrlich formuliert. Spec:
[`docs/specs/spec-134-review-subagenten-isolieren.md`](../docs/specs/spec-134-review-subagenten-isolieren.md).

## Akzeptanzkriterien
<!-- Volltext in der Spec -->
- [ ] AK1 – `/review`: je Perspektive ein eigener Sub-Agent, ohne Findings anderer Perspektiven
- [ ] AK2 – `/review`: Zusammenführung im bestehenden Report-Format
- [ ] AK3 – `/review`: maschinell prüfbarer Isolations-Nachweis je Perspektive
- [ ] AK4 – `/review`: ohne Sub-Agenten Abbruch (Stage 3: Interrupt), kein Report mit Empfehlung
- [ ] AK5 – `review-agent.md`: drei getrennte Perspektiven, kein Widerspruch zu `review.md`
- [ ] AK6 – `/security-review`: eigener, isolierter Sub-Agent
- [ ] AK7 – `/security-review`: maschinell prüfbarer Isolations-Nachweis
- [ ] AK8 – `/security-review`: ohne Sub-Agenten Abbruch, kein Report mit Verdict
- [ ] AK9 – `/implement`, `/bug-fix`, `/test`, `/refactor`: Delegation an Persona-Sub-Agent, Text stimmt
- [ ] AK10 – dieselben vier: ohne Sub-Agenten inline weiter, kein Abbruch
- [ ] AK11 – `/requirements`, `/architecture`: kein „Spawne", Rolle in der Session
- [ ] AK12 – `FACTORY.md` → „Agent-Rollen" konsistent, `@import`-Deckel eingehalten
- [ ] AK13 – Guard-Tests mit Mutationsbeleg
- [ ] AK14 – Turn-Budget in Stage 3 reicht, kein stiller Rückfall auf nicht isolierten Review

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->
- [ ] ADR-Trigger prüfen (Ausführungsmodell der Skills) → `/architecture` vor `/implement`
- [ ] Prüft `run-pipeline.sh` den Isolations-Nachweis später als Gate? (Folge-Schritt, nicht in dieser Task)
- [ ] Review-Perspektiven parallel oder nacheinander? (Entscheidung in `/architecture`)

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `fix/134-review-subagenten-isolieren`
Erstellt: 2026-12-19 14:32
