# Task 157: vertraulichen-meldeweg-fuer-schwachstellen-festlegen

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Ausnutzbare Schwachstellen der Factory werden vertraulich über GitHub Private Vulnerability Reporting gemeldet statt als
öffentliches Issue angelegt. Spec: `docs/specs/spec-157-vertraulicher-meldeweg-schwachstellen.md`

## Akzeptanzkriterien
Wortlaut in der Spec.

- [x] AK157.1 · Meldeweg aktiv
- [x] AK157.2 · `SECURITY.md`
- [x] AK157.3 · Schwelle
- [x] AK157.4 · Zweifelsregel
- [x] AK157.5 · Fund-Ablage
- [x] AK157.6 · Details nur lokal
- [x] AK157.7 · Neutraler Vermerk
- [x] AK157.8 · Skills ohne Widerspruch
- [x] AK157.9 · ADR-Nachtrag
- [x] AK157.10 · Drift-Guard
- [x] FS157.1 · Kanal im Ziel-Repo nicht aktiv
- [x] FS157.2 · Lokale Ablage scheitert
- [x] FS157.3 · Stage 3

## Technische Notizen
Entscheidung: Factory-ADR-043, Nachtrag 2026-12-28 (Decision 6–10). Kein neuer Code, der Seam bleibt unverändert.

1. **Tests zuerst:** neue Gruppe `scripts/checks/tests/factory-lock-157-tests.sh` nach dem Muster von
   `factory-lock-94-tests.sh` (Drift-Guard mit Mutationsprobe) samt Zeile in `OWNERSHIP.md`; `SECURITY.md` prüft nur die
   Projekt-Suite. Dazu ein Verhaltenstest: `git check-ignore` erkennt `logs/vertraulich-1.md` allein mit
   `docs/factory/gitignore.factory`.
2. **`git-workflow.md`:** Tabellenzeile „Echtes Sicherheitsrisiko" nach Seite trennen, Zweifelsregel ergänzen, in
   „Fund-Ablage" einen Absatz „Vertraulicher Weg" (Ablageort, Vermerk-Wortlaut, Meldeweg über `upstream.repo`, FS157.1–3)
   und eine Zeile in der Ziel-Tabelle. Die Guards zu nothra/tch-gastro-services#286 verlangen weiter die Teilstrings
   „Echtes Sicherheitsrisiko" und „im Zweifel Issue" und genau ein „Fund-Art" in `docs/` und `.claude/`.
3. **Skills** (`security-review`, `review`, `codify`): Schritt A gilt für Sicherheitsrisiken nur noch bei Projekt-Funden,
   sonst Verweis auf „Fund-Ablage". Lieferung als `tasks/patch-157.diff`, programmatisch erzeugt
   (`lessons/factory-workflow.md` → Patch-Workflow); Anwenden durch den Menschen.
4. **Schreibrecht prüfen:** Darf ein Skill unter `FACTORY_STAGE=3` nach `logs/` schreiben? Fehlt die Freigabe in den
   Claude-Settings, gehört sie in denselben Patch, sonst greift immer FS157.2.
5. **`SECURITY.md`** nach dem Entwurf in Issue #157, Zeile in `OWNERSHIP.md` (Seite `project`).
6. **Mensch, vor dem Merge:** Private Vulnerability Reporting aktivieren (AK157.1).

## Umsetzungs-Notizen (/implement, 2026-12-28)
- Schreibrecht Stage 3 (Punkt 4): vorhanden. `Edit(*.md)` gilt in jeder Tiefe; Probe mit
  `FACTORY_STAGE=3 claude --print` hat `logs/vertraulich-probe-157.md` angelegt. Kein Settings-Patch nötig.
- Blocker (erledigt 2026-12-28, Patch angewendet): `.claude/**` ist gesperrt. Mensch: `git apply tasks/patch-157.diff` (AK157.8). Bis dahin sind
  9 Assertions in `factory-lock-157-tests.sh` rot; auf einer Kopie mit Patch ist die Gruppe grün (60/0).
- AK157.1 (2026-12-28): vom Menschen aktiviert, `gh api …/private-vulnerability-reporting` liefert `{"enabled":true}`.

- Review (2026-12-28): nach der dritten Runde (Circuit Breaker) vom Menschen als bestanden gesetzt. Die zwei wichtigen
  Findings sind behoben (ae3cff0), ohne weitere Review-Runde; der Report nennt weiter NEEDS_REWORK.

## Refactoring (/refactor, 2026-12-28)
- Doppelten Fixture-Aufbau für AK157.6 aus beiden Suiten in `tracked_after_add` (`lib/assert-helpers.sh`) zusammengeführt;
  er bricht jetzt ab, wenn `mktemp` scheitert. Überlange Zeile der Helfer-Liste umbrochen (Review-Nitpick).
- Offen aus dem Review: ungleichmäßiger Umbruch in `.claude/commands/{codify,review,security-review}.md` (gesperrt, rein
  optisch); die beiden Nitpicks zu `git-workflow.md` ändern den Inhalt der Regel und sind kein Refactoring.

## Offene Fragen
- [x] Q1: Soll ein nicht gemeldeter vertraulicher Fund den Merge blockieren? → Nein, nur Hinweis (D5, 2026-12-28)

## Testunabhängigkeit
- Tests: Sub-Agent factory-test

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
Siehe `tasks/codify-157.md`.

PR-Shepherd 2026-12-28: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `feature/157-vertraulichen-meldeweg-fuer-schwachstellen-festlegen`
Erstellt: 2026-12-28 04:54
