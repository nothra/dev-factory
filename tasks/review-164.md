# Review: Task 164

Runde 2 (Stand `398c422`). Runde 1 endete mit NEEDS_REWORK; ihr wichtiges Finding (Zuständigkeit für einen roten Tageslauf)
ist per Entscheidung des Menschen erledigt und in Factory-ADR-067 festgehalten.

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)

Keine.

## Nitpicks (optional)
- [x] [logik, architektur] `docs/factory/adr/067-preflight-erweiterungspunkt-nur-warnend.md:134` – „er blockiert nichts“ gilt nur für den macOS-Job; beim Handstart laufen `lint` und `project-self-test` als Required Checks erneut mit. Nach dem Review korrigiert
- [x] [logik] `docs/factory/adr/067-preflight-erweiterungspunkt-nur-warnend.md:136` – Folge einer Abschaltung nach 60 Tagen (PRs voraussichtlich nicht mergebar) nur angedeutet. Nach dem Review ergänzt
- [x] [architektur] `docs/factory/kleinfunde.md:525` – Leerzeile nach der Überschrift fehlt. Nach dem Review ergänzt
- [ ] [logik] `scripts/project/tests/run-tests.sh:1499` – Guard `taeglich` prüft nur die Form, `99 99 * * *` besteht
- [x] [qualitaet] `scripts/project/tests/run-tests.sh:1478` – Kommentare hier und in `.github/workflows/ci.yml:41` nennen „AK-H1…H4“ von #55, obwohl AK-H2 und der Auslöser aus AK-H1 überholt sind. Im Refactoring korrigiert
- [ ] [qualitaet] `scripts/project/tests/run-tests.sh:1480` – Bedingung wird als Textzeile verglichen; eine gleichwertige Umformulierung macht den Test rot (Muster der Nachbar-Guards)
- [ ] [qualitaet] `scripts/project/tests/run-tests.sh:1497` – Fehlerfall „Zeitplan gelöscht“ macht den Guard rot, hat aber keinen eigenen Mutationsbeleg
- [ ] [qualitaet] `scripts/project/tests/run-tests.sh:1509` – Zeile rund 200 Zeichen lang; Zwischenvariable wäre lesbarer

## Positives
- Bedingung und Auslöser sind getrennt geprüft, die Auslöser je mit Mutationsbeleg.
- `shell-changes` ist samt Erkennungsskript und Fixture-Tests vollständig entfernt.
- Die Entscheidungen des Menschen stehen im ADR-Nachtrag; Spec 55, `OWNERSHIP.md` und `CHANGELOG.md` sind konsistent.
- Im PR-Lauf 52396567334 wurde der macOS-Job übersprungen, `lint` und `project-self-test` waren grün.

## Out of Scope
- `scripts/metrics.sh:98`: CI-Grün-Quote ohne Ereignis-Filter, abgelegt in `docs/factory/kleinfunde.md`.

## Empfehlung
APPROVED
