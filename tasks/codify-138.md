## Codify-Report: Task 138

### Neue Regeln hinzugefügt
- `docs/factory/lessons/factory-workflow.md` + Zeile in `lessons/INDEX.md` – „Neue Datei mit gemeinsamem Namenspräfix:
  Glob-Verweise mitprüfen" – wegen: `factory-test.md` erweiterte das Muster `factory-*`; `OPERATING.md` (Interrupt
  `SUBAGENT_UNAVAILABLE`) beschrieb dadurch den falschen Kreis, erst Review-Runde 4 fand es.
- `docs/factory/OPERATING.md` (Zeile 440): Verweis auf `factory-review-*.md` bzw. `factory-security.md` eingeengt –
  die Drift entstand durch diesen PR, deshalb hier behoben statt als Kleinfund.

### Keine Änderungen nötig
- Patch-Workflow (Guards rot bis zum Apply, Mutationsbelege auf Wegwerf-Kopie, Circuit Breaker bei blockiertem
  `git apply`): steht bereits in `factory-workflow.md` (Patch-Zeilen aus nothra/tch-gastro-services#91/#212, Factory-Task #45).
- Isolations-Eingangskanäle, Platzhalter und „bewusst nicht umgesetzt“: Lessons aus Factory-Task #134 decken es ab.
- awk-Extraktion mit fail-closed-Negativtest: Lesson zu `awk`-extrahierten Funktionsrümpfen existiert.
- Security-Review: keine Findings, Hinweise betreffen Bestehendes (Werkzeug-Grenze nur per Anweisung, `git add -A`);
  Härtung per Pfad-Hook ist in ADR-072 als bewusster Tradeoff benannt.

### Empfehlung für nächste Features
- Lauf-Kennung (Datum/HEAD-SHA) im Nachweis `## Testunabhängigkeit` und eine Pfadgrenze für `factory-test` gehören zum
  Gate #137 bzw. zur Auswertung #140; beide Issues existieren, kein neues Issue nötig.
- Offene Nitpicks aus Review 4 (Mehrlauf-Nachweis, `git add -A` im Aufrufer, Teil-Fehlschlag des Sub-Agenten) liegen
  unterhalb der Schwelle und werden mitgenommen, sobald `test.md` ohnehin angefasst wird.
