# Review: Task 156

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)
- [ ] [architektur] `CHANGELOG.md:6` – Unter `## Unreleased` fehlt ein Eintrag zu #156/#117. `FACTORY_STAGE=3` entfällt ohne Übergang; projekteigene Skills oder Skripte, die den Namen lesen, verlieren still die Interrupt-Regel. Außerdem heißen die Ausgaben „Phase N" jetzt „Schritt N". – Begründung der Stufe: Die Lesson „CHANGELOG-Eintrag gehört zur Änderung an ausgelieferten Dateien" (`docs/factory/lessons/factory-workflow.md:1876`) verlangt den Eintrag im selben PR. AK156.15 regelt nur den PR-Text, D6 schützt nur bestehende Changelog-Texte. Nachgeprüft: kein Treffer zu #156 im CHANGELOG. – Vorschlag: unter „Geändert" alter und neuer Variablenname, neue Schrittnamen, Verweis auf das Glossar und „Für Konsumenten zu tun: projekteigene Dateien auf `FACTORY_STAGE` prüfen und auf `FACTORY_RUN_MODE=AUTOMATIC` anpassen".

## Nitpicks (optional)
- [ ] [logik] `.claude/commands/pipeline.md:43`, `docs/factory/OPERATING.md:113` – „zum dritten Mal" gilt nur beim Default `MAX_REVIEW_ITERATIONS=2`; der Wert ist überschreibbar (`scripts/run-pipeline.sh:441`). „standardmäßig" ergänzen.
- [ ] [logik, architektur] `.claude/commands/bug-fix.md:27`, `:82` – „Automatischer Lauf" heißt laut Glossar Start durch `run-pipeline.sh`, das `/bug-fix` nie aufruft. Klarer: „nicht-interaktiv (`FACTORY_RUN_MODE=AUTOMATIC`)" bzw. als Überschrift „Ein- und Ausgabe". Die Interrupt-Regel bleibt (AK156.13).
- [ ] [logik, architektur] `docs/factory/OPERATING.md:87-96` – Im Überblicksdiagramm führt jeder Weg über „`/pr-shepherd` (optional)" zum Merge; eine direkte Kante für den Merge ohne Shepherd fehlt.
- [ ] [logik] `docs/factory/GLOSSAR.md`, Eintrag „Phase" – „die jede Task durchläuft" passt nicht zum Bug-Fix-Weg, der die Spec ersetzt (`docs/factory/OPERATING.md:68`). Ein Halbsatz zur Ausnahme reicht.
- [ ] [logik] `README.md:50-52` – `/bug-fix` steht direkt hinter dem automatischen Weg, ohne den Hinweis, dass es danach manuell mit `/review` weitergeht (bestand vor dem PR).
- [ ] [architektur] `docs/factory/FACTORY.md:32` – Die Überschrift „Pipeline-Übersicht" umfasst auch Phase 1; laut Glossar ist die Pipeline nur die Schrittfolge in Phase 2. „Ablauf-Übersicht" wäre widerspruchsfrei; der Verweis in `OPERATING.md` müsste mitziehen.
- [ ] [qualitaet] `docs/factory/GLOSSAR.md:21-29` – „Betriebsart" und „Interrupt" tragen die zentrale Tabelle, haben aber keinen eigenen Eintrag. Die Spec verlangt sie nicht.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-156-tests.sh:92`, `:95` – Skill-Liste und Regel-Anker sind ein zweites Mal gebaut (`pipeline_skills_81` und `INTERRUPT_RULE_ANCHOR_81` in `run-tests.sh:10019`, `:10015`). Eine geteilte Funktion in `lib/assert-helpers.sh` hielte beides an einem Ort.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-156-tests.sh:65`, `:77` – Beide Abwesenheits-Prüfungen unterdrücken grep-Fehler; ein umbenannter Pfad fiele still aus der Prüfung. Eine Existenzprüfung je Pfad machte sie fail-closed.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-156-tests.sh:77-79` – `phases_beyond_two_156` hat keine Kontrollprobe, erkennt „Phase 1: /implement" und „Phase 2: /review" nicht und lässt `agents/` und `guidelines/` aus.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-156-tests.sh:102` – Die feste Zahl 7 macht den Mutationsbeleg bei einem neuen Pipeline-Skill grundlos rot; mit der ermittelten Anzahl vergleichen.
- [ ] [qualitaet] `scripts/checks/tests/run-tests.sh:5600` – Grammatik: „das nie erreichte Schritt 6" → „der nie erreichte Schritt 6".
- [ ] [qualitaet] `docs/factory/OPERATING.md:404`, `:412`, `.claude/commands/security-review.md:7`, `scripts/checks/tests/factory-lock-157-tests.sh:126` – Zeilen nach der Änderung nicht neu umbrochen bzw. Trennlinie nicht gekürzt.

Out of Scope, als Kleinfund abgelegt (`docs/factory/kleinfunde.md` → „Skript-Kommentare nennen die frühere Bezeichnung der
Betriebsart"): Kopfkommentare in `scripts/raise-interrupt.sh`, `scripts/factory-commit.sh` und
`scripts/checks/interrupt-check.sh` (gemeldet von logik, qualitaet, architektur).

## Positives
- Kein geändertes Verhalten: `scripts/run-pipeline.sh` ändert nur Kommentare, Ausgabetexte und den Variablennamen; Exit-Codes, Statuszeilen und Reihenfolge sind gleich (AK156.9).
- Der E2E-Test prüft die Umgebung aller neun `claude`-Aufrufe, auch wenn der Aufrufer `MANUAL` exportiert.
- Der Abgleich zwischen Skript und Skills (FS156.4) leitet Name, Wert und Skill-Liste aus dem Skript ab, ist fail-closed und durch zwei Mutationen belegt.
- Negativ-Prüfungen („Schritt 3", „Schritt 6") sind mit umgestellt und werden nicht wirkungslos grün (FS156.1).
- `pipeline.md` verweist auf `OPERATING.md`, statt den Ablauf zu kopieren; das alte Diagramm ist entfernt.
- Der Nachtrag in Factory-ADR-004 hält alte und neue Namen fest, ohne die Entscheidung umzuschreiben.

Prüftiefe: Die Perspektive logik hat die Testgruppen 118, 134, 156 und 157 sowie `ownership-check.sh` und
`import-context-limit-check.sh` ausgeführt, alle grün. Die beiden vollständigen Suiten liefen in diesem Review nicht.

## Empfehlung
NEEDS_REWORK
