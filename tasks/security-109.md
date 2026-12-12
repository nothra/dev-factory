# Security Review: Task 109

Prüfumfang: `git diff origin/main...HEAD` (29 Dateien, +445/−1098) sowie ein grep im ganzen Repo nach Resten von
`factory::`, `factory-poll` und `FACTORY_CREATE_ISSUE_TOKEN`, dazu alle Trigger in `.github/workflows/`.

## Kritische Findings (Blocker)

Keine.

## Wichtige Findings

- [x] [Token-Hygiene / Doku] Der Konsumenten-Hinweis in `CHANGELOG.md` („Unreleased") und ADR-068 E-A3 sagten nur,
  dass Environment und Secret gelöscht werden können. Dass der Fine-grained PAT dahinter widerrufen werden muss, stand
  dort nicht. Ein nur gelöschtes Secret lässt den PAT (Issues: Read and write, Laufzeit bis zu einem Jahr) gültig und
  unbeobachtet zurück. **Behoben in diesem PR:** Die Anweisung zum Widerrufen steht jetzt in `CHANGELOG.md`, in ADR-068 E-A3
  und im Aufräum-Punkt der Task-Datei.

## Hinweise

- [x] [Angriffsfläche] Durch das Entfernen der `factory::`-Denylist im Seam entsteht keine neue Angriffsfläche. Kein
  Workflow hat einen `issues`-, `labeled`-, `issue_comment`-, `pull_request_target`- oder `workflow_run`-Trigger, und kein
  Skript reagiert noch auf `factory::`-Labels. Ein Restrisiko besteht nur in der Übergangszeit: Ein Konsument, der
  `factory-poll.yml` noch nicht per `factory-sync.sh` gelöscht hat, reagiert weiter auf `factory::run`. Das deckt der
  CHANGELOG-Hinweis ab.
- [x] [Injection] `scripts/lib/create-issue.sh` übergibt Labels als Array-Elemente (`--label "$label"`) und kommt ohne
  `eval` und ohne unquotierte Expansion aus. Die neue Fehlermeldung in `_cri_create_upstream` gibt nur das Repo aus, keine
  Token. In `scripts/run-pipeline.sh` hat sich nur ein Kommentar geändert.
- [x] [Token-Scope] Der Scope ist kleiner geworden, nicht größer: Der Override `_cri_use_issue_token` ist vollständig
  entfernt, und der Seam nutzt nur noch das aktive `gh`-Login. `FACTORY_SYNC_TOKEN` wird ausdrücklich nicht als Ersatz
  empfohlen.
- [x] [Lieferkette] Mit dem Workflow entfällt ein Job mit `contents: write` und `issues: write`, der
  `ANTHROPIC_API_KEY` hielt und `@anthropic-ai/claude-code` ohne feste Version installierte. Das ist ein Sicherheitsgewinn.
- [x] [Tests] Die Tests enthalten keine echten Secrets, nur Laufzeit-Platzhalter. Ein Test belegt, dass weder der
  Variablenname noch der Wert auf stderr landen. Der `gh`-Stub läuft ohne Netzwerk.
- [x] [Daten] In den neuen Dateien unter `tasks/` (Telemetrie-CSV, Review, Task, Spec) stehen keine Benutzerpfade,
  E-Mail-Adressen, Token-Muster oder Personennamen.
- [x] [Dependencies] Es gibt keine neuen Abhängigkeiten. In `install-yq.sh` hat sich nur ein Kommentar geändert, Version
  und SHA-Pin sind unberührt.

## Ergebnis

PASSED
