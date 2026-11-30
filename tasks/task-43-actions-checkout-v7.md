# Task 43: actions-checkout-v7

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
GitHub-Actions mit `node20`-Laufzeit auf Node-24-Majors heben: `actions/checkout@v4` → `@v7` (15 Stellen in 5 Workflows),
`actions/upload-artifact@v4` → `@v7` und `actions/download-artifact@v4` → `@v8` (`factory-update.yml`). Spec:
`docs/specs/spec-43-actions-checkout-v7.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt – Volltext in der Spec -->
- [ ] AK1 – alle `actions/checkout@v4` → `@v7`, `with:`-Eingaben unverändert
- [ ] AK2 – `upload-artifact@v7`, `download-artifact@v8` in `factory-update.yml`
- [ ] AK3 – PR-CI grün ohne Node-20-Annotation (Beleg hier); `factory-update`/`factory-poll` über `runs.using: node24`
- [ ] AK4 – Push-Pfad `factory-poll.yml` mit v6-Credential-Ablage begründet (includeIf `.git` + `.git/worktrees/*`)
- [ ] AK5 – `wf_fetch_ok_41`/`ci_smoke_ok_41` auf neue Versionen, grün; Mutationen rot
- [ ] AK6 – Guard „#43" gegen Majors < v5 (ausgelieferte Suite: `factory-*.yml`; Projekt-Suite: `ci.yml`/`release.yml`), Mutationsbeleg
- [ ] AK7 – Prosa in ADR-063 (Z. 567) und `lessons/factory-workflow.md` (Z. 28) nachgezogen; `tasks/security-*.md` unverändert
- [ ] AK8 – CHANGELOG „Unreleased": drei Actions, Mindest-Runner 2.327.1, Digest-Default von `download-artifact@v8`

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->
- Kein ADR-Trigger: reine Versionshebung, Verdrahtung aus Factory-ADR-063 bleibt.
- `runs.using` der Ziel-Tags per `gh api repos/actions/<a>/contents/action.yml?ref=<tag>` geprüft: checkout v7.0.1,
  upload-artifact v7.0.2, download-artifact v8.0.2 = `node24`; alle `@v4` = `node20`.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->
- Keine offen (Artifact-Actions im Scope, SHA-Pinning außerhalb – siehe Spec).

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/43-actions-checkout-v7`
Erstellt: 2026-11-30 19:00
