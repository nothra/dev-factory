## Codify-Report: Task 46

### Neue Regeln hinzugefügt
- `docs/factory/lessons/factory-workflow.md` + Zeile in `docs/factory/lessons/INDEX.md` (Trigger: `/architecture`,
  `/requirements`, `/review` bei ADR/Spec, das ein Feature entfernt oder ablöst) – wegen: ADR-068 führte die betroffenen
  Stellen als Liste aus dem Gedächtnis; drei Review-Runden fanden je neue Fundstellen (Token/Denylist, Skill-Texte/Haupttest,
  ADR-013 E4/ADR-045 E8) bis zum Circuit Breaker. Regel: `git grep` vor dem Schreiben, im ADR eine Grep-Regel statt Liste,
  Konsequenz für behaltene Teile prüfen.

### Keine Änderungen nötig
- Zitat eines Herkunftsbegriffs in `review-46.md` machte Guard C1 rot: einmaliger Fall, durch die vorhandene Regel
  „Herkunftsbegriffe nur qualifiziert“ (`PROJECT-CONTEXT.md`) abgedeckt – keine eigene Lesson.
- Die feste ADR-Nummernliste im Guard `#426 AK-B1` ist beabsichtigt (Pin der ausgelieferten Suite) – kein Fund.
- Die zwei Security-Hinweise (Token-Aufräumen bei Konsumenten für A, Release-Bedingung vor Verkleinerung für B) stehen
  bereits in ADR-068 §2/§5/„Offen für B“ und in `tasks/security-46.md`; Anlage von A und B erst nach Freigabe (AK7) –
  daher weder Issue noch Kleinfund.

### Empfehlung für nächste Features
- Folge-Task A: Aufräum-Anweisung (Token widerrufen, Environment `factory-poll` löschen) in den CHANGELOG-Eintrag aufnehmen.
- Folge-Task B: Konsumenten-Check erst verkleinern, wenn die Release-Bedingung „Tag nur von grünem `factory-self-test`“
  erzwungen ist.
