# Review: Task 118

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)
- [ ] [architektur] `docs/factory/FACTORY.md:12` – Das Kernprinzip sagt wörtlich „Agenten rufen keine Bash-Pipelines auf". Seit diesem PR weist `.claude/commands/pipeline.md:20` eine Agenten-Session ausdrücklich an, `run-pipeline.sh` zu starten. Der Sinn des Prinzips bleibt gewahrt (das Skript orchestriert, AK118.10 verlangt den Start), aber die Ausnahme steht nirgends. Wichtig, weil `FACTORY.md` in jeder Session geladen und an Konsumenten ausgeliefert wird: Eine Session kann den Start mit Verweis auf das Kernprinzip ablehnen. Nachgeprüft: Der Wortlaut steht so in `FACTORY.md:12` und Factory-ADR-002, sinngemäß in Factory-ADR-004; eine Ausnahme nennt keine der drei Stellen. Ob eine Session den Start tatsächlich ablehnt, ist nicht erprobt. Vorschlag: in `FACTORY.md` einen Halbsatz ergänzen, etwa „Ausnahme: Auf Wunsch des Benutzers startet eine interaktive Session `run-pipeline.sh` über `/pipeline`; ein Skill innerhalb des Laufs nie." Der Dauerkontext hat dafür Platz (519 von 750 Zeilen, 27392 von 38000 Bytes).

## Nitpicks (optional)
- [ ] [logik] `.claude/commands/pipeline.md:20` – Für Läufe über 2 Stunden nennt der Skill ein höheres `BASH_MAX_TIMEOUT_MS`, gibt aber fest `timeout: 7200000` vor. Wörtlich befolgt endet der Lauf trotzdem nach 2 Stunden. Ergänzen, dass `timeout` dann auf den erhöhten Wert zu setzen ist. Patch-Workflow, die Datei ist für Agenten gesperrt.
- [ ] [qualitaet] `scripts/run-pipeline.sh:747` – `measure_process_metrics_on_exit` gibt zuerst die Abbruchzeile aus und sichert dann Telemetrie und Metriken; der Name nennt nur den letzten Teil. Vorschlag: `on_pipeline_exit`; vorher prüfen, ob Tests den Namen wörtlich suchen. In der Task-Datei bereits für `/refactor` vorgemerkt.
- [ ] [qualitaet] `scripts/run-pipeline.sh:863` – `PR_SHEPHERD` wird hier für die Statuszeile und in Zeile 877 für Phase 7 getrennt ausgewertet. Ein gemeinsames Prädikat hält Anzeige und Ablauf zusammen. In der Task-Datei bereits für `/refactor` vorgemerkt.
- [ ] [qualitaet] `scripts/run-pipeline.sh:157` – `finish_step` und `run_skill` (Zeile 469) setzen beide den Schrittbeginn. Der Kommentar in Zeile 468 erklärt nur den Aufruf in `run_skill`. Am Kopf von `finish_step` fehlt der Halbsatz, dass sein Aufruf für „Abschluss" und für Abbrüche zwischen zwei Schritten gebraucht wird.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-118-tests.sh:173` – Die Dry-Run-Fälle hängen von der Reihenfolge ab: Der Abbruchfall muss vor dem ersten echten Lauf stehen, der Erfolgsfall braucht dessen `APPROVED`-Report. Das ist kommentiert, bricht aber beim Umsortieren. Den Report je Fall ausdrücklich anlegen oder löschen.
- [ ] [qualitaet] `scripts/checks/tests/lib/assert-helpers.sh:240` – `_mk_pipe_repo` setzt vier globale Variablen des Aufrufers voraus, und `scaffold_310`/`commit_310` tragen als geteilte Helfer eine Issue-Nummer im Namen. Die Voraussetzung ist dokumentiert, das Namensmuster entspricht dem Bestand.
- [ ] [architektur] `docs/specs/spec-118-pipeline-statuszeile-zwischen-schritten.md:43` – Die Spec nennt `scripts/checks/tests/run-tests.sh` als Testort, die Tests stehen in `factory-lock-118-tests.sh`. Die Task-Datei begründet das; die Spec als dauerhafte Quelle sollte den echten Ort nennen.

## Out of Scope
- `.claude/commands/pipeline.md:60` und `:68-73` (logik, architektur): `NEEDS_FIXES: zurück zu Phase 1` und der Abschnitt „Circuit Breaker" entsprechen nicht dem Skript. Laut Spec ausgenommen und bereits in `docs/factory/kleinfunde.md` abgelegt; kein weiterer Eintrag nötig.

## Positives
- Beide wichtigen Findings der ersten Runde sind behoben: `pipeline.md` verlangt das höchste Zeitlimit, und die Einleitung beschreibt die Aufrufrichtung richtig.
- Die Statuszeile nach `/review` erscheint erst nach Verdict-Auswertung und `circuit_breaker_check`; jede Zeile nennt den Schritt, der tatsächlich folgt.
- Die Abbruchzeile nutzt den vorhandenen EXIT-Trap statt eines zweiten. Der Exit-Code wird vorher gesichert, die Ausgabe ist mit `|| true` geschützt.
- `format_duration`, `print_step_status`, `begin_step` und `finish_step` sind klein, sprechend benannt und brauchen keine neue Abhängigkeit.
- Die Tests vergleichen ganze Ereignisfolgen echter Skriptläufe, und eine Mutation belegt, dass fehlende Zeilen auffallen.
- Die Test-Helfer sind in die gemeinsame Lib umgezogen statt kopiert; `CHANGELOG.md` und `OPERATING.md` sind nachgezogen.
- Geprüft in diesem Review: Testgruppe #118 auf macOS 50 grün, 0 rot; `ownership-check.sh` grün (Perspektive architektur); `import-context-limit-check.sh` grün. Volle Suite, Projekt-Suite und Linux-Lauf liefen in diesem Review nicht.

## Empfehlung
NEEDS_REWORK
