## Codify-Report: Task 60

### Neue Regeln hinzugefügt
_keine_ – die Task selbst war der Nachtrag von sechs Lessons (L1–L6, siehe Task-Datei). Review (APPROVED, 0 kritisch /
0 wichtig / 3 Nitpicks) und Security-Review (PASSED) liefern kein neues Fehler-Muster, das eine weitere Regel trägt.

### Keine Änderungen nötig
- Nitpick 1 (`###` statt `##` bei neuen Einträgen): Einzelfall, die Spec schrieb `###` vor; im `/refactor`-Pass behoben.
  Für eine Regel zu schwach (reine Formatfrage, Dateien ohnehin gemischt).
- Nitpicks 2 und 3: bewusst unverändert (Beispielcode erkennbar als Muster, Querverweis wäre Zusatz-Scope).
- Die Zähl-Lücke bei der Lesson „Debug-/Lint-Artefakte" (fehlende Nachträge zu nothra/tch-gastro-services#372 und
  Factory-Task #47) steht bereits als Kleinfund in `docs/factory/kleinfunde.md` (Schwelle B, ADR-043) – kein Issue nötig.

### Empfehlung für nächste Features
Sammel-Tasks aus mehreren Issues haben keine Konvention (Task-ID = erstes Issue, weitere `Closes` von Hand). Tritt das
öfter auf, ein Issue für eine Konvention in `start-work.sh`/`git-workflow.md` anlegen; bei einem Einzelfall genügt der
Vermerk in der Task-Datei.
