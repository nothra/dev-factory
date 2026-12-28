# Review: Task 157

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)
- [x] [qualitaet] `scripts/checks/tests/factory-lock-157-tests.sh:131` – Die Mutationsprobe in `assert_skill_157` ist tautologisch: Sie entfernt jeden Absatz mit der geprüften Aussage und prüft, dass die Aussage fehlt. Sie kann nicht rot werden. Block über einen von der Aussage unabhängigen Anfang entfernen (wie `assert_guarded`) oder die Mutations-Assertion streichen. Am Code nachgeprüft.
- [x] [qualitaet] `scripts/project/tests/run-tests.sh:2119` – `security_missing_157`/`assert_security_157` sind eine Kopie von `assert_guarded` aus `lib/assert-helpers.sh`. Durch `assert_guarded … "$SECURITY_157" flat_286 without_paragraph …` ersetzen. Am Code nachgeprüft.

## Nitpicks (optional)
- [ ] [qualitaet] `docs/factory/guidelines/git-workflow.md` („Neutraler Vermerk") – Ein dichter Block, der „keine Checkbox" zweimal sagt; zwei Punkte wären leichter zu befolgen.
- [ ] [qualitaet] `scripts/checks/tests/lib/assert-helpers.sh:12` – Überlange Zeile in der Helfer-Liste.
- [ ] [qualitaet] `.claude/commands/codify.md` (ebenso `review.md`, `security-review.md`) – Die neuen Absätze sind ungleichmäßig umbrochen.
- [ ] [architektur] `docs/factory/guidelines/git-workflow.md` (Aufräum-Anleitungen) – Bei `git worktree remove` fehlt ein Hinweis, dass ein ungemeldetes `logs/vertraulich-<task-id>.md` verloren geht.

## Positives
- Logik und Architektur ohne kritische oder wichtige Findings; alle Akzeptanzkriterien und Fehlerszenarien sind abgebildet.
- Die Regel steht an genau einer Stelle, die Skills verweisen nur.
- AK157.6 ist ein echter Verhaltenstest mit Gegenprobe.
- Die Seitengrenzen der Suiten sind eingehalten.

## Empfehlung
NEEDS_REWORK

Dritte Review-Runde: Circuit Breaker. Es wird nicht weiter iteriert, der Mensch entscheidet. Entscheidung 2026-12-28: beide wichtigen Findings beheben, ohne weitere Review-Runde.
