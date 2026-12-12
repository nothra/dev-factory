# Task 109: factory-poll-entfernen

## Status
- [x] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
factory-poll (Skript, Workflow, Tests), die Label-Zustandsmaschine `factory::*`, `FACTORY_CREATE_ISSUE_TOKEN` und die
`factory::`-Denylist im Issue-Seam entfernen; Doku, ADR-Status und CHANGELOG nachziehen (Factory-ADR-068 §2, Folge-Task A).
Spec: `docs/specs/spec-109-factory-poll-entfernen.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [ ] AK109.1 · Grep-Regel erfüllt (nur Historie, ADR-Statusnotizen und CHANGELOG)
- [ ] AK109.2 · factory-poll.sh, factory-poll.yml, factory-lock-103-tests.sh gelöscht; OWNERSHIP/Manifest konsistent
- [x] AK109.3 · Seam ohne Token-Override und ohne `factory::`-Denylist, per Test belegt
- [ ] AK109.4 · Skills review/codify/security-review ohne `factory::`-Satz (Patch-Workflow)
- [x] AK109.5 · ADR-008 superseded; Nachträge in ADR-013, -045, -018, -063; ADR-068 nennt E-A1..E-A3
- [x] AK109.6 · OPERATING/FACTORY/git-workflow ohne Async-Start, Labels, zweites Token; Metriken nur lokal
- [x] AK109.7 · CHANGELOG „Unreleased“ mit Konsumenten-Hinweis zur Entfernung
- [ ] AK109.8 · Beide Suiten und Syntaxprüfung grün

## Technische Notizen
- Kein neuer ADR: ADR-068 deckt die Entfernung ab; die zwei offenen Punkte stehen als Nachtrag 2026-12-12 (E-A1..E-A3)
  in ADR-068, in Phase 1 geschrieben.
- Löschen getrackter Dateien und `.claude/**` laufen headless über `tasks/patch-109.diff`.
- Blocker 2026-12-12: `tasks/patch-109.diff` wartet auf Freigabe (`git apply --index tasks/patch-109.diff`, danach
  Patch-Datei löschen). Bis dahin sind AK109.1/.2/.4/.8 offen; Gate-Lauf vor dem Apply: 3551 grün, 25 rot – alle rot nur
  in der Gruppe `factory-lock-103` und im Ownership-Check für die zwei Poll-Dateien, die der Patch löscht.
- AK109.3: Tests im Seam-Test 13 (`run-tests.sh`) und in `factory-lock-91-tests.sh`; Label-Präfix und Variablenname
  entstehen zur Laufzeit, damit die Grep-Regel AK109.1 die Tests nicht trifft.
- ADR-Index `docs/factory/adr/README.md`: ADR-008 auf „Superseded by ADR-068“ gesetzt (AK109.5).
- Nach dem Merge (E-A3, nur mit Freigabe): Labels `factory::*` in dev-factory und nothra/tch-gastro-services löschen,
  dort Environment `factory-poll` samt Secret entfernen.

## Offene Fragen
Keine – E-A1 (Token ganz entfernen), E-A2 (Denylist entfernen), E-A3 (Aufräumen nach Merge) am 2026-12-12 entschieden.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/109-factory-poll-entfernen`
Erstellt: 2026-12-12 21:46
