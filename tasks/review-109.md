# Review: Task 109

Runde 3 – **Circuit Breaker greift.** Grundlage: `git diff origin/main...HEAD` (29 Dateien, HEAD `97d2dc1`), Spec
`docs/specs/spec-109-factory-poll-entfernen.md`, Task-Datei und die Berichte aus Runde 1 und 2. Seit Runde 2 hat sich
nur `97d2dc1` geändert: OPERATING §5.2 (Zeilenumbruch), Task-Datei und dieser Report. Der fachliche Diff (Seam,
Löschungen, Tests, ADRs, CHANGELOG) ist seit Runde 1 unverändert. Drei Runden auf das Delta: Logik, Code-Qualität,
Architektur/Projektregeln.

Nachgeprüft:
- Der AK109.1-Grep (`git grep -l -e factory-poll -e 'factory::' -e FACTORY_CREATE_ISSUE_TOKEN -- ':!tasks/' ':!docs/specs/' ':!docs/factory/lessons/' ':!docs/factory/adr/'`)
  trifft weiterhin nur `CHANGELOG.md`.
- `git ls-files tasks/` listet `tasks/patch-109.diff` weiterhin; der Arbeitsbaum ist sauber. Das `git rm` ist weder
  committet noch gestaged.
- OPERATING §5.2: Der Umbruch ändert nur die Zeilenführung, nicht den Text.

## Kritische Findings (müssen behoben werden)
- [ ] [tasks/patch-109.diff:1] **Dritte Runde offen, eskaliert an den Menschen.** Die Patch-Datei (592 Zeilen) ist
  weiterhin getrackt und würde beim Squash auf `main` landen. Die Behebung ist bekannt und trivial
  (`git rm tasks/patch-109.diff` + Commit vor dem Push), wartet laut Task-Datei aber auf eine Freigabe des Menschen,
  die in keiner Runde erteilt wurde. Ein weiterer `/implement`↔`/review`-Durchlauf ändert daran nichts – der
  Konflikt ist kein Code-, sondern ein Freigabe-Problem.

## Wichtige Findings (sollten behoben werden)
_(keine)_

## Nitpicks (optional)
- [ ] [tasks/task-109-factory-poll-entfernen.md:53] Die Zeile „Review-Runde 1 …“ ist nach dem Edit in `97d2dc1`
  deutlich länger als die übrigen (~150 Zeichen). Rein kosmetisch; beim `git rm`-Commit mit umbrechen.

## Positives
- Das kritische Task-Datei-Finding aus Runde 2 ist behoben: Die Task-Datei meldet den offenen Punkt jetzt
  wahrheitsgemäß (Technische Notizen und Abschnitt „Review-Findings"), kein unbelegter Abschluss mehr.
- Nitpick Zeilenlänge OPERATING §5.2 sauber umgebrochen, ohne inhaltliche Änderung.
- Fachlich weiterhin freigabefähig: Seam, Tests (mutationsfest über `FAKE_REQUIRE_TOKEN`), ADR-Pflege, Ownership,
  CHANGELOG und AK109.1-Grep auf dem Stand von Runde 1.

## Out-of-Scope
Keine neuen Funde. Der Hinweis aus Runde 2 für `/codify` bleibt: `git add -A` in `scripts/factory-commit.sh:89`
sammelt untracked `tasks/patch-<id>.diff` mit ein; ob Ignore-Muster oder Ausschluss, entscheidet `/codify`.

## Empfehlung
NEEDS_REWORK

**Circuit Breaker (Runde 3 von 3):** Nicht weiter iterieren. Eskaliert an den Menschen. Ungelöster Konflikt: Der
einzige verbleibende Blocker (`git rm tasks/patch-109.diff`) braucht eine Freigabe, die der Implement-Schritt nicht
selbst erteilen kann. Nach Freigabe: `git rm tasks/patch-109.diff`, Task-Notiz auf „entfernt in `<sha>`" setzen,
committen – dann ist der Stand ohne weitere Review-Runde freigabefähig.
