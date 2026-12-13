## Codify-Report: Task 112

### Neue Regeln hinzugefügt
- `docs/factory/lessons/factory-workflow.md` + Zeile in `docs/factory/lessons/INDEX.md` – Semantik eines Config-Schlüssels
  geändert: alle erklärenden Stellen per `git grep` auf den Schlüsselnamen finden, Review-Finding mit Zeilenangabe an genau
  dieser Zeile beheben – wegen: AK12 (`factory.config.yml.example`) blieb drei Review-Runden offen und löste den Circuit Breaker aus.

### Keine Änderungen nötig
- Code und Tests: keine Auffälligkeit (Review Runde 4 APPROVED, Security PASSED).

### Empfehlung für nächste Features
- Vor `/pr-shepherd`: AK11-Mutationsbeleg fahren und im PR-Text belegen; `git apply --check tasks/patch-112.diff` und Anwendung
  durch den Menschen (AK14); Suite bzw. Container-Gate grün sehen.
- `tasks/telemetry-raw-112-*.tmp.txt` liegen im Arbeitsverzeichnis und gehören nicht in den Commit (`lessons/build-tooling.md`).
