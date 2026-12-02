# Review: Task 76

Iteration 2 (von max. 3, Circuit Breaker): drei Runden (Logik, Code-Qualität, Architektur) gegen
`git diff origin/main...HEAD` (Stand `323d94c`). Maßstab: Issue #76 und `tasks/task-76-status-checkboxen-gate.md`.

Iteration 1 (1 kritisch, 7 wichtig, 8 Nitpicks): alle behoben bis auf zwei bewusst teilweise – `task-checkboxes` als
Required Check trägt ein Mensch nach dem Merge ein (ADR-029-Nachtrag, „Offen" in der Task-Datei); die Vorlagen-Zeile
`- [ ] GIVEN …` ersetzt nur `/requirements` (sonst Gate rot, fail-closed, vertretbar).

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)
- [ ] .claude/commands/pr-shepherd.md Schritt 6.4/6.5 + .github/workflows/factory-task-checkboxes.yml – Zeitfenster: der Push in 6.3 läuft noch im Draft (Job übersprungen = grün); liest 6.5 `mergeStateStatus` bevor GitHub den `ready_for_review`-Run angelegt hat, kann `CLEAN` → `gh pr merge --squash` ohne serverseitiges Gate kommen. Unwahrscheinlich (CI aus 6.3 läuft meist noch → `--auto`), Inhalt deckt das lokale Gate 6.2 ab; Text in 6.4 und Workflow-Kommentar verschweigen es. Mindestens dokumentieren, besser vor 6.5 auf einen `task-checkboxes`-Run mit Success warten.
- [ ] .claude/commands/bug-fix.md:60 – „… und übrige Checkboxen abhaken" ist als „alle Status-Haken" lesbar (`Review bestanden` etc. ohne gelaufene Schritte) – das Gate würde grün und die Haken wertlos. Auf Akzeptanzkriterien einschränken; `In Bearbeitung` in bug-fix.md ist vom Test nicht abgesichert.
- [ ] scripts/checks/tests/run-tests.sh (Block #76, `line_76` mit `tail -1`) – Reihenfolge-Test nimmt das letzte Vorkommen in der ganzen Datei; nachgewiesen: `gh pr ready` zurück in Schritt 5b bleibt grün. Je Anker genau ein Vorkommen verlangen oder die Suche auf `### Schritt 6` … `## Regeln` begrenzen.
- [ ] scripts/checks/tests/run-tests.sh (Block #76, `INCOMPLETE_OUTCOME`-Assert) – der String steht auch in 6.2; Löschen der Eskalation in 6.6 bleibt grün. Anker `INCOMPLETE_OUTCOME "Endzustand nicht erreicht` als letzten Schritt in `order_76`.
- [ ] scripts/checks/tests/run-tests.sh (Lib-Direktaufruf) / scripts/lib/verify-final-state.sh:131-135 – Repo ohne origin scheitert schon an der Push-Prüfung; ein Mutant mit `false` statt `true` bleibt grün; der Test ruft das echte `gh` (nicht hermetisch). Bare origin + Push + gh-Stub (Draft) → „PR noch Draft" erwarten.
- [ ] docs/factory/OPERATING.md:238-256 (§0.7), :680-682 – kein Einrichtungsschritt für `task-checkboxes` im Konsumenten; der ADR-029-Nachtrag verlangt ihn „in jedem Konsumenten", nennt aber (anders als `factory-integrity`) keinen Einrichtungsschritt. §0.7 verallgemeinern und im Nachtrag verweisen.

## Nitpicks (optional)
- [ ] .claude/commands/pr-shepherd.md 6.1 – „Schritt 5 … Schritt 6" innerhalb von Schritt 6 verwechselbar; „6.5"/„6.6".
- [ ] .claude/commands/pr-shepherd.md 6.2 – nach dem Interrupt bleibt eine uncommittete Task-Datei mit gesetztem Haken; im Interrupt-Text nennen.
- [ ] scripts/lib/verify-final-state.sh – Direktaufruf mit `git branch --show-current`, run-pipeline.sh:843 mit `rev-parse --abbrev-ref HEAD`; beide fail-closed, aber zwei Ableitungen. Außerdem einzige Lib mit Direktaufruf, Kopfzeile sagt „sourcebare Lib", Direktmodus ohne `set -uo pipefail`; Muster wäre ein Wrapper unter `scripts/checks/`.
- [ ] scripts/checks/tests/run-tests.sh (Block #76) – Anker mit Einrückung (`'  gh pr ready '`) und Roh-Zeilen statt `flat_286`: Umformatieren macht rot (fail-safe, Fehlalarm).
- [ ] scripts/checks/tests/run-tests.sh (Block #76) – kein Fall `* [ ]`; ein auf `- ` verengtes Muster bliebe grün.
- [ ] scripts/checks/tests/run-tests.sh (Block #76) – `bash -c ". '$SCRIPTS_DIR/…'"` bricht bei `'` im Pfad; Pfad als `$1` übergeben.
- [ ] docs/factory/OPERATING.md:448 – Abhilfe-Spalte bei `INCOMPLETE_OUTCOME` ohne „offene Checkbox abhaken" für den Fall Merge-Gate rot.
- [ ] docs/factory/adr/029-branch-protection-main-ruleset.md:44-46 – Check-Liste im Abschnitt „Decision" ohne Querverweis auf `task-checkboxes` (Präzedenz `factory-integrity`).
- [ ] CHANGELOG.md:13-18 – Konsumenten-Hinweis ohne „vor dem Update abgezweigte Branches hängen nach dem Eintragen auf ‚Expected – Waiting for status', rebasen".
- [ ] (out-of-scope, bestand vorher) scripts/lib/verify-final-state.sh – bei gh-Fehler und fehlendem origin wird der Push-Zustand statt des PR-Grunds gemeldet.

## Positives
- Kritisches Finding aus Iteration 1 sauber behoben: Haken → Gate → Commit → `gh pr ready` → Merge → Nachweis über die Lib, eine Definition von „Endzustand".
- Gate trennt grep-Exit 0/1/2; der fail-closed-Fall über einen ins Leere zeigenden Link ist auch als root im Container rot.
- Haken→Skill-Tabelle mit Vorbedingung „gleiche Anzahl wie die Vorlage"; eigener Workflow hält `ready_for_review` von den übrigen Factory-Jobs fern, mit Guard.

## Empfehlung
NEEDS_REWORK
