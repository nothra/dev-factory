# Task 103: factory-create-issue-token

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
`create_factory_issue` nutzt im Konsumenten für die Aufrufe gegen das Factory-Repo das eigene Fine-grained Token
`FACTORY_CREATE_ISSUE_TOKEN` (nur Factory-Repo, nur Issues: Read and write), wenn es gesetzt ist; ohne Token bleibt das
heutige Verhalten. `factory-poll.yml` reicht das Secret aus dem neuen Environment `factory-poll` durch; `OPERATING.md`
§0.6 dokumentiert das zweite Token. Spec: `docs/specs/spec-103-factory-create-issue-token.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [ ] AK103.1 · Token gesetzt (Konsument): alle gh-Aufrufe gegen das Factory-Repo sehen GH_TOKEN = FACTORY_CREATE_ISSUE_TOKEN
- [ ] AK103.2 · Override nur für das Factory-Repo: `gh pr view` und Aufrufer-Shell behalten das ursprüngliche GH_TOKEN
- [ ] AK103.3 · Ohne Token (ungesetzt/leer) Verhalten unverändert, bestehende Tests grün
- [ ] AK103.4 · Eigenbetrieb ignoriert das Token
- [ ] AK103.5 · Inhaltsprüfung bleibt davor: Exit 3 ohne gh-Aufruf
- [ ] AK103.6 · factory-poll.yml: `environment: factory-poll`, Secret durchgereicht, GH_TOKEN unverändert, kein FACTORY_SYNC_TOKEN (Strukturtest)
- [ ] AK103.7 · OPERATING.md §0.6 und Kopf von factory-poll.yml dokumentieren das zweite Token
- [ ] FS103.1 · Token abgelehnt → kein Rückfall auf den Login, F8/F8b, Meldung nennt die Variable
- [ ] FS103.2 · Token-Wert tritt nie aus (stdout, stderr, Task-Datei, Issue-Body)
- [ ] FS103.3 · Leeres Secret in CI → Verhalten wie AK103.3
- [ ] FS103.4 · Robust gegen `set -euo pipefail` der Aufrufer-Shell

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

## Offene Fragen
Keine – Environment und Fehlerfall vom Menschen am 2026-12-08 entschieden (E68, E69).

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/103-factory-create-issue-token`
Erstellt: 2026-12-08 06:08
