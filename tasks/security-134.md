# Security Review: Task 134

## Isolation
- Perspektive security: Sub-Agent factory-security

## Kritische Findings (Blocker)
- Keine.

## Wichtige Findings
- Keine.

## Hinweise
- [ ] [Authorization / Least Privilege] (out of scope) Die vier Agent-Definitionen `.claude/agents/factory-*.md`
  führen `tools: Read, Grep, Glob, Bash`. Für `Bash` gilt die Allow-Liste aus `.claude/settings.json`. Sie gibt ohne
  Rückfrage `bash scripts/*` frei, dazu `gh pr merge:*`, `gh pr ready:*`, `gh pr update-branch:*` und `gh run rerun:*`.
  Die Sub-Agenten lesen fremd steuerbaren Inhalt (den Diff). Eine Prompt-Injection darin könnte sie zu einem Merge oder
  zu einem verändernden Skript bringen. Abhalten würde sie davon nur die Anweisung im Text. Keine neue Lücke: Vorher lief
  der Review in der Session mit denselben Rechten und zusätzlich mit `Edit`. ADR-071 nennt die Restlücke unter D2 und
  unter „Konsequenzen“. Gegenprobe vom Koordinator selbst gefahren: Die Allow-Liste und die `tools:`-Zeilen sind
  bestätigt. Schwelle: Schritt A (`enhancement` + `security`), z. B. ein PreToolUse-Hook, der für `factory-*`-Agenten
  nur lesende `git`-Befehle zulässt. Ein offenes Issue dazu gibt es nicht (geprüft per `gh issue list`).
  **Issue noch nicht angelegt.** Die Anlage wirkt nach außen und wartet wie in den Vorrunden auf die Freigabe des Menschen.
- [ ] [Input-Validierung] `scripts/checks/tests/factory-lock-134-tests.sh` ohne Befund: kein `eval`, Suche mit festen
  Zeichenketten (`grep -F`), `awk`-Variablen per `-v` aus festen Werten. Keine Schreib-, Lösch- oder Netzwerkpfade.
- [ ] [Input-Validierung] Die Ersetzung von `$ARGUMENTS` per `sed` in `run-pipeline.sh` ist unverändert. Die
  zusätzlichen Fundstellen in den Skill-Texten öffnen keinen neuen Injektionspfad.
- [ ] [Sensitive Data / Dependencies] In den hinzugefügten Zeilen stehen keine Secrets (Muster-Scan über den Diff). Die
  Sperre `Read(.env*)` gilt auch für die Sub-Agenten. Der Diff bringt keine neuen Abhängigkeiten oder Fremd-Binaries.
- [ ] [Supply Chain] `.claude/agents/factory-*.md` wird über `OWNERSHIP.md` ausgeliefert. Das Präfix `factory-` trennt
  diese Dateien von den eigenen Definitionen der Konsumenten. Die Vertrauensstellung ist dieselbe wie bei
  `.claude/commands/**`.

## Ergebnis
PASSED
