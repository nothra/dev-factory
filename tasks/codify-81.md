## Codify-Report: Task 81

### Neue Regeln hinzugefügt
- `docs/factory/lessons/factory-workflow.md` + Zeile in `lessons/INDEX.md` – Regeln/Guards für alle Pipeline-Skills: Skill-Liste
  aus den `run_skill`-Aufrufen ableiten, alle Aufrufformen erfassen, Mutationsbeleg je Skill auf frischer Kopie, passender
  Interrupt-Typ – wegen: Regel stand nur in 2 von 7 Skills (stille Exit-0-Läufe), Review W1/W4/W6.

### Keine Änderungen nötig
- Mutation-Aufräumen (W1) und Prosa-Grep (W2) sind durch bestehende Testing-Lessons („Mutation in geteilter Fixture sofort
  zurücknehmen", „Prosa-Regel gegen Fehlermuster reicht nicht") abgedeckt.
- Security-Hinweis „Interrupt-Platzhalter in doppelten Anführungszeichen" steht bereits in `docs/factory/kleinfunde.md`
  (unterhalb der ADR-043-Schwelle, kein Issue).

### Empfehlung für nächste Features
Beim Skill-Text-Rollout (`.claude/commands/**` gesperrt) früh den Patch-Weg planen; die Patch-Workflow-Lesson gilt.
