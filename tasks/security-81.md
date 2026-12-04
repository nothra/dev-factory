# Security Review: Task 81

Geprüft: `git diff origin/main...HEAD` (Stand `85e4aa8`, 2026-12-04) – Stage-3-Regel in sechs Skill-Texten
(`.claude/commands/{implement,review,test,refactor,security-review,codify}.md`), Guard-Testblock „#81" in
`scripts/checks/tests/run-tests.sh`, Doku (`OPERATING.md`, `CHANGELOG.md`, Spec, Task, Review-Report),
eine Zeile in `tasks/interrupt-log.jsonl`. Gegengelesen: `scripts/raise-interrupt.sh` (Ziel der neuen Regel).

## Kritische Findings (Blocker)
_keine_

## Wichtige Findings
_keine_

## Hinweise
- [ ] [Injection / Defense-in-Depth] Die Regel steht jetzt in sechs statt zwei Skills, darunter `/review` und
  `/security-review`. Beide lesen fremden Diff-Inhalt. Der Platzhalter `"<Grund>"` / `"<Aktion des Menschen>"` steht in
  **doppelten** Anführungszeichen. Kopiert ein Agent Diff-Text mit `$(…)` oder Backticks wörtlich in den Grund, würde die
  Shell ihn beim Aufruf auswerten. Das Muster gab es schon vorher (`pr-shepherd.md`, `implement.md`); dieser PR verbreitet
  es nur. Ausnutzbar wäre es nur, wenn der Agent Fremdtext wörtlich übernimmt (ein hypothetischer Auslöser, kein Secret-/Auth-Pfad).
  Deshalb ist das kein Issue (ADR-043), sondern ein Eintrag in `docs/factory/kleinfunde.md`
  („Interrupt-Platzhalter `"<Grund>"` in doppelten Anführungszeichen"). `raise-interrupt.sh` selbst behandelt die
  Argumente sauber: im Sentinel als Daten, im Log per `json_escape`.
- [ ] [Test-Hygiene] `TMP_81="$(mktemp -d)"` wird nicht auf Erfolg geprüft. Schlägt `mktemp` fehl, zielen
  `rm -rf "$TMP_81/mut"` und die Kopien auf `/mut` bzw. `/…`. Das entspricht dem bestehenden Muster der Suite (`TMP_43`, `TMP_76`).
  Folge wären rote Tests, kein Datenverlust außerhalb eines nicht existierenden `/mut`. Kein Handlungsbedarf in diesem PR.
- [x] [Secrets / Logs] Keine Credentials, Tokens oder personenbezogenen Daten im Diff. Die neue Zeile in
  `tasks/interrupt-log.jsonl` enthält nur Task-ID, Typ und Sachtext. Die Telemetrie-Rohdatei
  `tasks/telemetry-raw-81-*.tmp.txt` ist nicht getrackt.
- [x] [Command Injection im Guard] `pipeline_skills_81` lässt nur `[a-z][a-z-]*` als Skill-Namen durch. Damit kann
  `$2/$skill.md` weder Pfad-Traversal noch Glob-Sonderzeichen enthalten. Das unquotierte `for skill in $skills`
  ist durch diese Zeichenklasse unkritisch. `awk -v anchor=…` bekommt ein festes Literal.
- [x] [Fail-closed] Der Guard wird bei leerer Skill-Liste, fehlender `run-pipeline.sh` und fehlender Command-Datei rot,
  jeweils mit eigenem Test. Es gibt keinen stillen Grün-Pfad.
- [x] [Dependencies] Keine neuen Abhängigkeiten (nur `grep`, `sed`, `awk`, `sort`, `cp`, `mktemp`).
- [x] [Error Handling] Keine internen Details nach außen. Der Guard nennt nur Skill-Namen und Grund.

## Ergebnis
PASSED
