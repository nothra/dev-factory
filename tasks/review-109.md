# Review: Task 109

Runde 2. Grundlage: `git diff origin/main...HEAD` (29 Dateien, HEAD `6b6841e`), Spec
`docs/specs/spec-109-factory-poll-entfernen.md`, Task-Datei und der Bericht aus Runde 1. Seit Runde 1 hat sich nur
`6b6841e` geändert: OPERATING §0.4 und §5.2, ADR-018, Task-Datei und dieser Report. Der fachliche Diff aus Runde 1
(Seam, Löschungen, Tests, ADRs, CHANGELOG) ist unverändert, daher wird er nicht noch einmal komplett durchgesehen. Drei
Runden auf das Delta: Logik, Code-Qualität, Architektur/Projektregeln.

Nachgeprüft:
- Der AK109.1-Grep (`git grep -l -e factory-poll -e 'factory::' -e FACTORY_CREATE_ISSUE_TOKEN -- ':!tasks/' ':!docs/specs/' ':!docs/factory/lessons/' ':!docs/factory/adr/'`)
  trifft weiterhin nur `CHANGELOG.md`.
- `git ls-files tasks/` listet `tasks/patch-109.diff` weiterhin, und `git status` ist sauber. Das `git rm` ist also
  weder committet noch gestaged. Keine andere `tasks/patch-*.diff` ist getrackt; `review-*.md` werden dagegen
  regulär mitgeführt.
- OPERATING: Die Überschriften laufen 0.1–0.8, 1.1, 1.2, 1.4 und 4.1–4.3. Das deckt sich mit der neuen Begründung bei
  §0.4.

## Kritische Findings (müssen behoben werden)
- [ ] [tasks/patch-109.diff:1] Das kritische Finding aus Runde 1 ist **nicht behoben**. Die Patch-Datei (592 Zeilen)
  ist auf HEAD weiterhin getrackt und würde beim Squash auf `main` landen. `6b6841e` enthält kein `git rm`.
  Beheben mit `git rm tasks/patch-109.diff` und einem Commit vor dem Push. Die Lesson in
  `docs/factory/lessons/factory-workflow.md` (stale `tasks/patch-<id>.diff` vor `/pr-shepherd` entfernen) gilt hier
  direkt.
- [ ] [tasks/task-109-factory-poll-entfernen.md:38-39] Die Task-Datei behauptet einen Zustand, den es nicht gibt:
  „im Review-Nachlauf per `git rm` entfernt“. Auch der Abschnitt „Review-Findings“ (Zeile 51) meldet das kritische
  Finding als „behoben“. Beides stimmt erst nach dem Fix oben. Die Task-Datei ist der Nachweis für das Done-Gate, deshalb
  darf sie keinen unbelegten Abschluss melden. Die Notiz entweder zusammen mit dem `git rm` committen oder bis dahin als
  offen formulieren.

## Wichtige Findings (sollten behoben werden)
_(keine)_

## Nitpicks (optional)
- [ ] [docs/factory/OPERATING.md:512] Die Zeile zu `$GITHUB_STEP_SUMMARY` ist mit dem neuen Halbsatz deutlich länger
  als die umgebenden Zeilen (~130 statt ~110 Zeichen). Das ist rein kosmetisch und hat keine Auswirkung auf das
  Rendering.

## Positives
- Drei der vier Nitpicks aus Runde 1 sind sauber umgesetzt:
  - Die ADR-018-Hinweise sind durch eine `>`-Leerzeile getrennt.
  - Die Begründung bei OPERATING §0.4 benennt jetzt ehrlich, dass nur 0.4 als Platzhalter bleibt und 1.3/4.4 eine
    Lücke hinterlassen. Das stimmt mit den tatsächlichen Überschriften überein.
  - Der §5.2-Halbsatz löst den scheinbaren Widerspruch „nur lokal“ vs. `$GITHUB_STEP_SUMMARY` auf.
- Der tote Anker im historischen ADR-008-Text bleibt bewusst stehen, und die Task-Datei begründet das nachvollziehbar
  (ADR-Text ist Historie, AK109.1).
- AK109.8 ist jetzt belegt: Syntaxprüfung, Suite (3530/0) und Projekt-Check sind grün, mit Verweis auf die
  Hook-Läufe von `302b96c`.
- Fachlich gibt es weiterhin keinen Nacharbeitsbedarf. Seam, Tests (mutationsfest über `FAKE_REQUIRE_TOKEN`),
  ADR-Pflege, Ownership und CHANGELOG sind auf dem Stand von Runde 1 freigabefähig.

## Out-of-Scope
Keine Funde oberhalb der Schwelle, weder Issue noch Kleinfund angelegt. Ein Hinweis für `/codify`: Die Ursache ist
das `git add -A` in `scripts/factory-commit.sh:89`. Es sammelt untracked `tasks/patch-<id>.diff` mit ein, und die
Behebung wurde danach nur in der Task-Datei notiert, nicht ausgeführt. Ob ein Ignore-Muster oder ein Ausschluss in
`factory-commit.sh` nötig ist, entscheidet `/codify`; die bestehende Lesson deckt nur das Entfernen ab.

## Empfehlung
NEEDS_REWORK

Einziger Grund ist dasselbe Artefakt wie in Runde 1: `tasks/patch-109.diff` muss per `git rm` aus dem Branch, und
die Task-Datei muss das im selben Commit wahrheitsgemäß festhalten. Danach ist der Stand ohne weitere Runde
freigabefähig. Das ist Runde 2 von maximal 3: Bleibt das Finding auch in Runde 3 offen, greift der Circuit Breaker
und es wird an den Menschen eskaliert.
