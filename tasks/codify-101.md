## Codify-Report: Task 101

### Neue Regeln hinzugefügt
- `docs/factory/lessons/testing.md` + Zeile in `docs/factory/lessons/INDEX.md` (Gruppe testing): „Skip-Meldung eines Hooks darf nur
  behaupten, was der Hook selbst garantiert – Signal und Wirkung trennen" – wegen: `pre-push.sh` meldete bei einem reinen Tag-Push
  „Projekt-Suiten übersprungen", obwohl nur `10-project-tests.sh` das Signal `FACTORY_PUSH_TAGS_ONLY` auswertet; die Fixture
  zementierte den Widerspruch (Review-Runde 2). Dazu: Suchmuster einer Fehler-Assertion muss in der Grün-Ausgabe fehlen
  (schwache Assertion fiel erst durch Mutante M7 auf).

### Keine Änderungen nötig
- `CLAUDE.md`/Guidelines: kein generisches Muster außerhalb der Testing-Lesson. Die übrigen Funde (Testnamen-Präfix, doppelter
  Fixture-Aufbau, CHANGELOG-Wortlaut) sind Einzelfälle ohne Wiederholung. Mutationsbeleg M1–M10 und Fixture-Wurzel mit Gate-Kopie
  folgten bereits bestehenden Lessons und liefen ohne Fehler.
- Kein neuer Check: die Skip-Meldung ist über die Assertion in `factory-lock-101-tests.sh` bewacht.

### Empfehlung für nächste Features
- Offen (Schritt A, braucht Freigabe des Menschen): Issue „Hook-Rumpf-Drift nach Factory-Update erkennen" (`bug`, `tech-debt`);
  die Anlage wurde in dieser Session bewusst nicht ausgeführt (siehe `tasks/review-101.md` → Out-of-Scope).
- Nach dem Merge Konsumenten auf `bash scripts/install-hooks.sh` hinweisen (steht im CHANGELOG).
