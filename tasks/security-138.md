# Security Review: Task 138

## Isolation
- Perspektive security: Sub-Agent factory-security

## Kritische Findings (Blocker)
- keine

## Wichtige Findings
- keine

## Hinweise
- [ ] [Autorisierung / Least Privilege] `.claude/agents/factory-test.md:4` – `tools: Read, Grep, Glob, Bash, Edit, Write`
  ohne Pfadgrenze. Dass `factory-test` keinen Produktionscode ändert, steht nur in der Anweisung. Gegenüber dem alten
  Stand (allgemeiner Sub-Agent mit vollem Werkzeugsatz) ist das eine Verengung, denn das Agent-Werkzeug fehlt jetzt.
  Den Tradeoff nennt ADR-072 offen. Harte Grenzen bleiben die Deny-Regeln `Edit(.claude/**)`, `Edit(.env*)` und
  `Read(.env*)` (`.claude/settings.factory.json:63-65`) sowie der Bash-PreToolUse-Hook. Was übrig bleibt, gab es schon
  bei der alten Delegation: Prompt-Injection über Spec, Task-Datei oder `## Review-Findings` könnte Produktionscode
  ändern. Review und Security-Review prüfen den Push danach. Optionale Härtung als eigener Task: ein Hook, der die
  Schreibpfade auf Testverzeichnisse begrenzt, oder eine Prüfung im Aufrufer, die Änderungen außerhalb der Testpfade
  zurückweist. Gegenprobe der Session: Frontmatter und Deny-Liste gelesen, beides bestätigt.
- [ ] [Sensitive Daten] `.claude/commands/test.md` („Vor dem Start") – Der Aufrufer committet eine noch uncommittete
  Implementierung über `scripts/factory-commit.sh`, und das nimmt per `git add -A` (Z. 89) jede nicht ignorierte Datei
  mit. Der Mechanismus besteht schon, neu ist nur ein weiterer Commit-Zeitpunkt. Schutz geben `.gitignore` und die
  Gates. Ein Fix ist nicht nötig.
- [ ] [Command Injection / Testcode] `scripts/checks/tests/factory-lock-134-tests.sh` (`shell_function_138`,
  `review_counts_138`) – Der Test zieht `count_section_items` aus `run-pipeline.sh` und sourcet sie in einer Subshell.
  Die Quellen liegen im Repo. Die awk-Extraktion bricht bei einer Zeile in Spalte 0 vor `}` mit Exit 1 ab, dafür gibt
  es einen Negativtest. Die Fixtures liegen in `mktemp -d` samt Trap. Eine Injektionsfläche sehe ich nicht. Die
  awk-Logik hat die Session gelesen; der Repro wurde in dieser Sitzung nicht freigegeben, deshalb ist der Punkt nicht
  nachgeprüft.
- [ ] [Sensitive Daten] `tasks/telemetry-138-20261224T114517Z.csv` – Die Datei enthält nur Zeitstempel, Task-ID,
  Schritt, Modell, Agent-Typ und Kosten- bzw. Token-Zahlen. Personenbezug, Pfade und Secrets kommen nicht vor
  (Kopfzeile und Stichprobe in der Session geprüft).
- [ ] [Dependencies] Keine neuen Abhängigkeiten und keine Fremd-Binaries.
- [ ] [Error Handling] Keine Fehlerausgaben, die interne Informationen preisgeben. Ohne Temp-Verzeichnis bricht der
  Test mit Exit 2 ab (fail-closed).

Gegenprobe der Session über den Diff: keine hinzugefügten Zeilen mit `eval`, `curl`, `wget`, `token=`, `password`,
`secret` oder `api_key`.

## Ergebnis
PASSED
