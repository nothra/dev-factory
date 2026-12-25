# Review: Task 138

> Runde 4. Geprüfter Stand: `origin/main...HEAD` (HEAD `08cc549`). Beide Patches sind angewendet und committet. Alle
> drei Perspektiven haben `factory-lock-134-tests.sh` ausgeführt: 279 grün, 0 rot. Eigene Mutationsversuche haben sie
> nicht gemacht. Den Mutationsbeleg aus der Task-Datei (74/74 und 8/8) haben sie also nicht unabhängig geprüft.
>
> **Circuit Breaker:** Die Eskalation aus Runde 3 betraf AK11. Der Mensch hat sie durch Anwenden der Patches
> aufgelöst. Diese Runde empfiehlt APPROVED, eine weitere Review↔Implement-Iteration ist also nicht nötig.

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)

## Nitpicks (optional)
- [ ] [logik] `docs/factory/adr/072-ausfuehrungsklasse-unabhaengig-fuer-test.md:84` (ebenso `.claude/commands/test.md:43`) – Die Prüfung mit `grep -cE` merkt nur, wenn in der ganzen Datei gar kein Nachweis steht. Fehlt die Zeile bei einem zweiten `/test`-Lauf, zählt trotzdem noch die Zeile aus dem ersten Lauf. Stehen zwei widersprüchliche Zeilen in der Datei, ist offen, welche gilt. Für #137/#140 würde eine Lauf-Kennung helfen (Datum oder HEAD-SHA). Nitpick, weil E4 diese Grenze bewusst in Kauf nimmt.
- [ ] [logik] `.claude/commands/test.md:15-17` – Der Auftrag, offenen Stand über `factory-commit.sh` zu committen (`git add -A` + Push), nimmt in Stage 2 ohne Rückfrage auch fremde, ungetrackte Dateien mit. Ein Hinweis, nur die Implementierung zu committen, oder eine Rückfrage bei unerwartetem `git status --porcelain` würde das verhindern. Kein neues Risiko, weil der Sub-Agent seine Tests genauso committet.
- [ ] [logik] `.claude/commands/test.md:36-38` – Nicht geregelt ist dieser Fall: Der Sub-Agent scheitert mittendrin, und die Session arbeitet danach nicht selbst weiter. Welche Nachweis-Form dann gilt, steht nirgends. Ein Halbsatz genügt.
- [ ] [qualitaet] `.claude/commands/test.md:57` – Der Absatz „Nachweis und Abschluss“ bricht nach „Sonst bleibt der Haken offen:“ um und geht klein weiter. Die Bedingungen für den Haken wären als Aufzählung leichter zu lesen.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-134-tests.sh:497, 499` – Die Assertions zum Status-Haken prüfen je einen Satz von über 150 Zeichen wörtlich. Besser wäre eine kurze Assertion je Bedingung. (Ähnlich schon in Runde 3 und dort bewusst nicht umgesetzt.)
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-134-tests.sh:561-564` – Laut Kommentar beweist der Verdict-Vergleich im AK8-Test wenig. Dann sollte das Verdict aus `review_counts_138` heraus, und mit ihm fällt die Rechtfertigung im Kommentar weg.
- [ ] [architektur] `docs/factory/adr/072-ausfuehrungsklasse-unabhaengig-fuer-test.md:66, 71` – Nach E3 liest der Test-Agent die Task-Datei „samt Notizen“. Die Begründung deckt aber nur `## Review-Findings` ab. Die `/implement`-Notizen können genau die Einschätzung enthalten, die AK1 im Prompt verbietet. Ein Satz, warum dieser Kanal bewusst offen bleibt, beugt einem späteren Widerspruchs-Fund vor.
- [ ] [architektur] `docs/factory/OPERATING.md:440` – Bei `SUBAGENT_UNAVAILABLE` wird empfohlen, „`.claude/agents/factory-*.md` prüfen“. Das Muster trifft seit E2 auch `factory-test`, das mit diesem Interrupt nichts zu tun hat. Wie in `FACTORY.md` sollte es auf `factory-review-*.md` bzw. `factory-security.md` eingeengt werden. Die Perspektive hielt das für außerhalb des Scopes. Die Drift entsteht aber erst durch den neuen Agenten dieses PR, deshalb steht der Fund hier. (Zeile nachgeprüft.)
- [ ] [qualitaet, architektur] `scripts/checks/tests/factory-lock-134-tests.sh:1-7, 65` – Die #138-Guards liegen in der Gruppe zu #134. Über den Dateinamen findet man sie nicht. Der neue Helfer `has_tool_134` hat das Suffix `_134`, die übrigen neuen Helfer `_138`. Das ist bewusst so entschieden (N6) und wird hier nur vermerkt. Ein Kommentar am Helfer würde zeigen, dass das Suffix kein Versehen ist.

## Positives
- Alle 11 AKs und die Fehlerszenarien der Spec sind abgedeckt. Die Zuständigkeiten liegen klar verteilt: Nachweis, Haken, Interrupt und Ablage von Funden übernimmt der Aufrufer, `factory-test.md` schließt sie spiegelbildlich aus. (logik, architektur)
- AK8 ist ein echter Verhaltenstest. `count_section_items` kommt aus `run-pipeline.sh` und wird nicht dupliziert. `shell_function_138` bricht fail-closed ab, mit eigenem Negativtest. `run-pipeline.sh` bleibt unberührt. (alle drei)
- Die Prüfmuster für Perspektive und Nachweis laufen gegen breite Positiv- und Negativ-Fixtures. Ein Guard sichert ab, dass `review.md` und ADR-072 genau dieses Muster nennen. (logik, qualitaet)
- Die Klassen-Zuordnung stimmt in ADR-072 E1, `FACTORY.md`, Skills und Personas überein und ist maschinell abgesichert. E2 stellt klar, dass das Präfix `factory-` keine Rechte trägt. ADR-071 behält seinen Entscheidungstext und verweist auf ADR-072. (architektur)
- Die Gates sind grün: Gruppe 279/0, Dauerkontext 584/750 Zeilen und 31320/38000 Bytes, Ownership-Check grün. Toter Code (`delegation_text_134`) ist entfernt. Die Mehrdeutigkeit in `/refactor` liegt korrekt in `kleinfunde.md` und wurde nicht stillschweigend mitgeändert. (alle drei)

## Empfehlung
APPROVED
