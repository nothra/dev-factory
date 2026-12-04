# Review: Task 81

> Runde 1 (Logik), Runde 2 (Code-Qualität), Runde 3 (Architektur) – Stand `cba0b8a`, 2026-12-04.
> Hinweis für den Rework: `.claude/commands/**` ist für den Agenten gesperrt – Änderungen an den Skill-Texten
> (W3, W4, N3) laufen wie beim ersten Durchgang über ein Patch-Artefakt + Interrupt `PUSH_GATE_BLOCKED`.

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)

- [ ] W1 [scripts/checks/tests/run-tests.sh:10418] AK7-Test „Vorfall-Verweis fehlt" mutiert `test.md` in `$TMP_81/mut`, dort liegt aber noch die `implement.md`-Mutation des vorigen Tests (10408–10411). `[ $? -ne 0 ]` ist damit schon durch die alte Mutation erfüllt, nicht durch den geprüften Fall – Verstoß gegen Lesson `testing.md` („Mutation in einer geteilten Fixture nicht zurückgenommen"). Fix: vor dem `sed` `rm -rf "$TMP_81/mut" && mkdir -p … && cp …` wiederholen, wie in der AK5-Schleife.
- [ ] W2 [scripts/checks/tests/run-tests.sh:10371, 10375] Mehrwort-`grep -qF` gegen Markdown-Prosa (`'Sonderfall Stage 3'`, `'endet sonst als stiller Exit 0 mit ungemergtem PR'`) mit anschließendem `assert_true "$?"`: Ein harmloser Zeilenumbruch macht den Test grundlos rot (Lesson `testing.md` „`grep -qF`-Fixed-String-Regressionstest gegen Markdown-Prosa"). Fix: `assert_contains_286` / `flat_286` aus `lib/assert-helpers.sh` verwenden.
- [ ] W3 [docs/factory/OPERATING.md:457, 463] Interrupt-Typen-Tabelle nicht nachgezogen: „Ausgelöst von" nennt für `MISSING_INFO` nur `/bug-fix`, für `INCOMPLETE_OUTCOME` nur `run-pipeline.sh`/`/pr-shepherd`; jetzt lösen sechs weitere Skills sie aus. Lesson `factory-workflow.md` („Neuer Interrupt-Typ → kanonische OPERATING.md-Interrupt-Tabelle mitpflegen") verlangt das im selben PR.
- [ ] W4 [.claude/commands/{review,test,refactor,security-review,codify}.md, je Abschnitt „Stage 3 – Interrupt statt Rückfrage"] `INCOMPLETE_OUTCOME` als Beispiel-Typ für „offenes AK / Entscheidung des Menschen" weicht von der engen Definition ab (ADR-040, ADR-045, OPERATING.md:463: realer Endzustand stimmt nicht – uncommittet/ungepusht/Draft) und mischt in der Autonomie-Rate zwei Ursachen. Fix: Beispiel auf `MISSING_INFO` beschränken (bzw. bewusst einen neuen Typ mit Tabelleneintrag einführen, dann W3 entsprechend).
- [ ] W5 [CHANGELOG.md:6 `## Unreleased`] Kein Eintrag, obwohl sich das Verhalten ausgelieferter Skills und der ausgelieferten Suite ändert; vergleichbare Fix-PRs (#65, #68, #73, #84) tragen einen. Fix: Eintrag unter „### Geändert" (neue Stage-3-Regel in sechs Skills + Guard `#81`).
- [ ] W6 [scripts/checks/tests/run-tests.sh:10330] `pipeline_skills_81` erkennt nur `run_skill "x"` am Zeilenanfang; `if run_skill "x"`, `… || run_skill "x"`, `! run_skill "x"` werden still übersehen – der Guard bliebe für einen so aufgerufenen neuen Skill grün (AK4 nur für eine Aufrufform erfüllt). Heute latent: alle neun Aufrufe in `run-pipeline.sh:745–827` stehen am Zeilenanfang. Fix: `grep -oE 'run_skill "[a-z][a-z-]*"'` statt zeilenverankertem `sed`, plus Extraktionstest für die Form `if run_skill "x"`.

## Nitpicks (optional)

- [ ] N1 [scripts/checks/tests/run-tests.sh:10369] `-ge 7` ist eine Magic Number und fängt nur Wegfall, nicht Tausch eines Skills; besser die sieben erwarteten Namen einzeln prüfen.
- [ ] N2 [scripts/checks/tests/run-tests.sh:10407] `grep -vxFf` entfernt jede Zeile, die einer Blockzeile gleicht, nicht gezielt den Block (heute eindeutig, drückt die Absicht aber nicht aus).
- [ ] N3 [.claude/commands/*.md, neuer Abschnitt] Das 4. Argument („Aktion des Menschen") als Pflicht kennzeichnen: `raise-interrupt.sh:24` setzt sonst den Default „/architecture ausführen, dann Pipeline neu starten" – für `MISSING_INFO` irreführend. Zusätzlich `implement.md:121` („ADR-Trigger-Check … stoppen und fragen") um „(unter `FACTORY_STAGE=3`: Interrupt)" ergänzen wie Schritt 1; `review.md:106/113` hat zwei Stage-3-Überschriften direkt hintereinander.
- [ ] N4 [scripts/checks/tests/run-tests.sh, `stage3_guard_81`] Vorfall-Regex akzeptiert unqualifiziertes `#81`, das im Konsumenten-Repo dessen eigenes Issue meint; auf `nothra/dev-factory#81` einschränken (die Skill-Texte sind bereits korrekt qualifiziert).
- [ ] N5 [scripts/checks/tests/run-tests.sh, `stage3_rule_block_81`] Mehrere Ankerzeilen in einer Datei werden konkateniert, die drei Pflicht-Verweise dürften dann über zwei Fundstellen verteilt sein (nur theoretisch – heute genau ein Anker je Datei; alle Grenzfälle führen zu Falsch-Rot, nie zu Falsch-Grün).

**Out of Scope (bereits erfasst, kein neuer Eintrag):** Testnamen `#81: …` widersprechen der Konvention „`#<nr>` in Shell-Strings = Ursprungs-Repo" (`PROJECT-CONTEXT.md` → „Konventionen") – vorbestehend (z. B. `#76`), schon in `docs/factory/kleinfunde.md` → „Konvention „`#<nr>` in Testnamen = Ursprungs-Repo" in `run-tests.sh` gilt nicht mehr durchgängig".

## Positives

- Skill-Liste wird aus `run-pipeline.sh` gelesen statt hart kodiert; leere Liste und fehlende Datei → fail-closed (AK6 doppelt belegt).
- Mutationsbeleg läuft für **jeden** Pipeline-Skill einzeln und verlangt exakt eine Ausgabezeile mit genau diesem Skill (AK5 stark).
- Prüfung auf den Regel-Block begrenzt, mit Gegenprobe „ADR-004 nur außerhalb des Blocks → rot" – kein Falsch-Grün durch Verweise anderswo in der Datei.
- Guard prüft die Live-Dateien unter `.claude/commands/`, nicht das Patch-Artefakt (Lesson aus nothra/tch-gastro-services#212 umgesetzt); `grep_in` statt `printf | grep` (SIGPIPE, #61).
- ADR-064 D6 eingehalten: Guard setzt nichts Projektspezifisches voraus und gehört in die ausgelieferte Suite; OWNERSHIP über Globs abgedeckt, keine Herkunftsbegriffe außerhalb qualifizierter Verweise.
- `pr-shepherd.md` unverändert (AK3), ADR-Sonderfall in `implement.md` erhalten und getestet (AK2); Skill-Texte verweisen qualifiziert auf `nothra/dev-factory#81`.
- Kommentar zum bewussten Verzicht auf „PIPELINE" im Variablennamen erklärt die Kopplung an den #264-Drift-Guard am Ort.

## Empfehlung
NEEDS_REWORK
