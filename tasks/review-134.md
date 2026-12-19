# Review: Task 134

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)
- [ ] `docs/factory/adr/071-skills-in-isolierten-sub-agenten.md:56-57`, `.claude/commands/review.md:4-6`, `.claude/agents/factory-review-*.md:4`, `.claude/agents/factory-security.md:4`, `docs/factory/agents/review-agent.md:55`, `docs/factory/agents/security-agent.md:39`, `docs/factory/FACTORY.md:126` – Die Texte behaupten „kein Schreibzugriff, die Tool-Grenze erzwingt der Harness, nicht ein Prompt“. `tools:` enthält aber `Bash`, und `.claude/settings.json:38,41` erlaubt `Bash(bash scripts/*)` (u. a. `factory-commit.sh`, `create-issue.sh`, `raise-interrupt.sh`) und `Bash(gh pr merge:*)` ohne Rückfrage. Die Grenze gilt nur für `Edit`/`Write`, für `Bash` hält sie nur der Prompt. Damit besteht der Nachteil, den die ADR an Option A kritisiert, fort (vgl. Lesson zum Review-Sub-Agenten, der einen Runner überschrieb, `lessons/INDEX.md:187`). Aussage ehrlich eingrenzen („kein `Edit`/`Write`; `Bash` nur per Anweisung lesend“), die Restlücke unter Konsequenzen nennen und eine Härtung als Folgearbeit vermerken. (logik, architektur; qualitaet als Nitpick zum Guard-Kommentar `factory-lock-134-tests.sh:47-48`). Priorität Wichtig: ein Sicherheitsversprechen der ADR stimmt nicht, und die Spec stützt ihr Fehlerszenario darauf.
- [ ] `tasks/patch-134.diff` – Patch ist angewendet und committet (`f8c4548`), die 484 Zeilen liegen aber noch im Branch; `git apply --check` schlägt inzwischen fehl. Die Lesson `docs/factory/lessons/factory-workflow.md:181-191` verlangt das Entfernen vor `/pr-shepherd`/Merge; repo-weite Scanner springen sonst auf die Pfade im Patch an. (logik, qualitaet, architektur)
- [ ] `tasks/task-134-review-subagenten-isolieren.md:35,86-88` – AK14 offen: dass `max_turns: 30` für drei parallele Sub-Agenten plus Zusammenführen reicht und `## Isolation` im Stage-3-Report steht, ist nicht belegt. Ohne Beleg kann jede Stage-3-Pipeline fail-closed an der Turn-Grenze enden. Vor dem Merge mit einem echten `run-pipeline.sh`-Lauf belegen (ADR-071 D6). (logik)
- [ ] `docs/factory/adr/071-skills-in-isolierten-sub-agenten.md:5`, `docs/factory/adr/README.md:130` – ADR-071 steht auf `Proposed`, obwohl der PR sie umsetzt. Nach Lesson `factory-workflow.md:743-752` im selben PR `Accepted (<Datum>)` setzen – oder `Proposed` ausdrücklich mit dem offenen AK14 begründen. (architektur)
- [ ] `docs/factory/kleinfunde.md:150-170` – Der Kleinfund „`/review`-Skilltext und `review-agent.md`-Persona widersprechen sich zur Agenten-Anzahl“ ist durch AK5 erledigt, steht aber noch drin; der Dateikopf verlangt, Erledigtes zu löschen. (architektur)
- [ ] `.claude/commands/review.md:42-49`, `.claude/agents/factory-review-*.md`, ADR-071 D3 (`:67-70`) – In einer Rework-Runde liegt `tasks/review-<id>.md` der Vorrunde (bzw. `tasks/security-<id>.md`) im Repo, und die Perspektiven dürfen weitere Dateien lesen. So sieht jede Perspektive die Findings aller drei aus der Vorrunde – genau das Anchoring, das ADR-071 beseitigen will. Die Agent-Definitionen sollten ein bestehendes Report-File ausdrücklich als Eingabe ausschließen, oder D3 nennt die Grenze. (architektur)

## Nitpicks (optional)
- [ ] `.claude/commands/implement.md:4-7`, `bug-fix.md`, `test.md`, `refactor.md` – Der Sub-Agent liest die Skill-Datei mit dem unersetzten Literal `$ARGUMENTS` (z. B. in `raise-interrupt.sh $ARGUMENTS …`, Commit-Messages). Ein Halbsatz „`$ARGUMENTS` steht für die übergebene Task-ID“ verhindert wörtliche `$ARGUMENTS` in Interrupts/Commits. (logik)
- [ ] `.claude/commands/implement.md:5-6` (und die drei anderen delegierten Skills) – „startest ihn mit der Antwort erneut“: der neue Sub-Agent beginnt bei „Kontext laden“ ohne bisherigen Stand; Antwort und Stand (oder Verweis auf Git-/Task-Stand) mitgeben. (logik)
- [ ] `.claude/commands/implement.md`, `bug-fix.md`, `test.md`, `refactor.md` (Z. 3-9) – Delegations-Absatz viermal wortgleich, Guards (`factory-lock-134-tests.sh:136-145`) sichern nur zwei Teilsätze; Drift-Risiko. Verweis auf ADR-071 D1 oder Guard auf den vollen Satz erwägen. (qualitaet)
- [ ] `.claude/commands/security-review.md:5,36` – Die Regel, wie der Aufrufer aus den Findings das `## Ergebnis` ableitet (Kritisch → NEEDS_FIXES, sonst PASSED), fehlt; `review.md:55` hat sie für die Empfehlung. (logik)
- [ ] `.claude/commands/review.md:55` – „nur Nitpicks → APPROVED“ deckt „gar keine Findings“ nur implizit; eindeutiger: „keine Kritischen und keine Wichtigen Findings → APPROVED“. (logik)
- [ ] `.claude/agents/factory-review-*.md:24`, `.claude/agents/factory-security.md:23` – nennen `git show` als erlaubt, `.claude/settings.json` gibt aber nur `git branch/diff/log/rev-parse/status` frei; unter Stage 3 wird `git show` abgelehnt. Liste angleichen. (architektur)
- [ ] `docs/factory/adr/071-skills-in-isolierten-sub-agenten.md:17-18` – zitiert „Jeder Agent bekommt nur die Tools, die er braucht“ aus `FACTORY.md`, den derselbe PR streicht; in Vergangenheit formulieren. (architektur)
- [ ] `.claude/agents/factory-security.md:16-17` – liest den Prüfkatalog aus der Skill-Datei statt aus der Persona; als bewusste Ausnahme in D2 vermerken. (architektur)
- [ ] `scripts/checks/tests/factory-lock-134-tests.sh:68,70,98,115,124` vs. `:73,101,127,170` – zwei Assertion-Stile für dieselbe Prüfart; ein Helfer `has_line_134` liest sich besser. (qualitaet)
- [ ] `.claude/agents/factory-review-{logik,qualitaet,architektur}.md` – bis auf Name/Abschnitt identisch; mangels Include akzeptabel, nur Wartungshinweis. (qualitaet)

## Positives
- Fail-closed passt zur Pipeline: Report erst mit allen drei Rückgaben; ein fehlender/unveränderter Report wird von `report_is_fresh_and_valid` (`run-pipeline.sh:424-428`) erkannt; `SUBAGENT_UNAVAILABLE` einheitlich in beiden isolierten Skills, mit Aktion des Menschen.
- `## Isolation` steht vor den ausgewerteten Überschriften, Zeilen ohne `- [`; `count_section_items`/`report_verdict` bleiben unberührt.
- Prüffragen haben eine Quelle: die zwei nur im alten Skill-Text stehenden Fragen sind in die Persona gewandert; die Agent-Definitionen verweisen statt zu kopieren.
- Drei Ausführungsklassen konsistent in ADR-071 D1, `FACTORY.md`, Skills und Personas; `/requirements` und `/architecture` sind ehrlich formuliert.
- Testgruppe `factory-lock-134-tests.sh` datengetrieben, fail-closed (fehlendes `tools:` ist Verstoß, `assert_absent` an positive Prüfung gekoppelt), mit Mutationsbeleg (28 Mutationen); prüft Live-Dateien, nicht das Patch-Artefakt.
- Auslieferung sauber verdrahtet: `OWNERSHIP.md`-Glob, Präfix `factory-` gegen Kollisionen, ADR 071 in der erwarteten ADR-Liste.

## Empfehlung
NEEDS_REWORK
