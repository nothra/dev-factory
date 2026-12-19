# Security Review: Task 134

## Isolation
- Perspektive security: Sub-Agent factory-security

## Kritische Findings (Blocker)
- Keine.

## Wichtige Findings
- Keine.

## Hinweise
- [ ] [Authorization / Least Privilege] Die vier Agent-Definitionen `.claude/agents/factory-*.md` führen
  `tools: Read, Grep, Glob, Bash`. Über `Bash` gilt für sie die ganze Allow-Liste aus `.claude/settings.factory.json`:
  neben `bash scripts/*` (das ADR-071 D2 nennt) auch Befehle mit Wirkung nach außen wie `gh pr merge:*`,
  `gh pr update-branch:*`, `gh pr ready:*` und `gh run rerun:*`. Die Agenten lesen fremd steuerbaren Inhalt (den Diff);
  eine Prompt-Injection dort könnte einen Reviewer zum Mergen eines PRs oder zum Start verändernder Skripte
  (`raise-interrupt.sh`, `create-issue.sh`) bringen. Keine neue Lücke: vorher lief der Review in der Session mit
  denselben Rechten plus `Edit`; ADR-071 nennt die Restlücke unter Konsequenzen. **Empfehlung:** in ADR-071 D2 und bei
  der Restlücke die freigegebenen `gh pr`-/`gh run`-Befehle mitnennen, nicht nur `bash scripts/*`.
- [ ] [Process] (out of scope) Harte `Bash`-Grenze für `factory-*`-Agenten (z. B. PreToolUse-Hook, der nur `git diff`,
  `git log`, `git status` und Testläufe in `mktemp -d` zulässt) und Gate-Nachweis für `## Isolation` (ADR-071 D4) stehen
  nur als „Folgearbeit"; ein Issue dazu existiert noch nicht. Schwelle: Schritt A (`enhancement` + `security`).
  **Issue noch nicht angelegt** – wie in den Vorrunden legt der Mensch es an oder gibt die Anlage frei.
- [ ] [Command Injection, gering] (out of scope, Muster älter als dieser Diff) `review.md` und `security-review.md`
  lassen den Agenten `raise-interrupt.sh` mit Freitext in doppelten Anführungszeichen aufrufen
  (`"<welcher Sub-Agent, was fehlte>"`). Übernimmt der Agent Harness-Fehlertext mit `$(...)` oder Backticks wörtlich,
  wertet die Shell das aus; `raise-interrupt.sh` selbst escapt seine Argumente sauber für JSON. Empfehlung: einfache
  Anführungszeichen oder nur selbst formulierte Kurzbeschreibung ohne zitierten Fehlertext.
- [ ] [Input-Validierung] `scripts/checks/tests/factory-lock-134-tests.sh` ohne Befund: Werte für `awk`/`grep -E`
  stammen nur aus festen Listen im Skript, Pfade gequotet. Keine Secrets, keine neuen Dependencies, keine Ausgaben mit
  Interna; die Sperre `Read(.env*)` gilt auch für die Sub-Agenten.

## Ergebnis
PASSED
