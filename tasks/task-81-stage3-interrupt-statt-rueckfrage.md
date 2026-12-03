# Task 81: stage3-interrupt-statt-rueckfrage

## Status
- [x] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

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
  → Variable heißt `ORCHESTRATOR_81` (Kommentar am Ort); (2) C1-Herkunftsbegriffe: `tch-gastro-services#212` im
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

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `fix/81-stage3-interrupt-statt-rueckfrage`
Erstellt: 2026-12-03 22:40

~~Blocker 2026-12-03: Pipeline pausiert – PUSH_GATE_BLOCKED~~ (erledigt, siehe „Blocker"): Patch fuer gesperrte .claude/commands/*.md liegt als tasks/patch-81.diff vor (git apply --check ok, #81-Guard auf gepatchter Kopie 18/18 gruen); ohne Apply ist der Guard rot. Nichts committet: Wegwerf-Skripte scripts/tmp-*81.sh liegen noch im Baum, rm ist nicht freigegeben. (rm scripts/tmp-make-patch81.sh scripts/tmp-run81.sh; git apply tasks/patch-81.diff && rm tasks/patch-81.diff; AK1/2/5/7 [~]->[x] + Blocker erledigt in tasks/task-81-*.md; bash scripts/factory-commit.sh "fix: stage3-regel in allen pipeline-skills (#81)"; Pipeline ab /review fortsetzen)
