# Security Review: Task 134

## Isolation
- Perspektive security: Sub-Agent factory-security

## Kritische Findings (Blocker)
- Keine.

## Wichtige Findings
- [ ] [Security Misconfiguration / Tool-Grenze] Die Doku sagt mehr zu, als die Werkzeugliste der Agenten einhält.
  ADR-071 D2 schreibt: „Die Tool-Grenze erzwingt so der Harness, nicht ein Prompt.“ Ähnliche Aussagen stehen in
  `FACTORY.md` → „Agent-Rollen“ („ohne Schreib-Tools“), in `security-agent.md` und in `.claude/commands/review.md`
  („Kein Sub-Agent ändert Dateien“). Alle vier `.claude/agents/factory-*.md` erlauben aber `tools: Read, Grep, Glob, Bash`.
  Mit `Bash` kann ein Agent Dateien schreiben, committen und Skripte mit Nebenwirkungen starten
  (`raise-interrupt.sh`, Issue-Anlage). Dass `Bash` nur lesend genutzt wird, steht nur im Prompt. Diese Agenten lesen
  fremden Inhalt, nämlich den Diff. Eine Prompt-Injection im Diff trifft deshalb einen Agenten mit Shell-Zugriff. Allowlist und
  PreToolUse-Hook in `.claude/settings.json` begrenzen das, sperren aber nicht hart. Der Guard `agent_tools_ok_134` lässt
  `Bash` durch.
  **Empfohlene Lösung (im Scope):** Die Aussage in ADR-071 D2, `FACTORY.md`, `security-agent.md` und `review.md`
  ehrlich fassen, etwa so: „`Edit`/`Write` sperrt der Harness, `Bash` ist per Prompt auf lesende Nutzung beschränkt
  und durch Allowlist und Hooks begrenzt.“ Besser zusätzlich `Bash` im Frontmatter enger fassen
  (`Bash(git diff:*)`, `Bash(git log:*)`, `Bash(git show:*)`), falls das Frontmatter Muster zulässt. Ein Guard
  sollte dann ein unbeschränktes `Bash` ablehnen.

## Hinweise
- [ ] [Integrität des Nachweises] Den Abschnitt `## Isolation` schreibt der aufrufende Agent selbst, ohne Beleg aus
  dem Harness. ADR-071 D4 nennt das offen als Folgearbeit, ein Defekt dieses Diffs ist es also nicht. Die harte Prüfung
  (z. B. Abgleich mit der Telemetrie) gehört in ein eigenes Issue, falls es noch keins gibt. (out of scope)
- [ ] [Command Injection, Muster] `review.md` und `security-review.md` lassen den Agenten
  `raise-interrupt.sh … "<was fehlte>" "<Aktion>"` mit Freitext in doppelten Anführungszeichen bauen. Eine
  übernommene Harness-Fehlermeldung mit `$(`, Backticks oder `"` würde von der Shell ausgewertet. Das Muster gab es
  schon vor diesem Diff. Empfehlung: einfache Anführungszeichen oder ein Hinweis im Skill-Text, Fremdtext nicht
  unverändert einzusetzen. (out of scope)
- [ ] [Sensitive Data] `tasks/patch-134.diff` ist eingecheckt. Secrets oder Zugangsdaten enthält er nicht. Seit dem
  Commit `f8c4548` ist er überflüssig und kann vor dem Merge raus, sofern ihn der Patch-Workflow nicht als Beleg braucht.
- [ ] [Input-Validierung] `scripts/checks/tests/factory-lock-134-tests.sh` gibt nur feste Literale an `awk`/`grep`
  und hat keine Eingaben von außen. Keine neuen Dependencies, keine Credentials, keine Kryptografie im Diff.

## Ergebnis
NEEDS_FIXES
