# Task 99: readme-quickstart

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
README überarbeiten: einfache Beschreibung des Repo-Inhalts, der Nutzung und der Einbindung. Neue `QUICKSTART.md`
mit Voraussetzungen und Einbindung der Factory in ein eigenes Projekt, mit Verweis auf die Claude-Code-Skills
(`/setup-project` u. a.). Beide weisen darauf hin, dass die Factory für Claude Code entwickelt wurde und die
Harness-Unabhängigkeit eine mögliche Weiterentwicklung ist. Issue #99.

## Akzeptanzkriterien
- [x] README beschreibt Inhalt, Nutzung und Einbindung in einfacher Sprache und verlinkt `QUICKSTART.md`, `NEW-PROJECT.md`, `FACTORY.md`, `OPERATING.md`.
- [x] `QUICKSTART.md` nennt Voraussetzungen, die Schritte zur Einbindung (neues und bestehendes Projekt) und die ersten Skills.
- [x] Beide Dokumente entsprechen dem Stand v0.12.0: Sub-Agenten, lokaler Start der Pipeline mit Spec als Vorbedingung, Update mit Verweis auf „Für Konsumenten zu tun"; der Quickstart erklärt `commands.test` als Test-Suite des Projekts.
- [x] Beide Dokumente weisen auf die Bindung an Claude Code und die mögliche Harness-Unabhängigkeit hin.
- [x] Neue Datei steht in `docs/factory/OWNERSHIP.md`; Gates grün.

## Technische Notizen
Reine Doku-Änderung an Dateien der Seite `project` (`README.md`, neue `QUICKSTART.md`); keine Skripte, kein ADR-Trigger.
`QUICKSTART.md` ist Kurzfassung von `docs/factory/NEW-PROJECT.md` und verweist für Details dorthin.

Abgleich mit `main` am 2026-12-26 (v0.12.0 plus Unreleased): Sub-Agenten `.claude/agents/` (Factory-ADR-071/072),
`commands.test` als Produkt-Suite (Factory-ADR-068), Phase 2 startet nur noch lokal (#109). Dazu korrigiert: Spec als
Vorbedingung von `run-pipeline.sh`, `--adopt` überschreibt abweichende Dateien, Git-Hooks statt „Claude-Code-Hooks" als Gates.

Quickstart vereinfacht (2026-12-26) und beide Wege in Wegwerf-Repos mit v0.12.0 ausgeführt. Befund: Ohne `factory.defaults.yml`
und die Projekt-Fragmente bricht `factory-sync.sh <version>` in einem bestehenden Projekt ab; der Quickstart legt sie vorher an,
`NEW-PROJECT.md` und `OPERATING.md` §5.5a nennen diese Vorbedingung nicht (hier nicht im Umfang).

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `docs/99-readme-quickstart`
Erstellt: 2026-12-06 09:19
