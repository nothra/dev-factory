# Review: Task 118

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)

Keine.

## Nitpicks (optional)
- [ ] [logik, architektur] `.claude/commands/pipeline.md:20` – Für Läufe über 2 Stunden nennt der Skill ein höheres `BASH_MAX_TIMEOUT_MS`, gibt aber fest `timeout: 7200000` vor. Wörtlich befolgt endet der Lauf trotzdem nach 2 Stunden. In Zeile 23 ergänzen: „; setze `timeout` dann auf den erhöhten Wert". Nitpick, weil der Skill für diesen Fall auch den Start im eigenen Terminal nennt. Nur von Hand möglich (`.claude/**` gesperrt), in der Task-Datei vermerkt. Die Perspektive architektur kannte diesen Punkt aus dem Report der Vorrunde (siehe „Einschränkungen").
- [ ] [qualitaet] `scripts/run-pipeline.sh:748` – `measure_process_metrics_on_exit` gibt auch die Abbruchzeile aus und sichert die Telemetrie; der Name nennt nur die Metriken. Vorschlag: `on_pipeline_exit`; vorher prüfen, ob Tests den Namen wörtlich suchen. In der Task-Datei für `/refactor` vorgemerkt.
- [ ] [qualitaet] `scripts/run-pipeline.sh:864` – `PR_SHEPHERD` wird hier für den angekündigten Nachfolger und in Zeile 878 für den tatsächlichen Start getrennt ausgewertet. Laufen beide auseinander, nennt die Statuszeile den falschen Schritt. Durch Tests abgedeckt, deshalb optional. In der Task-Datei für `/refactor` vorgemerkt.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-118-tests.sh:115` – In `events_118` hängt die Rückreferenz `\4` (Nachfolger) an der Gruppe, die in `dur` steckt. Ein Halbsatz im Kommentar schützt spätere Änderungen am Dauer-Muster.
- [ ] [architektur] `docs/factory/FACTORY.md:13` – Die Ausnahme vom Kernprinzip steht nur hier und im CHANGELOG, ihre Begründung in keinem ADR; Factory-ADR-002 zitiert das Prinzip weiter ohne Ausnahme. Nitpick, weil die Orchestrierung im Skript bleibt und die Task-Datei die ADRs bewusst unverändert lässt. Ein kurzer Nachtrag mit dem Warum genügt.

## Out of Scope
- [logik, qualitaet, architektur] `.claude/commands/pipeline.md:50` und `:56`: „Lücken schließen, nochmal" und „Refactoring rückgängig, eskalieren" entsprechen nicht dem Skript, `quality_gate` endet in beiden Fällen mit Exit 1 (nachgeprüft in `scripts/run-pipeline.sh:604-620`). Im bestehenden Eintrag zu `/pipeline` in `docs/factory/kleinfunde.md` ergänzt.

## Einschränkungen
- Die Perspektive architektur sah durch einen zu breiten `grep` Auszüge aus dem Report der Vorrunde und aus `## Review-Findings` der Task-Datei. Betroffen sind das `BASH_MAX_TIMEOUT_MS`-Finding, das behobene Kernprinzip-Finding und der Verweis auf den Kleinfund.
- Geprüft in diesem Review: Testgruppe #118 auf macOS 51 grün, 0 rot; `import-context-limit-check.sh` grün (Perspektive architektur). Die volle ausgelieferte Suite, die Projekt-Suite und ein Linux-Lauf liefen in diesem Review nicht.

## Positives
- Das wichtige Finding der zweiten Runde ist behoben: `FACTORY.md` erlaubt den Start über `/pipeline` als eng gefasste Ausnahme und schließt Skills innerhalb des Laufs aus.
- `finish_step` steht erst nach Gates, Verdict-Auswertung und `circuit_breaker_check`; ein Abbruch erzeugt keine Zeile „abgeschlossen".
- Die Abbruchzeile nutzt den vorhandenen EXIT-Trap. Eine Stelle deckt alle Abbruchpfade ab, der Exit-Code bleibt erhalten.
- `format_duration`, `print_step_status`, `begin_step` und `finish_step` sind klein, klar benannt und brauchen keine neue Abhängigkeit.
- Die Tests vergleichen ganze Ereignisfolgen echter Skriptläufe samt Rework, Dry-Run, PR Shepherd und fünf Abbruchursachen; eine Mutation belegt ihre Wirksamkeit.
- Die Test-Helfer sind in die gemeinsame Lib umgezogen statt kopiert; `OPERATING.md` und `CHANGELOG.md` sind nachgezogen.

## Empfehlung
APPROVED
