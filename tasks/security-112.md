# Security Review: Task 112

Geprüft: `git diff origin/main...HEAD` (Code: `scripts/lib/tier-select.sh`, `scripts/run-pipeline.sh`,
Tests, Config-Kommentare, Doku, `tasks/patch-112.diff`).

## Kritische Findings (Blocker)
Keine.

## Wichtige Findings
Keine.

## Hinweise
- [x] Command/Injection: `select_max_turns` und `_max_turns_floor` verarbeiten Werte nur über `case` mit
  Ziffern-Muster (`*[!0-9]*`), danach über `[ -gt ]`/`[ -ge ]` und `printf '%s'`. Kein `eval`, keine
  unquotierte Expansion, kein Shell-Aufruf mit Config-Inhalt. Nicht-numerisches Grundbudget fällt auf das
  Stufen-Budget zurück (F1), ohne stderr-Ausgabe.
- [x] Secrets/Daten: keine Credentials, Tokens oder personenbezogenen Daten im Diff; `tasks/telemetry-112-*.csv`
  ist personenfrei (Factory-ADR-049).
- [x] Dependencies: keine neuen.
- [x] Fail-Safe: Die Untergrenze kann das Budget nur anheben, nie senken; die harte Obergrenze 80 bleibt im
  Gate (Regel 4b), `MAX_TURNS` aus der Umgebung hat weiter Vorrang (AK9). Ein höheres Budget ist ein
  Kostenaspekt, kein Sicherheitsrisiko.
- [x] Patch-Workflow: `.claude/commands/configure-factory.md` ist nur als `tasks/patch-112.diff` geändert (reine
  Doku-Änderung, kein ausführbarer Inhalt).

## Ergebnis
PASSED
