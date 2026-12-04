# Task 81: stage3-interrupt-statt-rueckfrage

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Jeder Skill, den `run-pipeline.sh` aufruft (implement, review, test, refactor, security-review, codify,
pr-shepherd), trägt die Stage-3-Regel: unter `FACTORY_STAGE=3` keine Rückfrage, sondern
`scripts/raise-interrupt.sh`. Ein Guard-Test sichert das für alle aufgerufenen Skills ab.
Spec: `docs/specs/spec-81-stage3-interrupt-statt-rueckfrage.md`

## Akzeptanzkriterien
- [x] AK1 – Stage-3-Regel in `review.md`, `test.md`, `refactor.md`, `security-review.md`, `codify.md`
- [x] AK2 – `implement.md`: Regel allgemein, ADR-Sonderfall bleibt
- [x] AK3 – `pr-shepherd.md`: bestehende Regel vom Guard erkannt, nicht abgeschwächt (Datei unverändert)
- [x] AK4 – Guard prüft jeden Skill aus `run_skill`-Aufrufen in `run-pipeline.sh` (Liste nicht hart kodiert)
- [x] AK5 – Mutationsbeleg: Regel aus einem Skill entfernt → Guard rot mit Skill-Namen
- [x] AK6 – leere Skill-Liste → Guard rot (fail-closed)
- [x] AK7 – Regel nennt Grund mit Verweis auf ADR-004 und Vorfall

## Technische Notizen
- Kein ADR-Trigger (nur Skill-Text + Guard-Test, keine der vier Kategorien).
- Guard in der ausgelieferten Suite (`scripts/checks/tests/run-tests.sh`, Block „#81"): Skill-Liste per `sed` aus den
  `run_skill "<skill>"`-Aufrufen von `run-pipeline.sh`; je Skill muss der Regel-Punkt (Ankerzeile
  „Unter `FACTORY_STAGE=3` (nicht-interaktiv) niemals eine interaktive Freigabe-/Rückfrage" + eingerückte Folgezeilen)
  `scripts/raise-interrupt.sh`, `ADR-004` und einen Vorfall-Verweis (#81 / nothra/tch-gastro-services#212) tragen.
  Der Anker ist der Wortlaut der bestehenden Regel in `pr-shepherd.md` – deshalb bleibt diese Datei unverändert (AK3).
- Test prüft die Live-Dateien unter `.claude/commands/`, nicht das Patch-Artefakt (Lesson aus nothra/tch-gastro-services#212).
- Belege 2026-12-03: ohne Patch 10 von 18 #81-Assertions rot (RED); `git apply --check tasks/patch-81.diff` ok;
  auf einer gepatchten Kopie 18/18 grün (GREEN). Volle Suite nicht gelaufen (Push-Gate ist bis zum Apply ohnehin rot).
- Nach dem Apply (Mensch, 2026-12-03): volle Suite zeigte zwei Folgefehler im neuen Testblock, behoben –
  (1) #264-Drift-Guard las `guard_out_81="$(stage3_guard_81 "$PIPELINE_81" …` als ungehärteten run-pipeline.sh-Aufruf
  → Variable heißt `ORCHESTRATOR_81` (Kommentar am Ort); (2) C1-Herkunftsbegriffe: Herkunftsverweis #212 im
  Regex/sed unqualifiziert → `nothra/tch-gastro-services#212`. Danach ausgelieferte Suite 3042/0, Projekt-Suite 442/0.

## Blocker
- ~~Blocker 2026-12-03~~ – **erledigt 2026-12-03 (Mensch hat angewendet):** Wegwerf-Skripte und Sentinel
  `tasks/INTERRUPT-81.md` entfernt, `tasks/patch-81.diff` angewendet und gelöscht, AK1/2/5/7 abgehakt.
  Ursprünglicher Befund: `.claude/commands/*.md` ist für den Agenten gesperrt → Änderung liegt als `tasks/patch-81.diff`
  vor, der neue Guard in `run-tests.sh` ist bis zum Apply rot (Push-Gate blockiert); nichts committet, weil
  `factory-commit.sh` (`git add -A`) die Wegwerf-Skripte `scripts/tmp-make-patch81.sh` und `scripts/tmp-run81.sh`
  mitnehmen würde und `rm` im Stage-3-Lauf nicht freigegeben ist. – Mensch: (1) `rm scripts/tmp-make-patch81.sh
  scripts/tmp-run81.sh`, (2) `git apply tasks/patch-81.diff && rm tasks/patch-81.diff`, (3) AK1/2/5/7 `[~]`→`[x]`,
  Blocker als erledigt markieren, (4) `bash scripts/factory-commit.sh "fix: stage3-regel in allen pipeline-skills (#81)"`,
  (5) Pipeline ab `/review` fortsetzen.

- ~~Blocker 2026-12-04~~ – **erledigt 2026-12-04:** Patch angewendet und mit `cb06eed` committet, `tasks/patch-81.diff`
  entfernt; `factory-suite-gate.sh` 3051/0, Projekt-Suite 442/0. Ursprünglicher Befund: Rework Runde 1 wartet auf das Anwenden von `tasks/patch-81.diff` (`.claude/commands/**` für den
  Agenten gesperrt; `git apply --check` konnte der Agent nicht ausführen). Bis dahin ist der #81-Guard rot. – Mensch:
  (1) `git apply tasks/patch-81.diff && rm tasks/patch-81.diff`, (2) `bash scripts/project/checks/factory-suite-gate.sh`
  (erwartet: 0 rot), (3) Blocker als erledigt markieren, (4) `bash scripts/factory-commit.sh "fix: review-findings
  runde 1 umsetzen (#81)"`, (5) `/review` erneut.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
<!-- Wird durch /review befüllt -->
- Runde 1 (2026-12-04, `tasks/review-81.md`): **NEEDS_REWORK** – 0 kritisch, 6 wichtig (W1 Mutation in `mut/` nicht
  zurückgesetzt, W2 `grep -qF` über Prosa statt `assert_contains_286`, W3 OPERATING-Interrupt-Tabelle, W4
  `INCOMPLETE_OUTCOME` zweckentfremdet, W5 CHANGELOG, W6 `run_skill`-Extraktion nur am Zeilenanfang), 5 Nitpicks.
  W4/N3 betreffen `.claude/commands/**` → Patch-Workflow.
- Rework Runde 1 (2026-12-04, `/implement`): W1 (frische `mut/`-Kopie vor jeder Mutation), W2 (`flat_286` +
  `assert_contains_286`), W6 (`grep -o` über alle Aufrufformen außer Kommentarzeilen, Extraktionstest mit `if`/`||`),
  N1 (sieben Skills einzeln), N4 (Vorfall nur qualifiziert `nothra/dev-factory#81`, Test für unqualifiziertes `#81`) in
  `run-tests.sh`; Guard verbietet zusätzlich `INCOMPLETE_OUTCOME` im Regel-Punkt (W4, mit Mutationstest). W3
  (`OPERATING.md`: `MISSING_INFO` von allen Pipeline-Skills) und W5 (CHANGELOG „Geändert") direkt. W4 + N3 in
  `.claude/commands/**` liegen als `tasks/patch-81.diff` vor (gesperrt). N2/N5 bewusst offen (Nitpicks, nur Falsch-Rot).
  Beleg RED: Container-Suite 3040/11 – alle 11 #81-Fehlschläge allein durch `INCOMPLETE_OUTCOME` in den fünf Skill-Texten.
- Runde 2 (2026-12-04, `tasks/review-81.md`): **APPROVED** – 0 kritisch, 0 wichtig, 3 Nitpicks (OPERATING-Formulierung
  „jeder Pipeline-Skill", N2/N5 aus Runde 1, Kommentarfilter nur für ganze Zeilen). W1–W6 erledigt;
  `factory-suite-gate.sh` 3051/0.

## Refactoring-Notizen
- 2026-12-04: `fresh_mutation_copy_81` ersetzt die fünfmal duplizierte Zeile „frische mut/-Kopie" im #81-Testblock;
  kein neues Verhalten, Suite 3051/0.

## Codify-Notizen
2026-12-04: Lesson „Regel für alle Pipeline-Skills" (factory-workflow.md + INDEX), Report `tasks/codify-81.md`.

## PR-Shepherd-Notizen
PR-Shepherd 2026-12-04: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `fix/81-stage3-interrupt-statt-rueckfrage`
Erstellt: 2026-12-03 22:40

~~Blocker 2026-12-03: Pipeline pausiert – PUSH_GATE_BLOCKED~~ (erledigt, siehe „Blocker"): Patch fuer gesperrte .claude/commands/*.md liegt als tasks/patch-81.diff vor (git apply --check ok, #81-Guard auf gepatchter Kopie 18/18 gruen); ohne Apply ist der Guard rot. Nichts committet: Wegwerf-Skripte scripts/tmp-*81.sh liegen noch im Baum, rm ist nicht freigegeben. (rm scripts/tmp-make-patch81.sh scripts/tmp-run81.sh; git apply tasks/patch-81.diff && rm tasks/patch-81.diff; AK1/2/5/7 [~]->[x] + Blocker erledigt in tasks/task-81-*.md; bash scripts/factory-commit.sh "fix: stage3-regel in allen pipeline-skills (#81)"; Pipeline ab /review fortsetzen)
