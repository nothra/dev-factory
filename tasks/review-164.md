# Review: Task 164

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)
- [ ] [architektur] `docs/factory/adr/067-preflight-erweiterungspunkt-nur-warnend.md:127` – Der Nachtrag legt nicht fest, wer einen roten Tageslauf bemerkt und was dann zu tun ist. Bisher stand das Rot am PR; jetzt sieht weder `/pr-shepherd` noch `scripts/factory-release-check.sh` (fragt nur `factory-self-test` ab) den Lauf. Eine bash-3.2-/BSD-Abweichung kann so unbemerkt in ein Release gehen. Wichtig, weil der Job die einzige macOS-Prüfung ist und schon einen echten Fehler fand (#134). Vorschlag: Zuständigkeit im Nachtrag festlegen, z. B. „vor jedem Release den letzten macOS-Lauf ansehen“

## Nitpicks (optional)
- [ ] [logik, architektur] `.github/workflows/ci.yml:45` – Ein Handstart mit `--ref <branch>` läuft auf dem Head-Commit des Branches. Ohne Runner kann der abgebrochene Job damit am PR wieder rot erscheinen (nicht an einem echten Lauf geprüft). Halbsatz im ADR-Nachtrag unter „Grenze“
- [ ] [logik] `.github/workflows/ci.yml:14` – GitHub deaktiviert Workflows mit `schedule` in öffentlichen Repos nach 60 Tagen ohne Aktivität. Das träfe wohl auch die Required Checks `lint` und `project-self-test` aus derselben Datei (nicht nachgeprüft); fail-closed und mit `gh workflow enable ci.yml` behebbar. Satz unter „Grenze“
- [ ] [logik] `scripts/project/tests/run-tests.sh:405` – Testname „denselben Trigger wie vorher“ stimmt nicht mehr; die Prüfung selbst bleibt richtig
- [ ] [logik, qualitaet, architektur] `docs/specs/spec-55-suite-im-linux-container.md:46` – Scope-Punkt nennt weiter „nur bei Shell-Änderungen“ ohne Überholt-Vermerk
- [ ] [qualitaet, architektur] `docs/factory/adr/067-preflight-erweiterungspunkt-nur-warnend.md:80` – Zeile ist rund 200 Zeichen lang, der Absatz bricht bei rund 120 um
- [ ] [qualitaet] `.github/workflows/ci.yml:41` – Kommentar wiederholt die Begründung aus dem ADR-Nachtrag, ohne auf ihn zu verweisen
- [ ] [qualitaet] `scripts/project/tests/run-tests.sh:1495` – Für die drei neuen Auslöser-Prüfungen fehlt ein Mutationsbeleg; vor der Umstellung waren alle drei nachweislich rot

## Positives
- Bedingung und Auslöser sind getrennt geprüft: Ein entfernter Zeitplan fällt auf, statt den Job still zu überspringen.
- `shell-changes` ist samt `needs`, Erkennungsskript und Fixture-Tests vollständig entfernt.
- Die Required Checks haben keine neue Bedingung bekommen; der Job bleibt auf der Seite `project`.
- Die Messzahlen im Nachtrag passen zu einer eigenen API-Abfrage der Perspektive logik.

## Out of Scope
- `scripts/metrics.sh:98`: Die CI-Grün-Quote zählt Läufe ohne Filter auf das Ereignis, abgebrochene Tagesläufe also als nicht grün. Kein neues Problem, vorher drückten die abgebrochenen PR-Läufe die Quote. Abgelegt in `docs/factory/kleinfunde.md`.

## Empfehlung
NEEDS_REWORK
