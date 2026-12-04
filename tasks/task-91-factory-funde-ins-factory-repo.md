# Task 91: factory-funde-ins-factory-repo

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Konsumenten legen Factory-Funde direkt im Factory-Repo ab: neue Seam-Funktion `create_factory_issue`
(Herkunftsblock, Inhaltsprüfung, Fallback F8, Idempotenz), Zuordnungsregel an einer Stelle mit Verweis aus
fünf Skills, Labels `kleinfund`/`lesson-vorschlag`, ADR-063-Nachtrag. Eigenbetrieb behält die Datei-Wege.
Spec: [`docs/specs/spec-91-factory-funde-ins-factory-repo.md`](../docs/specs/spec-91-factory-funde-ins-factory-repo.md).

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [ ] AK2.12 Eine Zuordnungsregel, fünf Skill-Verweise
- [ ] AK2.9 Issue oberhalb der Schwelle im Factory-Repo mit Herkunftsblock
- [ ] AK2.10 Kleinfund als Issue `kleinfund`, keine Factory-Datei im Konsumenten geändert
- [ ] AK2.11 Lesson-Vorschlag als Issue `lesson-vorschlag`
- [ ] AK91.1 Eigenbetrieb unverändert
- [ ] AK91.2 Kontrakt wie `create_issue` (stdout/stderr, Label-Degradation, `factory::`-Guard)
- [ ] AK91.3 Idempotenz
- [ ] AK2.13a Credential-Treffer → Ablehnung, eine Quelle der Heuristik
- [ ] AK2.13b E-Mail/Env-Wert → Ablehnung
- [ ] F8 Anlage scheitert → Task-Datei-Abschnitt, Exit 0
- [ ] F8b Keine Task-Datei → stderr, Exit ≠ 0
- [ ] AK91.4 Labels `kleinfund`/`lesson-vorschlag` in nothra/dev-factory
- [ ] AK91.5 ADR-063-Nachtrag
- [ ] AK91.6 Gates grün, Seam-Tests offline
- [ ] FS91.1–FS91.4 Fehlerszenarien abgedeckt

## Technische Notizen
ADR-063 Nachtrag 2026-12-05, E42–E50:
- E42 Konsument ⇔ `factory.lock` im Repo-Wurzelverzeichnis, sonst Eigenbetrieb
- E43 Ablage-Tabelle allein in `git-workflow.md` → „Fund-Ablage: Factory oder Projekt"; fünf Skills verweisen
- E44 `create_factory_issue` = Prüfung → (Eigenbetrieb: `create_issue_idempotent`) / (Konsument: Herkunftsblock + `FACTORY_REPO=<upstream> create_issue_idempotent`)
- E45 Herkunftsblock `Herkunft: <slug> · Task <id> · <pr-url>`, fail-open auf `unbekannt`
- E46 neue Lib `scripts/lib/content-guard.sh` (Credential-Muster als einzige Quelle, auch für `pre-commit.sh`; E-Mail; Env-Wert); OWNERSHIP-Zeile
- E47 Exit 0 (angelegt/F8), 1 (F8b), 3 (Ablehnung); Prüfung vor jedem Netz-/Dateizugriff
- E48 F8: Abschnitt `## Factory-Funde (nicht übertragen)` in `tasks/task-<id>-*.md`, Body eingerückt (keine Checkboxen), kein Doppel-Eintrag
- E49 `kleinfund`/`lesson-vorschlag` = Eingangs-Labels des Factory-Repos, nicht in `labels.aspects`; `gh label create` in Phase 2
- E50 Tests offline mit `gh`-Stub; Drift-Fälle für Skill-Verweise und Heuristik-Quelle

## Offene Fragen
Keine – Q1–Q3 entschieden (2026-12-05), Q4 durch E42–E50 beantwortet.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/91-factory-funde-ins-factory-repo`
Erstellt: 2026-12-05 00:09
