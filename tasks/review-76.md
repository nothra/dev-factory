# Review: Task 76

Drei Runden (Logik, Code-Qualität, Architektur) gegen `git diff origin/main...HEAD`. Keine eigene Spec: Maßstab sind
Issue #76 und `tasks/task-76-status-checkboxen-gate.md` (AK1–AK4).

## Kritische Findings (müssen behoben werden)
- [ ] .claude/commands/pr-shepherd.md:117-125 – Schritt 6.1 verlangt, `task-checkboxes-check.sh` **vor** dem Setzen von `Fertig / PR erstellt` grün zu sehen; zu diesem Zeitpunkt ist genau dieser Haken offen, das Gate also immer rot. Ein wörtlich folgender Agent löst bei jedem Lauf einen Interrupt aus und merged nie. Reihenfolge: Haken + Notiz setzen → Gate lokal prüfen → committen. Kein Test deckt die Reihenfolge ab.

## Wichtige Findings (sollten behoben werden)
- [ ] .github/workflows/factory-ci.yml:51-59 – `task-checkboxes` ist kein Required Check in `protect-main` (per `gh api` geprüft): ein roter Check ergibt `UNSTABLE`, `gh pr merge --auto` merged trotzdem. AK2 ist in der Task-Datei als `[x]` markiert, wirkt serverseitig aber nicht. Entweder Ruleset + ADR-029-Nachtrag (Präzedenz ADR-041) oder AK2 ehrlich als „beratend bis Required“ kennzeichnen und Folge-Issue anlegen.
- [ ] .claude/commands/pr-shepherd.md:101-106 / factory-ci.yml:21-22 – `gh pr ready` in Schritt 5b feuert `ready_for_review` auf einem Head, auf dem `Fertig / PR erstellt` noch offen ist → jeder Shepherd-Lauf erzeugt einen sicher roten Check-Run. `gh pr ready` erst nach dem Push der Abschlussnotiz, oder die Folge dokumentieren; die Task-Notiz „Gate läuft auf dem finalen Head“ stimmt nur für den zweiten Lauf.
- [ ] scripts/run-pipeline.sh:862-866, docs/factory/OPERATING.md:340-342 und :401-408 – Bei `PR_SHEPHERD=false` und im manuellen Weg setzt niemand `Fertig / PR erstellt`; OPERATING §2.2 sagt noch „vor `/pr-shepherd` alle Haken inkl. `Fertig / PR erstellt`“, widerspricht damit dem neuen Schritt 6.1 und nennt das Gate nicht.
- [ ] docs/factory/OPERATING.md:444 – Interrupt-Tabelle nennt als Auslöser von `INCOMPLETE_OUTCOME` nur `run-pipeline.sh`; neu löst ihn auch `/pr-shepherd` Schritt 6.4 aus.
- [ ] .claude/commands/pr-shepherd.md:143-150 – Endzustands-Prüfung dupliziert `scripts/lib/verify-final-state.sh:85-119` (isDraft/state/autoMergeRequest) als jq-Einzeiler im Skill-Text; zwei Definitionen von „Endzustand“ driften. Skill sollte die Lib (dünner Wrapper) aufrufen.
- [ ] scripts/start-work.sh:398 – Vorlagen-Platzhalter `- [ ] GIVEN ... WHEN ... THEN ...` bleibt offen, wenn `/requirements` ihn nicht ersetzt (requirements.md:32 sagt nur „eintragen“) → Gate rot bei fachlich fertigem PR.
- [ ] scripts/checks/tests/run-tests.sh (Block #76, AK1-Schleife) – Guard prüft nur, dass ein Haken in *irgendeinem* Skill steht, nicht beim zuständigen; nur implement/review sind gebunden. Tabelle Haken → Skill-Datei (7 Paare) statt Schleife + Einzel-Asserts.
- [ ] .github/workflows/factory-ci.yml:21-22, CHANGELOG.md – `types: [..., ready_for_review]` auf Workflow-Ebene startet beim Draft-Wechsel *alle* Factory-Jobs neu (ausgeliefert, trifft jeden Konsumenten). Mindestens im CHANGELOG benennen; besser teure Jobs per `if:` ausnehmen oder das Gate in einen eigenen Workflow legen.

## Nitpicks (optional)
- [ ] scripts/checks/task-checkboxes-check.sh:40 – `grep … || continue` wertet Exit 2 (unlesbar) wie „kein Treffer“ → fail-open (mit `chmod 000` nachgewiesen). Exit 1 und 2 trennen.
- [ ] scripts/checks/task-checkboxes-check.sh:19 – Muster findet `+ [ ]`, `1. [ ]`, `-  [ ]`, `> - [ ]` nicht, trifft aber `- [ ]` in Fenced Codeblöcken; als bekannte Grenze dokumentieren.
- [ ] scripts/checks/task-checkboxes-check.sh:23 – Branch-Regex fail-open bei `fix/76`, `Fix/76-x`, detached HEAD; durch `start-work.sh` gedeckt, im Kopfkommentar erwähnen.
- [ ] scripts/checks/task-checkboxes-check.sh:42-43 – `echo` mit Fremdinhalt; `printf '%s\n'` (bash-gotchas § 20).
- [ ] .claude/commands/codify.md:115-116, review.md:111, security-review.md:61 – uneinheitliche Pfadform der Task-Datei (`$ARGUMENTS-*.md` / `<id>-*.md` / „in der Task-Datei“).
- [ ] scripts/checks/tests/run-tests.sh (Block #76) – `ready_for_review`-Check läuft über die ganze `factory-ci.yml`, nicht über den `pull_request:`-Block.
- [ ] scripts/checks/completion-check.sh:27 – anderes Muster (`^- \[ \]`) als das Gate; Muster teilen.
- [ ] CHANGELOG.md – Gate/CI-Job unter „Neu“ statt „Behoben“; Konsumenten-Hinweis um laufende PRs, Nicht-Status-Checkboxen und Branches ohne `<typ>/<zahl>-` ergänzen.

## Positives
- Echter Mutationsbeleg: Vorbedingung „genau die Musterzeile ersetzt“, dann derselbe rote Fall gegen den Mutanten; dazu Präfix-Kollisionstest (Task 7 gegen 76/77/78).
- AK1-Drift-Guard liest die Status-Haken direkt aus der Vorlage in `start-work.sh`; neue Haken ohne Skill fallen automatisch auf.
- Gate und Job folgen dem Schwester-Muster `pr-closes-keyword-check.sh`/`pr-closes-issue` (Eingabe über `env:`, injection-sicher; `chore/factory-update` ohne Sonderregel grün); Schritt 6.4 ist fail-closed und deterministisch.

## Empfehlung
NEEDS_REWORK
