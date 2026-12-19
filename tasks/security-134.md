# Security Review: Task 134

## Isolation
- Perspektive security: Sub-Agent factory-security

## Kritische Findings (Blocker)
- Keine.

## Wichtige Findings
- Keine.

## Hinweise
- [ ] [Security Misconfiguration / Prompt-Injection] Die vier isolierten Agent-Definitionen `.claude/agents/factory-*.md`
  führen `tools: Read, Grep, Glob, Bash`. Über `Bash` erben sie die Allow-Liste aus `.claude/settings.json`
  (u. a. `bash scripts/*`, `gh pr merge`, `gh run rerun` ohne Rückfrage). Die Agenten lesen fremd steuerbaren Inhalt
  (den Diff); eine dort eingebettete Anweisung könnte sie zu Aktionen mit Nebenwirkungen bringen, dagegen steht nur die
  Anweisung im Prompt. Keine Verschlechterung gegenüber vorher (Review lief in der Session mit denselben Rechten plus
  `Edit`); ADR-071 nennt die Lücke unter Konsequenzen offen als „Restlücke `Bash`“. **Empfehlung:** eigenes Issue
  (`enhancement` + `security`): PreToolUse-Hook oder enge Allow-Liste nur für lesende Befehle der `factory-*`-Agenten,
  Verweis danach in ADR-071 nachtragen. (out of scope) – **Issue noch nicht angelegt:** die Anlage über
  `create_issue_idempotent` brauchte in dieser Sitzung eine Freigabe, die nicht erteilt wurde; der Mensch legt es an.
- [ ] [Sensitive Data] Suche nach Secret-/Token-Mustern über die hinzugefügten Diff-Zeilen ohne Treffer (nur Fachwörter).
- [ ] [Input-Validierung / Command Injection] `scripts/checks/tests/factory-lock-134-tests.sh` gibt nur feste Literale
  an `awk`/`grep`, Variablen sind gequotet, `grep -nxF --` vor Mustern; liest nur Repo-Dateien, schreibt nichts.
- [ ] [Authorization] Die delegierten Skills (`implement`, `bug-fix`, `test`, `refactor`) geben dem Sub-Agenten den
  vollen Werkzeugsatz – dieselben Rechte wie bisher die Session, keine Ausweitung. `$ARGUMENTS` führt keine
  Shell-Ersetzung ein.
- [ ] [Dependencies] Keine neuen Abhängigkeiten oder Fremd-Binaries.
- [ ] [Error Handling] Fail-closed (`SUBAGENT_UNAVAILABLE`, kein Report ohne isolierten Agenten) verhindert eine als
  isoliert ausgegebene Prüfung im Sitzungskontext. Labels bei der Issue-Anlage bleiben feste Literale.

## Ergebnis
PASSED
