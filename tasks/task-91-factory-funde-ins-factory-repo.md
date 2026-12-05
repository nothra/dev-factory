# Task 91: factory-funde-ins-factory-repo

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Konsumenten legen Factory-Funde direkt im Factory-Repo ab: neue Seam-Funktion `create_factory_issue`
(Herkunftsblock, Inhaltsprüfung, Fallback F8, Idempotenz), Zuordnungsregel an einer Stelle mit Verweis aus
fünf Skills, Labels `kleinfund`/`lesson-vorschlag`, ADR-063-Nachtrag. Eigenbetrieb behält die Datei-Wege.
Spec: [`docs/specs/spec-91-factory-funde-ins-factory-repo.md`](../docs/specs/spec-91-factory-funde-ins-factory-repo.md).

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] AK2.12 Eine Zuordnungsregel, fünf Skill-Verweise
- [x] AK2.9 Issue oberhalb der Schwelle im Factory-Repo mit Herkunftsblock
- [x] AK2.10 Kleinfund als Issue `kleinfund`, keine Factory-Datei im Konsumenten geändert
- [x] AK2.11 Lesson-Vorschlag als Issue `lesson-vorschlag`
- [x] AK91.1 Eigenbetrieb unverändert
- [x] AK91.2 Kontrakt wie `create_issue` (stdout/stderr, Label-Degradation, `factory::`-Guard)
- [x] AK91.3 Idempotenz
- [x] AK2.13a Credential-Treffer → Ablehnung, eine Quelle der Heuristik
- [x] AK2.13b E-Mail/Env-Wert → Ablehnung
- [x] F8 Anlage scheitert → Task-Datei-Abschnitt, Exit 0
- [x] F8b Keine Task-Datei → stderr, Exit ≠ 0
- [x] AK91.4 Labels `kleinfund`/`lesson-vorschlag` in nothra/dev-factory
- [x] AK91.5 ADR-063-Nachtrag
- [x] AK91.6 Gates grün, Seam-Tests offline
- [x] FS91.1–FS91.4 Fehlerszenarien abgedeckt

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

/implement 2026-12-05:
- Seam `create_factory_issue` in `scripts/lib/create-issue.sh`, neue Lib `scripts/lib/content-guard.sh` (OWNERSHIP über
  `scripts/lib/**` abgedeckt), `pre-commit.sh` Check 4 bezieht das Muster aus der Lib; Fixtures in run-tests.sh und
  factory-lock-23-tests.sh kopieren die Lib mit. Tests: `scripts/checks/tests/factory-lock-91-tests.sh` (offline, gh-Stub).
- Zuordnungsregel + Ablage-Tabelle in `git-workflow.md` → „Fund-Ablage: Factory oder Projekt"; Labels unter „GitHub-Labels" (4).
- Gates: ausgelieferte Suite 3155 grün / 5 rot (nur die fünf AK2.12-Skill-Verweise, warten auf den Patch), Projekt-Suite
  442 grün / 0 rot.
- ~~Blocker~~ erledigt 2026-12-05: `tasks/patch-91.diff` (Skill-Texte unter `.claude/commands/**`) vom Menschen freigegeben, per
  `git apply` angewendet und gelöscht.
- ~~Blocker~~ erledigt 2026-12-05: Labels `kleinfund` und `lesson-vorschlag` in nothra/dev-factory angelegt (Freigabe Q2);
  Beleg `gh label list --repo nothra/dev-factory` im PR.
- Nach dem Patch: zwölf ältere Guards (nothra/tch-gastro-services#426 AK-C5/AK-L1, #27 AK1–AK4) suchten den Regeltext
  noch in den Skills. Sie prüfen jetzt den Abschnitt „Fund-Ablage" in `git-workflow.md` (Helfer `fund_rule_flat_91`,
  Mutationsbeleg für den umbenannten Abschnitt), von den Skills verlangen sie nur noch den Verweis – eine Quelle, kein
  Doppel-Guard auf Skill-Text.
- Gates nach dem Patch: ausgelieferte Suite 3161 grün / 0 rot, Projekt-Suite 442 grün / 0 rot, Seam-Tests
  `factory-lock-91-tests.sh` 85 grün / 0 rot (offline).

## Offene Fragen
Keine – Q1–Q3 entschieden (2026-12-05), Q4 durch E42–E50 beantwortet.

## Review-Findings
<!-- Wird durch /review befüllt -->
/review Runde 1 (2026-12-05): NEEDS_REWORK – 0 kritisch, 6 wichtig, 16 Nitpicks; Details in
[`tasks/review-91.md`](review-91.md). Schwerpunkte: Env-Wert-Prüfung (False Positives/Negatives, Entscheidung Mensch
wegen AK2.13b), Herkunftsblock-Ablehnung verliert Fund (E45), Kopien der Zuordnungsregel in Lessons-Köpfen und
OPERATING §5.1 (E43). Out-of-Scope: Kleinfund „Mutationsbeleg `#27 AK4` ist eine Tautologie".
/implement Rework (2026-12-05): W2–W6 und 12 Nitpicks behoben (Details `tasks/review-91.md` → „Umsetzung"); W1
(Env-Wert False Positives, AK2.13b) wartet auf die Entscheidung des Menschen. Gates: ausgelieferte Suite 3173 grün /
0 rot, Projekt-Suite 442 grün / 0 rot.
/review Runde 2 (2026-12-05): NEEDS_REWORK – 0 kritisch, 3 wichtig, 14 Nitpicks; W2/W3/W5/W6 bestätigt. Neu: Restore von
nullglob über `shopt -p` bricht `set -e` (`create-issue.sh:319-320`, Regression aus dem Rework). W4 ist nur teilweise
erledigt (Regel-Kopie im Kopf von `kleinfunde.md`, durch `#27`-Guards festgeschrieben). W1 wartet weiter auf die
Entscheidung des Menschen. Out-of-Scope: keine neuen Funde.
/implement Rework 2 (2026-12-05): nullglob-Restore (`shopt -q`, Test unter `set -euo pipefail`), Kopf von `kleinfunde.md`
nur noch Verweis (samt `#27`-Guards) und 13 von 14 Nitpicks behoben; FACTORY.md-Nitpick bewusst nicht (Details
`tasks/review-91.md` → „Umsetzung"). Seam-Tests 103 grün / 0 rot. W1 wartet weiter auf die Entscheidung des Menschen.
/review Runde 3 (2026-12-05): NEEDS_REWORK, **Circuit Breaker → Eskalation an den Menschen**. 0 kritisch, 1 wichtig (W1,
Entscheidung zu AK2.13b offen), 2 Nitpicks. Neu ist nur ein False Negative: `KEY=#…` gilt als leerer Wert
(`content-guard.sh:44`). Beide Punkte aus Runde 2 sind bestätigt behoben. Vorschlag: W1 entscheiden und dann mit dem
Nitpick in einem letzten Rework ohne weitere Review-Runde umsetzen, oder W1 als Issue auslagern und diesen Stand als
APPROVED werten.
Eskalation (Mensch, 2026-12-05): W1 entschieden – Option B, nur Env-Schlüssel mit Secret-Namen, Platzhalter-Dateien
ausgenommen; zusammen mit dem Nitpick `KEY=#…` in einem letzten Rework umgesetzt (AK2.13b und E46 angepasst, ADR-063-
Nachtrag Accepted). Seam-Tests 108 grün / 0 rot. Das Review-Urteil vergibt ein neuer `/review`-Lauf über diesen Stand.
/implement Gate-Lauf (2026-12-05, Stand `7a54f99`): ausgelieferte Suite 3186 grün / 0 rot (`factory-suite-gate.sh`),
Projekt-Suite 442 grün / 0 rot, Seam-Tests 108 grün / 0 rot. Kein offener Implementierungspunkt; nächster Schritt `/review`.
/review Runde 4 nach Eskalation (2026-12-05, Stand `d11ec54`): **APPROVED** – 0 kritisch, 1 wichtig, 4 Nitpicks; Seam-Tests
108 grün / 0 rot. Das wichtige Finding ist eine Testlücke aus dem Rework: Die Fixture `KURZ=abc`/`BEISPIEL=…` hat keinen
Secret-Namen, deshalb ist die Mindestlänge ungetestet. Es geht mit dem Nitpick zur Großschreibung an **`/test`**. Details
in [`tasks/review-91.md`](review-91.md).

/test (2026-12-05): Testlücken aus Review Runde 4 geschlossen – Fixture nutzt `KURZ_TOKEN`/`BEISPIEL_TOKEN` (Mindestlänge
wieder durch Secret-Schlüssel getragen), neuer Fall `api_token` (Kleinschreibung). Mutationsbelege: `MIN_ENV_VALUE=1` und
`upper="$1"` je genau ein Test rot. Kein Produktionscode geändert. Gates: ausgelieferte Suite 3187 grün / 0 rot, Seam-Tests
109 grün / 0 rot, Projekt-Suite 442 grün / 0 rot. F8-Testlücken aus früheren Runden bewusst nicht Teil dieses Laufs.

/refactor (2026-12-05): Clean-Code-Pass über den Diff. Der Code war nach vier Review-Runden sauber; einzige Änderung in
`scripts/lib/content-guard.sh`: Helfer `_cg_secret_key` und `_cg_verdict` stehen jetzt vor ihren Aufrufern (reine
Umordnung, kein neues Verhalten). Seam-Tests 109 grün / 0 rot, ausgelieferte Suite unverändert grün. Keine Funde außerhalb
des Diffs.

/security-review (2026-12-05, Stand `fba5d8a`): **PASSED** – 0 kritisch, 0 wichtig, 4 Hinweise; Details in
[`tasks/security-91.md`](security-91.md). H4 (Labels im F8-Eintrag nicht auf eine Zeile normalisiert, Defense-in-depth)
steht als Kleinfund in `docs/factory/kleinfunde.md`. H1 (Sichtbarkeit von Herkunftsblock und Fund-Text im öffentlichen
Factory-Repo, Entscheidung des Menschen) und H2+H3 (Heuristik erweitern, Env-Fallback) sollten Issues werden. Die Anlage
über den Seam scheiterte an der fehlenden Freigabe in der Session, die Entwürfe stehen im Report.

## Codify-Notizen
/codify (2026-12-05): zwei Learnings – `bash-gotchas.md` #23 (`shopt -p` unter `set -e`) und Testing-Lesson „Rework mit
vorgelagertem Filter entleert Negativ-Tests" (samt `INDEX.md`-Zeile). Report: [`tasks/codify-91.md`](codify-91.md). Offen:
Issues zu Security-Hinweisen H1 und H2+H3 (Anlage in der Session nicht freigegeben, Entwürfe in `tasks/security-91.md`).

PR-Shepherd 2026-12-05: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `feature/91-factory-funde-ins-factory-repo`
Erstellt: 2026-12-05 00:09
