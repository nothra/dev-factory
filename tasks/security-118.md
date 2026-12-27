# Security Review: Task 118

## Isolation
- Perspektive security: Sub-Agent factory-security

## Kritische Findings (Blocker)

## Wichtige Findings

## Hinweise
- [ ] [Sensitive Data] Die Konsolen-Ausgabe von `run-pipeline.sh` enthält die OTEL-Rohdaten mit `user.email`:
  `telemetry_capture` (`scripts/run-pipeline.sh:180-186`) reicht sie an stdout durch, der EXIT-Trap löscht nur das Roh-Log.
  Das bestand vor dem PR. Neu ist, dass `.claude/commands/pipeline.md:20-26` die Session diese Ausgabe im Hintergrund
  verfolgen lässt; die Daten können so in der Ausgabedatei des Werkzeugs und im Sitzungskontext landen. Kein Blocker: Es
  sind lokale Daten desselben Benutzers, ins Repo gelangt nichts (`*.tmp.txt` ist ignoriert). Als Kleinfund abgelegt.
- [ ] [Injection] Dieselbe Ausgabe enthält Freitext der Skill-Läufe und Gates. `pipeline.md` sagt nicht, dass dieser Text nur
  Daten sind, und eine Zeile im Statusformat ist nicht von einer echten zu unterscheiden. Kein Gate wertet die Statuszeilen
  aus, ein Angriffsweg ist nicht belegt. Mit dem ersten Punkt zusammen als Kleinfund abgelegt.

## Nachprüfung
- Kritische oder wichtige Behauptungen, die nachzuprüfen wären, gab es nicht.
- Testgruppe `factory-lock-118-tests.sh` ausgeführt (macOS): 58 grün, 0 rot. Sie belegt den erhaltenen Exit-Code bei Abbruch
  in jedem Schritt und bei scheiternder Ausgabe sowie den unveränderten Circuit Breaker.
- `user.email` steht im Roh-Log eines Laufs dieser Task (nur gezählt); `run-pipeline.sh:536-538` leitet genau diesen Strom
  durch `telemetry_capture`.
- Nicht ausgeführt: ein eigenes Repro zu bösartigem `SECONDS` aus der Umgebung, abweichenden `PR_SHEPHERD`-Werten und
  geschlossenem stdout (nicht freigegeben). Beim Lesen des Diffs ergab sich dazu kein Befund.

## Ergebnis
PASSED
