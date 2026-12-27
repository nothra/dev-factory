# Review: Task 158

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)

## Nitpicks (optional)
- [ ] [qualitaet] `factory.defaults.yml:94` – Das `@reason` begründet, warum 8 zu wenig war, aber nicht, warum der neue Wert 20 ist.
- [ ] [logik, architektur] `factory.defaults.yml:94`, `CHANGELOG.md:10` – „15 von 22 Läufen" nennt weder, dass die Turns aus Input-Tokens abgeleitet sind, noch dass Task 66 keine Telemetrie-CSV hat (Beleg in `tasks/codify-66.md`).
- [ ] [logik] `scripts/checks/tests/run-tests.sh:3527` – AK17 erwartet `codify:20`, `docs/specs/spec-49-turn-limit-implement.md:102` nennt weiter 8; ein Verweis auf #158 würde die Abweichung erklären.

## Positives
- Minimaler Diff im Scope: ein Config-Wert, beide Test-Pins, CHANGELOG, erledigter Kleinfund gelöscht; `pr-shepherd` unverändert.
- Verhalten ist über den Dry-Run von `run-pipeline.sh` abgedeckt, nicht nur der YAML-Wert.
- Keine zweite, veraltete Angabe des Codify-Limits in Guidelines, Skills, ADRs oder `OPERATING.md`.
- Die Zahlen (15 von 22) wurden gegen `tasks/telemetry-*.csv` nachgerechnet.

## Empfehlung
APPROVED
