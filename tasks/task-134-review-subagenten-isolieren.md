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
Entscheidung: [Factory-ADR-071](../docs/factory/adr/071-skills-in-isolierten-sub-agenten.md).

- **Klassen (D1):** isoliert = `review`, `security-review`; delegiert = `implement`, `bug-fix`, `test`,
  `refactor`; in der Session = `requirements`, `architecture`.
- **Agent-Definitionen (D2):** `.claude/agents/factory-review-logik.md`, `factory-review-qualitaet.md`,
  `factory-review-architektur.md`, `factory-security.md` – Frontmatter-Tools nur lesend + `Bash`, Inhalt verweist
  auf die Persona-Abschnitte. `OWNERSHIP.md`-Zeile `factory | .claude/agents/factory-*.md`.
- **Parallel (D3):** drei Perspektiven in einer Nachricht; Eingabe nur Task-ID, Diff-Befehl, Pfade Spec/Task/
  `PROJECT-CONTEXT.md`.
- **Nachweis (D4):** Abschnitt `## Isolation` direkt unter dem Titel, Zeilen
  `- Perspektive <name>: Sub-Agent factory-…`; verbindliche Überschriften unverändert.
- **Fail-closed (D5):** kein Report mit Empfehlung/Ergebnis; Stage 3 `raise-interrupt.sh <id> SUBAGENT_UNAVAILABLE`.
- **Budget (D6):** `max_turns: 30` bleibt; AK14 mit echtem Stage-3-Lauf belegen, sonst Wert mit `@reason` anheben.
- **Patch-Workflow:** alles unter `.claude/` als `tasks/patch-134.diff` (`git apply --check`), Rest direkt.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->
- [x] ADR-Trigger → Factory-ADR-071
- [x] Gate für den Isolations-Nachweis → nicht in dieser Task (ADR-071 D4), Folgearbeit
- [x] Parallel oder nacheinander → parallel (ADR-071 D3)

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `fix/134-review-subagenten-isolieren`
Erstellt: 2026-12-19 14:32
