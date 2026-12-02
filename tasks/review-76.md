# Review: Task 76

Iteration 3 von 3 (Circuit Breaker erreicht): drei Runden gegen `git diff origin/main...HEAD` (Stand `3fcf3b6`).
Maßstab: Issue #76 und `tasks/task-76-status-checkboxen-gate.md`.

Iterationen 1 und 2: alle Findings behoben (Runde 1 und 3 bestätigen das je Finding am Code; `gh pr checks --json
name,bucket` und der `env.CHECK_NAME`-Filter live gegen gh 2.96.0 geprüft). Bewusst offen: `task-checkboxes` als Required
Check trägt ein Mensch nach dem Merge ein (OPERATING §0.8). Runde 1 (Logik) und Runde 3 (Architektur): APPROVED.

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)
- [ ] scripts/checks/tests/run-tests.sh (Block #76, `wait_76`) / scripts/checks/pr-check-wait.sh – Die Warte-Tests nutzen einen gh-Stub, der seine Argumente ignoriert und immer dieselbe Ausgabe liefert. Fünf Mutanten überleben alle sechs Warte-Assertions: kein Wiederholen (`tries=1`), Namensfilter entfernt, `grep -qx` → `grep -q`, `sleep` entfernt, falscher Check-Name. Gefährlich ist der fehlende Filter: jeder andere bestandene Check (z. B. `lint`) machte das Skript grün, obwohl `task-checkboxes` nur `skipping` zeigt – fail-open genau an dem Zeitfenster, das das Skript schließen soll. Fix (~10 Zeilen): Stub wendet den `-q`-Ausdruck mit `jq -r` auf eine JSON-Fixture mit mehreren Checks an; Fall `lint`=pass + `task-checkboxes`=skipping → rot; Zähler-Stub „1. Aufruf skipping, 2. pass" → grün.

## Nitpicks (optional)
- [ ] scripts/checks/pr-check-wait.sh:32-41 – `pass` wird vor `fail|cancel` geprüft (bei mehreren Zeilen gleichen Namens fail-open); Kommentar „eine Zeile je Lauf" trifft nicht zu (gh dedupliziert auf den neuesten Lauf).
- [ ] .claude/commands/pr-shepherd.md 6.6 / scripts/checks/final-state-check.sh:16 – bei Exit 2 (Lib nicht ladbar) steht die Meldung nur auf stderr, der Interrupt lautet „Endzustand nicht erreicht: " ohne Grund.
- [ ] scripts/checks/pr-check-wait.sh:20-21, docs/factory/OPERATING.md (Zeile `CI_FAILURE`) – festes Timeout 5 min; Runner-Stau oder fehlender Workflow enden als `CI_FAILURE`, ohne Hinweis in der Tabelle auf „nicht gelaufen / Timeout" und `FACTORY_CHECK_WAIT_TRIES`.
- [ ] scripts/checks/tests/run-tests.sh (Block #76) – Exit 2 von `final-state-check.sh` ungetestet (Lauf ohne Lib-Kopie im `MUTROOT_76`).
- [ ] scripts/checks/tests/run-tests.sh (Block #76) – bug-fix-Test prüft nur die Abwesenheit der alten Formulierung; positiver Anker auf die neue Regel fehlt.
- [ ] scripts/checks/pr-check-wait.sh:18 – Usage-Meldung ohne Präfix `pr-check-wait:`.
- [ ] docs/factory/OPERATING.md §0.8 – knapper als §0.7 (UI-Hinweis „Name eintippen", „enforcement/bypass/strict/merge unverändert", Verweis aufs ADR).
- [ ] docs/factory/OPERATING.md:698 – Anker von §0.8 nicht per Test festgenagelt (analog #72 für §0.7).
- [ ] docs/factory/OWNERSHIP.md:66-67 – `final-state-check.sh` vor `factory-integrity-check.sh` (nicht alphabetisch).
- [ ] scripts/checks/pr-check-wait.sh – einziges Skript unter `scripts/checks/` ohne `-check.sh`-Endung; Umbenennen optional.
- [ ] (out-of-scope, bestand vorher) .github/workflows/factory-poll.yml – Stage 3 in Actions nutzt `GITHUB_TOKEN` (`pull-requests: read`): `gh pr ready` scheitert, und vom Token ausgelöste Events starten keine Workflows; trifft alle Required Checks, neu nur das explizite `CI_FAILURE`.

## Positives
- Alle Findings aus zwei Iterationen behoben und je am Code belegt; die Reihenfolge in `/pr-shepherd` Schritt 6 ist per Test mit „genau ein Vorkommen je Anker" abgesichert.
- `final-state-check.sh` hält eine einzige Definition von „Endzustand erreicht"; hermetischer Test mit bare origin, gh-Stub und Mutant (`pr_shepherd=false`).
- Zeitfenster „übersprungen = grün" konsistent an drei Stellen dokumentiert (Workflow, ADR-029-Nachtrag, Skill) und per Warte-Skript geschlossen.

## Nachreview nach Circuit Breaker (Commit `842c794`, Entscheidung des Menschen: „Fix + kurzes Nachreview")
Gezielt auf die Warte-Tests und die mitbehobenen Nitpicks. 0 kritisch, 0 wichtig. Von 13 Mutanten von `pr-check-wait.sh`
sind 11 rot. Überlebt haben `grep -q` (äquivalent) und ein fest verdrahteter Check-Name. Den letzten fängt seit dem Folge-Commit
ein Fall mit dem Argument `lint`; im selben Commit ist der Header-Kommentar angepasst. Offen bleibt bewusst ein Nitpick:
kein `HAS_JQ`-Guard im Stub. Die Suite nutzt `jq` auch an anderer Stelle ohne Guard, und ohne `jq` scheitert der Test laut.

## Empfehlung
APPROVED (nach Nachreview; Iteration 3 selbst: NEEDS_REWORK)
