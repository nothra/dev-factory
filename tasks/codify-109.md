## Codify-Report: Task 109

### Neue Regeln hinzugefügt
- `docs/factory/lessons/INDEX.md`, Gruppe `factory-workflow` – nach `git apply` die untracked `tasks/patch-<id>.diff`
  vor dem ersten Commit entfernen – wegen: `factory-commit.sh` (`git add -A`) committete `patch-109.diff` in `302b96c`;
  Review-Finding kritisch über drei Runden (Circuit Breaker), das Entfernen per `git rm` brauchte eine Freigabe.

### Keine weiteren Änderungen nötig
Security-Review (PASSED) und Refactoring brachten keine weiteren Muster. Die Regel „Grep-Regel statt Liste bei
entfernenden ADRs“ steht schon als Lesson aus Factory-Task #46.

### Offener Fund (noch anzulegen)
- Issue „factory-commit.sh committet untracked tasks/patch-<id>.diff mit“ (Art `bug`, Aspekt `factory-pipeline`):
  funktionaler Defekt mit reproduzierbarem Auslöser, daher über den Seam (`create_issue_idempotent`). Die Anlage
  blieb in dieser nicht-interaktiven Sitzung ohne Freigabe und ist nachzuholen. Fix-Ansatz: `tasks/patch-*.diff`
  vom Staging ausnehmen, mit Test.

### Empfehlung für nächste Features
Nach dem Merge E-A3 mit Freigabe ausführen: Labels `factory::*` löschen, Environment `factory-poll` samt Secret
entfernen und den Fine-grained PAT widerrufen.
