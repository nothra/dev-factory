# Task 103: factory-create-issue-token

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
`create_factory_issue` nutzt im Konsumenten für die Aufrufe gegen das Factory-Repo das eigene Fine-grained Token
`FACTORY_CREATE_ISSUE_TOKEN` (nur Factory-Repo, nur Issues: Read and write), wenn es gesetzt ist; ohne Token bleibt das
heutige Verhalten. `factory-poll.yml` reicht das Secret aus dem neuen Environment `factory-poll` durch; `OPERATING.md`
§0.6 dokumentiert das zweite Token. Spec: `docs/specs/spec-103-factory-create-issue-token.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] AK103.1 · Token gesetzt (Konsument): alle gh-Aufrufe gegen das Factory-Repo sehen GH_TOKEN = FACTORY_CREATE_ISSUE_TOKEN
- [x] AK103.2 · Override nur für das Factory-Repo: `gh pr view` und Aufrufer-Shell behalten das ursprüngliche GH_TOKEN
- [x] AK103.3 · Ohne Token (ungesetzt/leer) Verhalten unverändert, bestehende Tests grün
- [x] AK103.4 · Eigenbetrieb ignoriert das Token
- [x] AK103.5 · Inhaltsprüfung bleibt davor: Exit 3 ohne gh-Aufruf
- [x] AK103.6 · factory-poll.yml: `environment: factory-poll`, Secret durchgereicht, GH_TOKEN unverändert, kein FACTORY_SYNC_TOKEN (Strukturtest)
- [x] AK103.7 · OPERATING.md §0.6 und Kopf von factory-poll.yml dokumentieren das zweite Token
- [x] FS103.1 · Token abgelehnt → kein Rückfall auf den Login, F8/F8b, Meldung nennt die Variable
- [x] FS103.2 · Token-Wert tritt nie aus (stdout, stderr, Task-Datei, Issue-Body)
- [x] FS103.3 · Leeres Secret in CI → Verhalten wie AK103.3
- [x] FS103.4 · Robust gegen `set -euo pipefail` der Aufrufer-Shell

## Technische Notizen
Factory-ADR-063, Nachtrag 2026-12-08 (E67–E72):
- E67: Override nur im `$(…)` um `create_issue_idempotent` in `_cri_create_upstream`; `_cri_pr_url` läuft vorher mit dem
  ursprünglichen Login; Eigenbetrieb liest die Variable nie; `create_issue*` unverändert.
- E68: Job `factory-poll` mit `environment: factory-poll` (Branch-Regel `main`, kein Repository-Secret).
- E69: kein Rückfall ohne Token; Fehlermeldung nennt `FACTORY_CREATE_ISSUE_TOKEN`, nie den Wert.
- E70/E71: Restrisiko Agent sieht Token (Wirkradius Issues im Factory-Repo), kein Guard-Job.
- E72: Tests in der ausgelieferten Suite neben `factory-lock-91-tests.sh`, gh-Stub protokolliert GH_TOKEN je Aufruf,
  Token-Wert zur Laufzeit, Mutationsbelege; Strukturtest über `poll_yaml_block`.
- Folgeschritt außerhalb dieses Repos: im Konsumenten das Secret von `factory-update` nach `factory-poll` umziehen.

Umsetzung (/implement, 2026-12-08):
- Seam: `_cri_use_issue_token` setzt `GH_TOKEN` nur innerhalb der Befehlssubstitution um `create_issue_idempotent`
  (immer Rückgabe 0, set-e-fest). Die F8-Meldung bei gesetztem Token ist eine eigene Zeile, ohne Token bleibt die alte
  Meldung wortgleich (AK103.3 „Ausgaben gleichen").
- Tests: neue Gruppe `scripts/checks/tests/factory-lock-103-tests.sh` (Ownership über `scripts/checks/tests/**`). Der
  gh-Stub lehnt mit `FAKE_REJECT_TOKEN` nur genau das Token ab – ein Rückfall auf den Login würde also gelingen und den
  FS103.1-Ausdruck rot machen; beide E72-Mutanten (ohne Override, mit Rückfall) laufen im Test gegen Lib-Kopien.
- Strukturtest AK103.6 steht in `run-tests.sh` direkt hinter den #284-Poll-Guards, weil `poll_yaml_block` dort definiert
  ist (keine Kopie in die Gruppe); fünf Mutanten mit Positivkontrolle, Kommentar-Erwähnung bleibt grün.
- Doku-Test AK103.7 ankert am eigenen Unterabschnitt „Zweites Token" in §0.6, damit gleichlautende Fragmente aus dem
  `FACTORY_SYNC_TOKEN`-Teil (Team-Kalender, Regel `main`, Repository-Secret) ihn nicht vorab erfüllen.
- CHANGELOG „Unreleased" ergänzt (Konsumenten: Environment `factory-poll`, Umzug des Secrets).
- Gates: `factory-suite-gate.sh` (Container) 3603 grün / 0 rot.

## Offene Fragen
Keine – Environment und Fehlerfall vom Menschen am 2026-12-08 entschieden (E68, E69).

/test 2026-12-08: Test-Vollständigkeit geprüft – jedes AK103.1–7 und FS103.1–4 hat mindestens einen Test (Happy Path,
Fehlerfall, Leer-/Ungesetzt-Grenzfall, `set -euo pipefail`), Mutationsbelege für E72 vorhanden. Keine Lücken, keine
neuen Tests nötig. `factory-suite-gate.sh` (Container): 3603 grün / 0 rot. Coverage: keine Messung konfiguriert, die
Suite steht stellvertretend (`commands.coverage`).

/refactor 2026-12-08: Die Doppel-Meldung (mit/ohne Token) aus `_cri_create_upstream` in `_cri_warn_upstream_failed`
ausgelagert – Wortlaut beider Meldungen unverändert, `_cri_create_upstream` wieder flach. Sonst nichts zu tun (Naming,
Duplikation, Magic Strings unauffällig). Die drei Review-Nitpicks ändern Wortlaut/Doku und sind kein Refactoring – bewusst
nicht angefasst. `factory-lock-103-tests.sh` 46 grün / 0 rot.

## Review-Findings
<!-- Wird durch /review befüllt -->
/review 2026-12-08: APPROVED – 0 kritisch, 0 wichtig, 3 Nitpicks (F8-Meldung bei Token nennt nur Token-Ursachen;
Wortlaut der Branch-Regel in ADR E68 und OPERATING abweichend; Deployment-Einträge je Poll-Lauf undokumentiert).
Details: `tasks/review-103.md`. Keine Out-of-Scope-Funde.

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->
/codify 2026-12-08: 1 Lesson (Credential-Override am Seam, `lessons/INDEX.md` Gruppe testing) + 3 Kleinfunde aus den
Review-Nitpicks (`docs/factory/kleinfunde.md`). Report: `tasks/codify-103.md`.

---
Branch: `feature/103-factory-create-issue-token`
Erstellt: 2026-12-08 06:08

PR-Shepherd 2026-12-08: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

Blocker 2026-12-08 (erledigt): `pr-check-wait.sh` las `gh pr checks`, das nur den jüngsten (übersprungenen) Draft-Lauf zeigte. Behoben in 70017f4 durch Auswertung von `statusCheckRollup`; der Check `task-checkboxes` ist auf dem HEAD bestanden.
