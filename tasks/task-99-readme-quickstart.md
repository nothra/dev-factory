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
- [x] README beschreibt Inhalt, Nutzung und Einbindung in einfacher Sprache und verlinkt `QUICKSTART.md`, `INSTALL.md`, `FACTORY.md`, `OPERATING.md`.
- [x] `QUICKSTART.md` nennt Voraussetzungen, die Schritte zur Einbindung (neues und bestehendes Projekt) und die ersten Skills.
- [x] Beide Dokumente entsprechen dem Stand v0.12.0: Sub-Agenten, lokaler Start der Pipeline mit Spec als Vorbedingung, Update mit Verweis auf „Für Konsumenten zu tun"; der Quickstart erklärt `commands.test` als Test-Suite des Projekts.
- [x] Beide Dokumente weisen auf die Bindung an Claude Code und die mögliche Harness-Unabhängigkeit hin.
- [x] `QUICKSTART.md` und `INSTALL.md` beschreiben neues und bestehendes Projekt als zwei gleichwertige Wege (Weg A, Weg B) samt Vorbedingungen; `OPERATING.md` §5.5a beschreibt nur den Betrieb nach dem Einbinden und verweist auf `INSTALL.md`.
- [x] GIVEN ein bestehendes Projekt mit eigenen Dateien WHEN die Befehle aus `INSTALL.md` (Weg B) ausgeführt werden THEN gelingt das Abholen ohne `--adopt`, eigene Dateien bleiben erhalten und der Push läuft durch die Hooks (Test in der Projekt-Suite).
- [x] `/setup-project` verweist auf `INSTALL.md` und nennt beide Wege.
- [x] `QUICKSTART.md` und `INSTALL.md` erklären die Werkzeuge gleichlautend (wofür, installieren, prüfen); `OPERATING.md` §0.1 verweist darauf.
- [x] `OPERATING.md` beschreibt nur den Betrieb der Factory; Verweise auf ein Betriebsdokument des Projekts (`docs/project/betrieb.md`) entfallen.
- [x] Neue Datei steht in `docs/factory/OWNERSHIP.md`; Gates grün.

## Technische Notizen
Doku-Änderung: `README.md`, neue `QUICKSTART.md` (Seite `project`), dazu `INSTALL.md` und `OPERATING.md` (Seite `factory`,
werden ausgeliefert). Tests nur in der Projekt-Suite, keine Skript-Änderung, kein ADR-Trigger.
`QUICKSTART.md` ist Kurzfassung von `docs/factory/INSTALL.md` und verweist für Details dorthin.

Abgleich mit `main` am 2026-12-26 (v0.12.0 plus Unreleased): Sub-Agenten `.claude/agents/` (Factory-ADR-071/072),
`commands.test` als Produkt-Suite (Factory-ADR-068), Phase 2 startet nur noch lokal (#109). Dazu korrigiert: Spec als
Vorbedingung von `run-pipeline.sh`, `--adopt` überschreibt abweichende Dateien, Git-Hooks statt „Claude-Code-Hooks" als Gates.

Quickstart vereinfacht (2026-12-26). Befund: Ohne `factory.defaults.yml` und die Projekt-Fragmente bricht
`factory-sync.sh <version>` in einem bestehenden Projekt ab. Scope danach erweitert: `QUICKSTART.md` und
`INSTALL.md` beschreiben jetzt Weg A (neu) und Weg B (bestehend) gleichrangig; `OPERATING.md` §5.5a behandelt nur den Betrieb. Die Projekt-Suite führt den
Vorbereitungsblock wörtlich aus `INSTALL.md` aus und hält ihn mit `QUICKSTART.md` deckungsgleich.

Werkzeuge: eine gemeinsame Liste (Wofür, Installieren, Prüfen), gleichlautend in `QUICKSTART.md` und `INSTALL.md` (Drift-Guard in
der Projekt-Suite); `OPERATING.md` §0.1 verweist darauf. `INSTALL.md` kann nicht auf den Quickstart verweisen, weil der nicht
ausgeliefert wird.

Betrieb: `OPERATING.md` verweist nicht mehr auf `docs/project/betrieb.md` (stammt aus dem Ursprungs-Projekt, wird nicht mitgeliefert).
§0.2 und §0.3 bestanden nur aus solchen Verweisen und entfallen; die übrigen Nummern bleiben stabil. Die Assertions
nothra/tch-gastro-services#432 AK-K2 und eine aus #72 AK4 verlangten die Verweise und sind durch einen Abwesenheits-Test ersetzt.

Umbenannt: `NEW-PROJECT.md` → `INSTALL.md`, weil die Datei beide Wege beschreibt. Historische Texte (CHANGELOG, spec-92, Reviews)
behalten den alten Namen. `.claude/commands/setup-project.md` ist für Agenten gesperrt: `tasks/patch-99.diff` zieht die zwei
Verweise nach und nennt beide Wege.

Blocker [2026-12-27], erledigt [2026-12-27]: `.claude/**` ist für Agenten gesperrt – der Mensch wendet den Patch mit `git apply tasks/patch-99.diff` an,
danach Checkbox setzen und die Patch-Datei löschen. Patch angewendet, Patch-Datei entfernt.

Offen beim Rebase auf `main`: Eintrag im `CHANGELOG.md` unter „Unreleased" (ausgelieferte Doku geändert); hier noch nicht
gesetzt, weil der Abschnitt auf `main` inzwischen Einträge hat und es sonst einen Konflikt gäbe.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `docs/99-readme-quickstart`
Erstellt: 2026-12-06 09:19
