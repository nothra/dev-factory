# Review: Task 118

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)
- [ ] [logik, architektur] `.claude/commands/pipeline.md:20` – Die Anweisung „im Hintergrund starten" nennt kein Zeitlimit. Das Bash-Werkzeug beendet Hintergrundbefehle ohne `timeout` nach 10 Minuten, höchstens sind 2 Stunden erlaubt (mehr nur über `BASH_MAX_TIMEOUT_MS`). Schon das Beispiel in Zeile 24 zeigt `gesamt 18m03s`: Eine Session, die dem Skill wörtlich folgt, bricht einen normalen Lauf mitten in einem Schritt ab, und für einen Abbruch per Signal sichert die Spec keine Abbruchzeile zu. Wichtig, weil AK118.10 damit nur dem Wortlaut nach erfüllt ist. Nachgeprüft: Ein `sleep 20` im Hintergrund mit `timeout` 3000 wurde bei Ablauf des Limits beendet; die Werte 10 Minuten und 2 Stunden stammen aus der Werkzeugbeschreibung. Vorschlag: das höchste zulässige `timeout` (7200000 ms) verlangen und für längere Läufe den Start im eigenen Terminal oder ein höheres `BASH_MAX_TIMEOUT_MS` nennen. Patch-Workflow, die Datei ist für Agenten gesperrt.
- [ ] [logik, architektur] `.claude/commands/pipeline.md:4` – Die Einleitung sagt, der Skill werde „primär von `scripts/run-pipeline.sh` aufgerufen". Seit diesem PR startet umgekehrt der Skill das Skript (Zeile 20); wörtlich gelesen entsteht ein Zirkel. Nachgeprüft: `run-pipeline.sh` ruft `/pipeline` nirgends auf. Einstufung: logik Nitpick, architektur Wichtig; es gilt die höhere Stufe, weil der Widerspruch erst durch diesen PR entsteht und das Verhältnis zum Kernprinzip „Agenten rufen keine Bash-Pipelines auf" (`docs/factory/FACTORY.md`) offen bleibt. Vorschlag: „Einstieg aus einer interaktiven Session: startet `scripts/run-pipeline.sh` und gibt dessen Statuszeilen weiter; die Orchestrierung bleibt im Skript." Im selben Patch wie das erste Finding.

## Nitpicks (optional)
- [ ] [qualitaet, architektur] `scripts/run-pipeline.sh:468` – `run_skill` ruft `begin_step` auf, obwohl `finish_step` den Schritt schon begonnen hat. Beides ist nötig: der Aufruf in `run_skill` für den ersten Schritt und für den Neustart der Zeit nach der Telemetrie-Ernte, der in `finish_step` für „Abschluss" und für Abbrüche zwischen zwei Schritten. Ein kurzer Kommentar verhindert, dass jemand einen davon als doppelt entfernt.
- [ ] [qualitaet, architektur] `scripts/run-pipeline.sh:746` – `measure_process_metrics_on_exit` gibt jetzt auch die Abbruchzeile aus; Name und Kommentarblock („Prozess-Metriken") decken das nicht mehr ab. Ein neutraler Name wie `on_pipeline_exit` passt besser; Tests auf den alten Namen mitziehen. Kann in `/refactor`.
- [ ] [qualitaet] `scripts/run-pipeline.sh:862` – Die Bedingung `[ "${PR_SHEPHERD:-false}" = "true" ]` steht jetzt viermal im Hauptablauf. Eine kleine Prädikatfunktion würde das bündeln.
- [ ] [logik] `scripts/checks/tests/factory-lock-118-tests.sh:193` – Der Rework-Test prüft nur die Ereignisfolge. Dass jede Wiederholung ihre eigene Dauer trägt (AK118.3), belegt kein Rework-Lauf; der Code ist hier korrekt.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-118-tests.sh:30` – Zwei Prüfungen (hier und Zeile 249) hängen an den internen Namen `format_duration` und `print_step_status`; eine reine Umbenennung macht sie rot. Vertretbar, weil beide laut scheitern.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-118-tests.sh:41` – Die AK118.10-Prüfung sucht nur zwei Teilstrings und bliebe auch bei verneinter Formulierung grün. Den ganzen Anweisungssatz abgleichen; bietet sich zusammen mit dem ersten wichtigen Finding an.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-118-tests.sh:139` – `grep_in …` mit `[ $? -ne 0 ]; echo $?` ist eine schwer lesbare doppelte Verneinung. Ein Vergleich mit der leeren Folge über `assert_events_118` wäre klarer und zeigt bei Rot auch das Ist.
- [ ] [architektur] `docs/factory/OPERATING.md:294` – Das Betriebshandbuch beschreibt den Pipeline-Aufruf, erwähnt die Statuszeilen aber nicht. Ein Satz mit Beispielzeile genügt.
- [ ] [architektur] `scripts/checks/tests/run-tests.sh:6268` – Der Kommentar verweist auf `commit_310` „(oben, …#310-Block)"; die Funktion liegt jetzt in `scripts/checks/tests/lib/assert-helpers.sh`.

## Out of Scope
- `.claude/commands/pipeline.md:55` und `:63-68` (logik, architektur): `NEEDS_FIXES: zurück zu Phase 1` sowie `WIP:`-Commit und Stuck-Report im Circuit Breaker entsprechen nicht dem Skript. Die Spec schließt weitere Abweichungen aus; als Doku-Drift in `docs/factory/kleinfunde.md` abgelegt.

## Positives
- Die Statuszeile nach `/review` steht hinter der Verdict-Auswertung und `circuit_breaker_check`. Löst der Circuit Breaker aus, erscheint nur die Abbruchzeile.
- Die Abbruchzeile nutzt den vorhandenen EXIT-Trap und deckt damit alle regulären Abbruchpfade an einer Stelle ab. `$?` wird vorher gesichert, die Anzeige ist mit `|| true` abgesichert.
- `format_duration`, `print_step_status`, `begin_step` und `finish_step` haben je eine Aufgabe und sprechende Namen; keine neue Abhängigkeit (`SECONDS`, `date`, `printf`).
- Die Tests vergleichen ganze Ereignisfolgen echter Skriptläufe, die Abbruchursachen sind tabellengetrieben, und eine Mutation belegt die Zeilenausgabe.
- Die Test-Helfer sind in die gemeinsame Lib umgezogen statt kopiert; `CHANGELOG.md` ist gepflegt.
- Geprüft durch die Perspektive architektur: Testgruppe #118 auf macOS 48 grün, 0 rot, `ownership-check.sh` grün. Volle Suite, Projekt-Suite und Linux-Lauf liefen in diesem Review nicht.

## Empfehlung
NEEDS_REWORK
