# Review: Task 134

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

> Runde 2 (nach Rework Runde 1). Die Perspektiven liefen parallel und bekamen nur Task-ID, Diff-Befehl und Pfade.

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)
- [ ] `.claude/commands/review.md:30`, `.claude/commands/security-review.md:18`, `.claude/agents/factory-*.md:21-24`: Der Report der Vorrunde erreicht die Perspektiven doch, und zwar über den Diff. Die Agent-Definitionen verbieten zwar, `tasks/review-<id>.md` und `tasks/security-<id>.md` zu lesen. Als Eingabe geben sie aber `git diff origin/main...HEAD` vor. Sobald die Reports committet sind (in diesem Branch seit `bf600a2`), stehen sie vollständig im Diff. Die Maßnahme gegen Anchoring aus Runde 1 greift damit nicht, und AK1 ist ab Runde 2 verletzt. Vorschlag: den Diff-Befehl mit Ausschluss vorgeben (`git diff origin/main...HEAD -- . ':(exclude)tasks/review-*.md' ':(exclude)tasks/security-*.md'`) und ihn per Guard festhalten. (logik) – **Wichtig**, weil das Kernziel der Task (kein Anchoring) in jeder Rework-Runde unterlaufen wird.
- [ ] `tasks/task-134-review-subagenten-isolieren.md:99-120`, strukturell `review.md:31` und `security-review.md:19`: Über die Task-Datei kommen die Findings der Vorrunde ebenfalls zu den Perspektiven. Laut AK1/AK6 ist die Task-Datei Pflicht-Eingabe, und ihr Abschnitt „Rework Runde 1" fasst die Findings aus `review-134.md` und `security-134.md` zusammen, auch die bewusst nicht umgesetzten. Vorschlag: In den Agent-Definitionen festhalten, dass die Rework- und Review-Abschnitte der Task-Datei keine Eingabe sind. Alternativ benennt ADR-071 D3 die Restlücke offen. (logik) – **Wichtig**, denn es ist ein zweiter Anchoring-Weg mit derselben Wirkung wie oben.
- [ ] `CHANGELOG.md:6` (`## Unreleased`): Ein Eintrag zu #134 fehlt. Der PR ändert ausgelieferte Dateien so, dass Konsumenten es merken: neue `.claude/agents/factory-*.md`, ein neuer Interrupt-Typ `SUBAGENT_UNAVAILABLE`, und `/review` sowie `/security-review` brechen ohne Sub-Agenten fail-closed ab (laut ADR-071 Konsequenzen ein Bruch für Konsumenten). Die Lesson aus Factory-Task #70 (`docs/factory/lessons/factory-workflow.md:1872`) verlangt dafür einen Eintrag mit Auswirkung und „Für Konsumenten zu tun". (architektur) – **Wichtig**: Ohne den Eintrag bemerken Konsumenten den Bruch erst, wenn ihre Pipeline stoppt.
- [ ] `docs/factory/OPERATING.md:429-439`: In der Tabelle „Interrupts – wenn die Pipeline hält" fehlt `SUBAGENT_UNAVAILABLE`. Unter Stage 3 trifft der Mensch damit auf einen Typ, den das Betriebshandbuch nicht kennt. Vorschlag: eine Zeile mit Auslöser `/review`, `/security-review` (Factory-ADR-071 D5) und der Aktion „Agent-Definitionen per `factory-sync.sh` übernehmen bzw. Umgebung prüfen, Schritt neu starten". (architektur) – **Wichtig**: Diese Doku braucht man genau in dem Moment, in dem der Interrupt auftritt.
- [ ] `.claude/agents/factory-review-{logik,qualitaet,architektur}.md:27`, `.claude/agents/factory-security.md:27`: Die Definitionen erlauben lokale Testläufe über `Bash`, verlangen aber kein eigenes Arbeitsverzeichnis. Das widerspricht der Lesson „Review-Sub-Agenten bekommen eigene Arbeitsverzeichnisse" (`docs/factory/lessons/factory-workflow.md:1972-1983`, Factory-Task #87). Weil die drei Perspektiven jetzt parallel im selben Worktree laufen (D3), ist das Risiko höher als beim Anlass der Lesson. Vorschlag: Testläufe und Mutationsversuche nur in einem eigenen `mktemp -d`-Verzeichnis, dazu ein Guard. (architektur) – **Wichtig**, weil hier eine kodifizierte Lesson verletzt wird.

## Nitpicks (optional)
- [ ] `docs/factory/agents/security-agent.md:46-50`: Der Abschnitt „Eskalation" verlangt weiterhin „Pipeline sofort stoppen, Entwickler direkt informieren". `factory-security.md:26-28` sagt dagegen: nur Rückgabe an den Skill. Über `Bash(bash scripts/*)` könnte der Sub-Agent `raise-interrupt.sh` selbst aufrufen. Besser ist, Kritisches als Blocker zurückzugeben und das Stoppen dem Skill zu überlassen. (logik)
- [ ] `.claude/agents/factory-security.md:16-17`: Der Sub-Agent liest den „Prüfkatalog" aus `security-review.md`, aber diese Datei richtet sich sonst an den aufrufenden Agenten (Fail-closed-Interrupt, Issue-Anlage, Status-Haken). Ein Satz wie „nur den Prüfkatalog befolgen, der Rest gilt dem aufrufenden Skill" verhindert, dass der Sub-Agent die Rollen verwechselt. (logik, architektur)
- [ ] `docs/specs/spec-134-review-subagenten-isolieren.md:44`: Die Spec nennt `tasks/security-review-<id>.md`, `report_file()` und der Skill verwenden `tasks/security-<id>.md`. (logik, architektur)
- [ ] `.claude/commands/review.md:37-46`, `.claude/commands/security-review.md:24-33`: Weil im Fehlerfall kein Report geschrieben wird, bleibt interaktiv ein älterer Report mit APPROVED/PASSED liegen und wirkt aktuell. In Stage 3 fängt das der Frische-Guard ab, interaktiv nicht. Ein Satz würde reichen: einen vorhandenen Report nicht als Ergebnis dieses Laufs ausgeben. (logik)
- [ ] `.claude/agents/factory-review-*.md`, `factory-security.md`: Die vier Definitionen sind bis auf Name, Beschreibung und Abschnittsverweis gleich. Ein Guard, der die gemeinsamen Absätze gleich hält, fehlt. Weil es keinen Include-Mechanismus gibt, ist die Kopie selbst vertretbar. (qualitaet, architektur)
- [ ] `.claude/commands/{implement,bug-fix,test,refactor}.md:4-11`: Der Delegations-Absatz steht viermal wörtlich da, die Guards (`factory-lock-134-tests.sh:141-145`, `:217-223`) prüfen davon nur Teilsätze. Vorschlag: einen kanonischen Wortlaut festlegen und per Test prüfen, dass die vier Absätze bis auf die Platzhalter übereinstimmen. (qualitaet)
- [ ] `scripts/checks/tests/factory-lock-134-tests.sh:68,70,98,115,124` vs. `:72-73,100-101,169-170`: Im selben File stehen zwei Assertion-Stile nebeneinander. Eine kleine Hilfsfunktion würde die Subshell-Konstruktion ersparen. (qualitaet)
- [ ] `scripts/checks/tests/factory-lock-134-tests.sh:188-191,198,111,117,145,153`: Die Negativ-Guards prüfen nur, dass ein früherer Wortlaut fehlt. Eine umformulierte Rückkehr der alten Aussage erkennen sie nicht. Die eigentliche Absicherung leisten die Positiv-Guards. (qualitaet)
- [ ] `scripts/checks/tests/factory-lock-134-tests.sh:198`: Der Testname verspricht „nennt nur git-Befehle, die die Allow-Liste freigibt", geprüft wird aber nur, dass `git show` fehlt. Vorschlag: „nennt kein `git show`". (qualitaet)
- [ ] `scripts/checks/tests/factory-lock-134-tests.sh:175-223`: Die Tests sind nach Prozess-Historie benannt („Review-Runde 1", Präfix `#134 R1`), nicht nach dem abgesicherten Verhalten (D2/D3/D4, AK). (qualitaet)
- [ ] `.claude/commands/review.md:45`, `.claude/commands/security-review.md:32`: In derselben Datei stehen „(ADR-004)" und „Factory-ADR-071" nebeneinander. Eine einheitliche Schreibweise wäre sauberer. (architektur)

## Positives
- Fail-closed passt zur Pipeline: Fehlt ein frischer Report, greift der Report-Guard in `run_skill()`; bei `SUBAGENT_UNAVAILABLE` stoppt `stop_if_interrupted`. Ein unvollständiger Review wird nie als vollständig ausgegeben.
- `## Isolation` steht vor den ausgewerteten Überschriften, `report_verdict`/`count_section_items` bleiben unberührt. Die Ergebnis-Regeln (APPROVED/PASSED) sind eindeutig.
- Die Prüffragen haben eine einzige Quelle (Persona). Agent-Definitionen und Skill verweisen nur darauf, die Dreifachpflege ist aufgelöst.
- Die Guard-Gruppe `factory-lock-134-tests.sh` ist datengetrieben, folgt Factory-ADR-066, ist fail-closed (fehlendes `tools:` zählt als Verstoß) und läuft lokal 111/0.
- Das ADR benennt die `Bash`-Restlücke und die Grenze des Nachweises (Erklärung, kein Harness-Beleg) offen.
- AK14 ist mit echten Stage-3-Läufen belegt (7 bzw. 9 von 30 Turns). Ownership, ADR-Index und `@import`-Deckel (581/750 Zeilen) sind nachgezogen.

## Empfehlung
NEEDS_REWORK
