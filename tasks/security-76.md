# Security Review: Task 76

## Kritische Findings (Blocker)

## Wichtige Findings

## Hinweise
- [ ] [CI / Gate-Integrität] `.github/workflows/factory-task-checkboxes.yml:15-32` – Ein PR-Autor kann das Gate aus dem eigenen PR-Stand umgehen. Er kann `scripts/checks/task-checkboxes-check.sh` oder die Task-Datei ändern, einen Branch ohne `<typ>/<zahl>-` wählen (Zeile 26 im Skript: grün ohne Prüfung) oder einen zweiten Workflow mit einem Job gleichen Namens `task-checkboxes` anlegen. Die Schwäche ist nicht neu: Sie gilt für jeden Required Check, der unter `pull_request` den PR-Stand ausführt (`lint`, Self-Tests), und das Gate prüft Prozess-Disziplin, keine Vertrauensgrenze. Schreibrechte auf PR-Branches im Repo und das Approval im Ruleset bleiben die eigentliche Kontrolle. Bei doppelten Namen bevorzugt `pr-check-wait.sh` den roten Lauf (fail wins), was gegen ein stilles Grün im Shepherd-Pfad hilft.
- [ ] [CI / Race] `.github/workflows/factory-task-checkboxes.yml:23` mit `.claude/commands/pr-shepherd.md` Schritt 6.4/6.5 – Ein übersprungener Draft-Lauf zählt bei GitHub als bestandener Required Check. Direkt nach `gh pr ready` gibt es deshalb ein kurzes Fenster, in dem ein **manueller** Merge über die UI ohne Gate-Lauf möglich wäre. Ein Draft ist allerdings nicht mergebar, und das Fenster schließt sich, sobald der neue Lauf angelegt ist. Der automatisierte Pfad ist abgesichert: Schritt 6.4 wartet mit `pr-check-wait.sh` auf ein `pass`, wertet `skipping` nicht als Erfolg, bevor 6.5 `mergeStateStatus` liest, und ist bei gh-Fehlern oder Timeout fail-closed (Exit 1 → Interrupt). Die Reihenfolge 6.1 → 6.2 (lokales Gate) → 6.3 (Push im Draft) → 6.4 (ready + warten) → 6.5 (Merge) → 6.6 (Endzustand) lässt keinen Shepherd-Merge ohne bestandenes Gate zu. Der Rest wird nur dokumentiert, es gibt keinen Handlungsbedarf.
- [ ] [Supply Chain] (out-of-scope) `.github/workflows/factory-task-checkboxes.yml:26` – `actions/checkout@v7` ist per Tag gepinnt, nicht per Commit-SHA. Das entspricht der Konvention im ganzen Repo (alle `uses:` in `ci.yml`, `factory-ci.yml`, `factory-update.yml`, `factory-poll.yml` und `release.yml` sind Tag-gepinnt) und betrifft nur First-Party-Actions von GitHub. Der Job läuft mit `contents: read`, ohne Secrets und mit `persist-credentials: false`, also mit sehr geringem Schaden bei einem kompromittierten Tag. Empfehlung: SHA-Pinning repo-weit samt Dependabot für Actions als eigene Härtung, nicht in diesem PR – angelegt als #85.
- [ ] [Robustheit] `scripts/checks/pr-check-wait.sh:23` – Die Validierung prüft `$tries$interval` gemeinsam. Ist genau eine der beiden Variablen leer gesetzt (`FACTORY_CHECK_WAIT_TRIES=`), greift der Default per `:-` trotzdem, weil `${VAR:-x}` auch bei leerem Wert gilt. Die Prüfung ist also wirksam. Große Werte verlängern nur die lokale Wartezeit, die Umgebung setzt der Aufrufer selbst: kein DoS über Fremdeingabe, die Schleife ist durch `tries` begrenzt. Der jq-Filter nutzt `env.CHECK_NAME`, ohne Interpolation in den Filter: keine jq-Injection. Kein Handlungsbedarf.

Geprüft ohne Fund:
- `pull_request` statt `pull_request_target`. Fork-PRs laufen dadurch ohne Secrets und mit Read-only-Token.
- `github.head_ref` kommt nur per `env` (`PR_HEAD_REF`) ins Skript, nicht per `${{ }}` in `run:`. Damit ist keine Script-Injection möglich.
- `permissions: contents: read` und `persist-credentials: false` sind gesetzt.
- `task-checkboxes-check.sh`: Die Task-ID ist auf `[0-9]+` beschränkt, und der Glob ist im Pfad gequotet. Damit gibt es keine Pfad- oder Glob-Injection aus dem Branch-Namen. Ein Symlink in der Task-Datei liegt im Einflussbereich des PR-Autors ohnehin. Ein defektes Ziel ergibt `grep`-Exit 2 und damit Rot (fail-closed). Ein Ziel außerhalb des Repos gibt im CI-Log nur Zeilen aus, die auf `- [ ]` passen. Git-Refs erlauben keine Steuerzeichen, die Ausgabe des Branch-Namens per `%s` ist also harmlos.
- `final-state-check.sh:17`: Ist die Lib nicht ladbar, endet das Skript fail-closed mit Exit 2 und mit Text.
- `$FINAL_STATE` (`pr-shepherd.md` Schritt 6.6) enthält nur feste `printf`-Texte aus `scripts/lib/verify-final-state.sh` (bei ungepushten Commits zusätzlich eine Zahl). Der Wert wird in doppelten Quotes als ein Argument übergeben, und `raise-interrupt.sh` JSON-escaped ihn fürs Log. Das ist gefahrlos.
- Secrets und Personendaten: Im Diff stehen keine Tokens, Zugangsdaten, E-Mail-Adressen, lokalen Home-Pfade oder Herkunftsbegriffe, auch nicht in `tasks/task-76-*.md` und `tasks/review-76.md`.
- Neue Dependencies: keine. Die Skripte nutzen `gh`, `grep`, `git` und `jq` über `gh -q`, die bereits Teil des Stacks sind.

## Ergebnis
PASSED
