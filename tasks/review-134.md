# Review: Task 134

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

_Keine._

## Wichtige Findings (sollten behoben werden)
- [ ] `.claude/commands/review.md:32` (ebenso `.claude/commands/security-review.md:19`, `.claude/agents/factory-review-*.md:22`, `.claude/agents/factory-security.md:22`, ADR-071 D3) – Der Diff-Befehl schließt die Reports früherer Runden aus, die Task-Datei aber nicht. Deshalb steht `## Review-Findings` mit allen Funden der Vorrunden weiter im Diff. Nachgeprüft: In der Ausgabe des vorgegebenen Diff-Befehls beginnt der Block der Task-Datei in Zeile 1442, `+## Review-Findings` folgt in Zeile 1552. Die Anweisung „Den Abschnitt `## Review-Findings` der Task-Datei liest du nicht“ lässt sich so nicht einhalten. Ab Runde 2 lesen die Perspektiven die Vorrunden-Funde beim Lesen des Diffs mit, also genau das Anchoring über Rework-Runden, das ADR-071 D3 ausschließen will. Vorschlag: `':(exclude)tasks/task-*.md'` in den Diff-Befehl aufnehmen (die Task-Datei kommt ohnehin als Pfad mit) und den Guard `DIFF_CMD_134` (`scripts/checks/tests/factory-lock-134-tests.sh:228`) nachziehen. Gefunden von: logik. **Priorität Wichtig:** Eine Kernzusage der Task (AK1, kein Anchoring) wird im Rework-Fall unterlaufen, der Lauf bricht aber nicht.
- [ ] `.claude/commands/implement.md:6` (gleicher Absatz in `bug-fix.md`, `test.md`, `refactor.md`) – Der Satz „In der Skill-Datei steht `$ARGUMENTS` für diese Task-ID.“ wird in Stage 3 sinnlos. `run_skill()` ersetzt vorher jedes `$ARGUMENTS` im Skill-Text durch die Task-ID (`scripts/run-pipeline.sh:457`, `sed "s/\$ARGUMENTS/${task_id}/g"`). Der aufrufende Agent liest dann „In der Skill-Datei steht `134` für diese Task-ID“. Der Sub-Agent liest die Datei von der Platte und findet dort den unersetzten Platzhalter. Die Erklärung fehlt also genau im automatisierten Lauf. Nachgeprüft am Code und am Skill-Text dieser Session, in dem der Platzhalter bereits durch `134` ersetzt war. Ein eigener `sed`-Repro war nicht freigegeben. Vorschlag: den Platzhalter umschreiben, ohne ihn wörtlich zu nennen, und den Guard in `factory-lock-134-tests.sh:219` mitziehen. Gefunden von: architektur. **Priorität Wichtig:** AK9 verlangt, dass der Delegations-Text stimmt, und in Stage 3 stimmt er nicht.
- [ ] `.claude/commands/review.md:61-63` und `.claude/commands/security-review.md:42-45` – Es fehlt eine Regel für den Fall, dass sich ein Fund nicht nachprüfen lässt. „Bestätigt sie sich nicht, kommt sie nicht in den Report“ unterscheidet nicht zwischen „Repro widerlegt die Behauptung“ und „Repro konnte nicht laufen“. Unter Stage 3 gibt die Allow-Liste weder `mktemp` noch freie Shell-Befehle frei, die Agent-Definitionen räumen das selbst ein. Ein Kritisch-/Wichtig-Fund, der mangels Repro wegfällt, kann die Empfehlung auf APPROVED bzw. PASSED kippen (fail-open). In diesem Lauf trat der Fall tatsächlich ein: Der `sed`-Repro zum Finding oben wurde abgelehnt. Vorschlag: Ein nicht nachprüfbarer Fund bleibt mit der Notiz „nicht nachgeprüft“ in seiner Stufe, gestrichen wird nur ein widerlegter. Gefunden von: logik. **Priorität Wichtig:** Das widerspricht dem Fail-closed-Grundsatz der Spec.

## Nitpicks (optional)
- [ ] `.claude/commands/security-review.md:7` und `:43` – Die Einleitung sagt, die Prüfung „darf nicht in deinem Kontext laufen“, „Zusammenführen“ verlangt dann eine eigene Gegenprobe. Offen bleibt, was mit einem Fund passiert, den nur der Koordinator findet. Ein Halbsatz würde reichen: „nur die Vorab-Prüfung“ bzw. „eigene Funde der Gegenprobe kennzeichnen“. (logik, architektur)
- [ ] `docs/factory/adr/071-skills-in-isolierten-sub-agenten.md:90` – D4 sagt, der aufrufende Agent bilde sich vor dem Start keine eigene Einschätzung. In Stage 3 hängt `run_skill()` aber die ganze Task-Datei samt `## Review-Findings` an den Prompt (`run-pipeline.sh:458`). Das ADR sollte diese Wechselwirkung nennen oder sie als Folgearbeit aufnehmen. (architektur)
- [ ] `docs/factory/adr/071-skills-in-isolierten-sub-agenten.md:26` – „validiert an Task 241“ ist ein unqualifizierter Verweis, richtig ist `nothra/tch-gastro-services#241` (Projekt-Regel „Referenzen qualifizieren“). (architektur)
- [ ] `factory.defaults.yml:86` (out of scope, Kleinfund) – `@reason` für `review` („Lese-Analyse über mehrere Personas“) beschreibt noch das alte Modell. (architektur)
- [ ] `.claude/agents/factory-review-*.md`, Abschnitt „Persona“ – Die Definitionen lassen die ganze `review-agent.md` lesen, also auch die Prüffragen der anderen Perspektiven. Das ADR nennt das als bewusste Entscheidung. Funde fließen so nicht hinein, nur Fragen. Hier nur zur Einordnung. (logik)
- [ ] `scripts/checks/tests/factory-lock-134-tests.sh:175-316` – Die Datei ist nach Runden gegliedert statt nach Themen, die Helfer `section_text_134`, `delegation_text_134` und `review_def_norm_134` stehen mitten in der Datei. Besser wären alle Helfer oben und je Thema ein Block. (qualitaet)
- [ ] `scripts/checks/tests/factory-lock-134-tests.sh:188,190,191,315` – Diese Negativ-Guards prüfen nur das Fehlen früherer wörtlicher Fehltexte und bleiben bei einer Umformulierung grün. Die Positiv-Guards decken die Anforderung bereits ab. Streichen oder als Regressionssperre kommentieren. (qualitaet)
- [ ] `scripts/checks/tests/factory-lock-134-tests.sh:203` – `^Accepted \(2026-12-19` hängt den Test an ein festes Datum, `^Accepted` reicht. (qualitaet)
- [ ] `scripts/checks/tests/factory-lock-134-tests.sh:98,115,124` (ähnlich 68, 70, 287, 302, 306) – Das wiederholte Muster `assert_true "$([ -n "$(line_of_134 …)" ]; echo $?)"` wäre mit einem Helfer `assert_line_134` lesbarer. (qualitaet)
- [ ] `.claude/commands/review.md:99` – Die Zeile ist deutlich länger als der übliche Umbruch bei rund 120 Zeichen. (qualitaet)
- [ ] `docs/factory/agents/review-agent.md:55` / `docs/factory/agents/security-agent.md:39` – Die beiden „Tools“-Abschnitte beschreiben dieselbe Tool-Grenze unterschiedlich. Ein gemeinsamer Wortlaut wäre leichter gleich zu halten. (qualitaet)

## Positives
- Der Fail-closed-Pfad unter Stage 3 trägt. `raise-interrupt.sh` → `stop_if_interrupted` (`run-pipeline.sh:505-507`). Ohne Interrupt fängt der Fingerprint-Guard (`report_is_fresh_and_valid`) einen alten Report ab, ein Turn-Limit führt also nicht zu APPROVED. (logik)
- `## Isolation` stört die Auswertung nicht. `count_section_items` zählt nur `- [`-Zeilen, `report_verdict` liest nur den Anker, und ein Guard prüft die Reihenfolge. (logik, architektur)
- Das Drei-Klassen-Modell ist im ADR, in `FACTORY.md`, in den Skills und den Personas durchgängig gleich beschrieben und je Rolle per Guard abgesichert. (architektur)
- Für die Prüffragen gibt es eine Quelle: Die Agent-Definitionen verweisen auf den Persona-Abschnitt. Die zwangsläufigen Kopien halten Gleichlauf-Guards zusammen, die nur die erlaubten Unterschiede herausrechnen. (qualitaet, architektur)
- Die Guards sind fail-closed gebaut: Eine fehlende Datei macht sie rot, ein fehlendes oder mehrzeiliges `tools:` gilt als Verstoß. (logik, qualitaet)
- Die Projektregeln sind eingehalten: `OWNERSHIP.md`-Zeile, ADR-Index, `FACTORY_ADR_NUMS_426`, `STACK_PATHS_45` um `.claude/agents` erweitert, erledigter Kleinfund entfernt, `OPERATING.md`-Interrupt-Tabelle nachgezogen. (logik, architektur)
- Das ADR benennt die Restlücke bei `Bash` ehrlich, statt eine harte Tool-Grenze zu versprechen. (architektur)

## Empfehlung
NEEDS_REWORK
