## Codify-Report: Task 134

### Neue Regeln hinzugefügt
- `docs/factory/lessons/factory-workflow.md` „Isolation eines Prüfers: alle Eingangskanäle auf einmal aufzählen“ – wegen:
  Anchoring kam über drei Kanäle nacheinander zurück (alter Report gelesen, Report im Diff, `## Review-Findings` im Diff);
  ein vierter Kanal (Task-Datei als Prompt-Beilage von `run_skill()`) war nie Thema. Vier Review-Runden, Circuit Breaker.
- `docs/factory/lessons/factory-workflow.md` „Platzhalter in Skill-Texten beschreiben, nicht wörtlich nennen“ – wegen:
  der Satz „`$ARGUMENTS` ist die Task-ID“ wird unter Stage 3 durch die `sed`-Ersetzung in `run_skill()` sinnlos.
- `docs/factory/lessons/factory-workflow.md` „Isolierter Reviewer sieht ‚bewusst nicht umgesetzt‘ nicht“ – wegen:
  Begründungen standen nur in `## Review-Findings`, die der Reviewer seit ADR-071 nicht liest; dieselben Nitpicks kamen
  in jeder Runde wieder, einer stieg zu „Wichtig“ auf.
- `docs/factory/lessons/code-style.md` Rezidiv zu „Eine Erzwingungs-Behauptung ist eine Tatsachenbehauptung“ – wegen:
  „lesende Sub-Agenten“ trotz `Bash` in der Tool-Liste, in sieben Dateien kopiert.
- `docs/factory/lessons/factory-workflow.md` Nachtrag zu „Review-Sub-Agent kann eine falsche … Behauptung … ausgeben“ –
  wegen: erster Wortlaut der Nachprüfungs-Regel strich auch nicht nachprüfbare Funde (fail-open).
- `docs/factory/lessons/INDEX.md`: drei neue Zeilen mit Trigger, zwei Zeilen um Rezidiv/Nachtrag ergänzt.

Keine neue Guideline, keine `CLAUDE.md`-Regel, kein neuer Check: Die Kanäle der Isolation und den Diff-Ausschluss
bewachen schon die Guards in `factory-lock-134-tests.sh`; ein Gate für den Isolations-Nachweis ist #137, die harte
`Bash`-Grenze #136.

### Was gut funktioniert hat
- Den Stage-3-Lauf (AK14) mit einem Skript nachzubilden, das den Prompt wie `run_skill()` aufbereitet, lieferte je
  Runde einen echten Beleg mit Turn-Zahlen, ohne die ganze Pipeline zu starten.
- `/refactor` mit dem Beleg „sortierte Testnamen-Liste vorher/nachher gleich“ plus Gegenlauf der alten Fassung aus
  `HEAD` machte „kein neues Verhalten“ prüfbar.
- Mutationsbelege je Rework-Runde fingen jedes neue Guard-Paar; keiner war grün aus dem falschen Grund.

### Empfehlung für nächste Features
- Bei Isolations- oder „sieht X nicht“-Zusagen die Kanal-Liste schon in `/requirements` als AK führen.
- Patches unter `.claude/**` wendet der Mensch an oder gibt den exakten Befehl frei; ein Selbst-Anwenden ohne Freigabe
  blockiert der Auto-Mode-Klassifizierer (bekannt aus dem Patch-Workflow, hier nur bestätigt).
