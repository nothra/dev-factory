## Codify-Report: Task 157

### Neue Regeln hinzugefügt
- `docs/factory/lessons/testing.md` Mutationsprobe über einen von der Aussage unabhängigen Anker – wegen: tautologische
  Probe und Kopie von `assert_guarded` (Review, wichtige Findings).
- `docs/factory/lessons/factory-workflow.md` Beim Aufteilen einer Regel behält der Auffang-Fall seinen Weg – wegen:
  eingeengte Zweifelsfall-Überschrift (Review Runde 2).

Je eine Zeile in `docs/factory/lessons/INDEX.md`.

### Keine Änderungen nötig
- Patch-Ablauf für `.claude/**`: bereits durch vorhandene Lessons abgedeckt.
- Security-Review: keine kritischen oder wichtigen Findings; die zwei Hinweise sind entschiedener Scope.
- Kein Issue und kein Kleinfund angelegt. Die offenen Nitpicks stehen in `tasks/review-157.md`.

### Empfehlung für nächste Features
Skill-Änderungen vor dem Übergeben als Patch auf einer Kopie mit beiden Suiten prüfen.
