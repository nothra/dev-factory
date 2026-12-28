## Codify-Report: Task 156

### Neue Regeln hinzugefügt
Keine neue Lesson, zwei Nachträge an vorhandenen (`docs/factory/lessons/factory-workflow.md` und `INDEX.md`):

- „CHANGELOG-Eintrag gehört zur Änderung an ausgelieferten Dateien" – wegen: Rezidiv. Der Konsumenten-Hinweis war nur
  für den PR-Text verlangt, im `CHANGELOG.md` fehlte die Umbenennung von `FACTORY_STAGE` (wichtiges Finding der ersten
  Review-Runde). Der Trigger gilt jetzt auch für `/requirements`.
- „Akzeptanzkriterium mit Binär-Artefakt am PR" – wegen: AK156.11 (Sichtprüfung der Diagramme) war nur durch einen
  Menschen erfüllbar.

### Keine Änderungen nötig
- Verklebter Aufruf `tr'\n'` beim Refactoring (Commits `1a31d98`, `144c479`): deckt die Lesson aus Factory-Task #61 ab
  („danach auf Verklebung suchen").
- Zweite Kopie der Skill-Ermittlung: in `/refactor` behoben, vorhandene Lessons zu Test-Helfern decken das ab.
- Security-Review: keine Findings; der Hinweis zum Wegfall von `FACTORY_STAGE` ist in Spec, Factory-ADR-004 und
  `CHANGELOG.md` entschieden.
- Out-of-Scope-Funde liegen bereits in `docs/factory/kleinfunde.md`; kein neues Issue, kein neuer Check.

### Empfehlung für nächste Features
Die CHANGELOG-Regel wurde trotz Lesson erneut verletzt. Beim nächsten Vorkommnis statt eines weiteren Nachtrags einen
Guard prüfen.
