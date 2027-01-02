# Review: Task 171

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)
Keine.

## Wichtige Findings (sollten behoben werden)
- [ ] [logik, architektur] `scripts/run-pipeline.sh:451` (mit `scripts/raise-interrupt.sh:24` und `.claude/commands/pr-shepherd.md:45,62,79,92,120,136,157`) – Beim Interrupt-Stopp in `/pr-shepherd` widersprechen sich zwei aufeinanderfolgende Anweisungen.
  - **Ursache:** Keiner der sieben ausformulierten `raise-interrupt.sh`-Aufrufe im Skill übergibt das vierte Argument (Aktion). Es greift der Default „/architecture ausführen, dann Pipeline neu starten“.
  - **Wirkung:** `interrupt-check.sh` gibt diesen Default aus (Zeile 38) und schreibt ihn in den Blocker-Eintrag der Task-Datei (Zeile 44). Direkt darunter meldet `print_resume_hint` „kein neuer Pipeline-Lauf nötig“. In der Task-Datei bleibt nur die falsche Anweisung stehen.
  - **Testlücke:** Der `claude`-Stub übergibt eine eigene Aktion („CI reparieren“, `scripts/checks/tests/factory-lock-171-tests.sh:81`), was der echte Skill nicht tut. Der Widerspruch bleibt dadurch unentdeckt.
  - **Priorität:** AK5 ist dem Wortlaut nach erfüllt, sein Zweck (E3: Fortsetzen ohne neuen Pipeline-Lauf) aber bei jedem dieser Interrupts unterlaufen. Kein falsches Gate-Ergebnis, daher nicht kritisch.
  - **Vorschlag:** In `pr-shepherd.md` je Aufruf eine passende Aktion mitgeben (wie in `/review`), auch für die nur beschriebenen Aufrufe (`PUSH_GATE_BLOCKED`, abgelehnter Befehl). Dazu ein Testfall, der „Pipeline neu starten“ für den Skill-Aufruf ausschließt.
  - **Nachprüfung:** nicht nachgeprüft per Repro (Ausführung nicht freigegeben); Aufrufe, Default und Ausgabe sind im Code nachgelesen und stimmen mit der Beschreibung überein.

## Nitpicks (optional)
- [ ] [logik] `.claude/commands/pr-shepherd.md:167` – „Nur die hier dokumentierten Befehle nutzen“ passt nicht zu zwei Schritten davor: Review-Kommentare lesen und Log-Auszug der roten CI. Für beides nennt der Skill keinen Befehl (z. B. `gh pr view --comments`, `gh run view --log-failed`).
- [ ] [logik] `scripts/run-pipeline.sh:457-460` – Der Hinweis erscheint auch, wenn der PR schon gemergt ist (Arbeitsbaum nicht sauber oder Interrupt trotz `MERGED`). Ein erneutes `/pr-shepherd` könnte dann auf den gemergten Branch committen. Entspricht dem Wortlaut von AK5; der Skill könnte bei `MERGED` früh enden.
- [ ] [architektur] `docs/factory/OPERATING.md` Abschnitt 3, „Ausnahme `/pr-shepherd`“ – Erwähnt nur das gitignorete Sentinel. Ein Interrupt ändert auch `tasks/interrupt-log.jsonl` und die Task-Datei; war der PR schon gemergt, bleibt der Arbeitsbaum dadurch unsauber und der Endzustand gilt als nicht erreicht.
- [ ] [qualitaet, architektur] `scripts/run-pipeline.sh:458` – `print_resume_hint` hängt an der globalen Variable `CURRENT_STEP` (Anzeigetext der Statuszeilen), während `run_skill` in Zeile 615 `$skill` prüft. Den Skill-Namen übergeben oder die Abhängigkeit im Kommentar nennen.
- [ ] [qualitaet] `scripts/run-pipeline.sh:465` – Die Branch-Ermittlung steht wortgleich in Zeile 932, ein kleiner Helfer hielte sie an einem Ort.
- [ ] [qualitaet] `scripts/run-pipeline.sh:445-446` – Der Kommentar zählt die Aufrufstellen auf und veraltet mit jeder weiteren; Zeile 446 ist zudem überlang.
- [ ] [qualitaet] `scripts/run-pipeline.sh:615-624` – `run_skill()` ist schon rund 150 Zeilen lang und bekommt einen weiteren skill-spezifischen Zweig. Die Auswertung des gescheiterten Versuchs ließe sich in `/refactor` herausziehen (die Länge selbst ist vorbestehend).
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-171-tests.sh:181-182` – Dem AK6-Fall „Interrupt in `/refactor`“ fehlt eine Positivkontrolle: Er bleibt grün, wenn gar kein Interrupt ausgelöst wird. `assert_calls_171 1` und die Prüfung auf `[INTERRUPT]` ergänzen.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-171-tests.sh:65-68` – Der Kopfkommentar von `mk_repo_171` erklärt `STUB_DIRTY_171` nicht.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-171-tests.sh:145` – `STUB_RC_171=1` ist nur ein Platzhalter mit dem Default-Wert; ein kurzer Kommentar genügt.
- [ ] [qualitaet, architektur] `docs/factory/OPERATING.md:123` – Absatz nach dem Einschub nicht neu umbrochen, die Zeile ist überlang.

## Positives
- `verify_final_state` wird unverändert wiederverwendet: Die Definition des Endzustands bleibt an einer Stelle, unklare Lagen (`gh`-Fehler, unsauberer Arbeitsbaum) bleiben fail-closed.
- Die Reihenfolge Interrupt, Endzustand, Retry stimmt und gilt auch nach dem dritten Versuch (AK2, AK4). Andere Skills sind sauber abgegrenzt und mit `/refactor` gegengeprüft (AK6).
- Die Tests fahren echte Pipeline-Läufe und decken auch schwierige Lagen ab (gelöschter Remote-Branch, `gh` nicht erreichbar, Interrupt bei Exit 0). Die Perspektiven logik und qualitaet haben die Testgruppe ausgeführt: 62 grün, 0 rot. Die volle Suite lief in diesem Review nicht.
- Je Versuch nennt die Ausgabe den konkreten Grund. CHANGELOG, OPERATING, ADR-Nachtrag und `@reason` sind im selben PR nachgezogen.

## Empfehlung
NEEDS_REWORK
