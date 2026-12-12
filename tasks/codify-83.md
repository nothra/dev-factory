## Codify-Report: Task 83

### Neue Regeln hinzugefügt
Keine.

### Keine Änderungen nötig
Review (APPROVED) und Security-Review (PASSED) fanden keine Defekte; die offenen Punkte sind der noch
anzuwendende Patch (Blocker, kein Fehlermuster) und Nitpicks. Die Lernpunkte der Task sind bereits als Lessons
in `docs/factory/lessons/factory-workflow.md` abgedeckt:
- Guard prüft Dateien, die nur per `.claude/**`-Patch änderbar sind → Tests bleiben bis zum Apply rot
  (Lesson „Neuer Guard prüft Dateien … nur per Patch änderbar", Factory-Task #45; RED 19/23 hier belegt).
- Von Hand geschriebener Patch ohne `git apply --check` → Lesson „Patch NICHT von Hand schreiben"
  (nothra/tch-gastro-services#94). In dieser Session war jedes Werkzeug zur Verifikation gesperrt; das Risiko
  bleibt, bis der Mensch `git apply --check` ausführt (siehe Empfehlung).
- Namenskonvention geändert, Pfad-Bauer per `grep` suchen → Lesson aus Factory-Task #67; Task 83 ist genau
  dieser Nachzug für die Skill-Prosa, jetzt mit Guard gegen Rückfall.

Kleinfund (unterhalb der Schwelle, ADR-043) bereits von `/security-review` in `docs/factory/kleinfunde.md`
abgelegt: Guard erkennt `${ARGUMENTS}`/`$1`-Schreibweisen nicht. Kein weiterer Fund.

### Empfehlung für nächste Features
Vor dem Push: `git apply --check tasks/patch-83.diff`, `git apply tasks/patch-83.diff`,
`bash scripts/checks/tests/factory-lock-83-tests.sh` (erwartet 23 grün), Skills committen, `tasks/patch-83.diff`
entfernen, AK1–AK4 auf `[x]`. Scheitert `git apply --check` am handgeschriebenen Patch (leere Kontextzeilen),
den Patch programmatisch neu erzeugen statt flicken.
