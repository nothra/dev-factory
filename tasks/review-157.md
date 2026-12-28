# Review: Task 157

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)
- [ ] [logik] `docs/factory/guidelines/git-workflow.md:250` – Die Regel sagt nicht, wo der neutrale Vermerk im Report steht. Die Report-Gerüste von `/review` und `/security-review` bieten für Funde nur `- [ ]`-Zeilen, und `count_section_items` zählt jede davon unter „Kritische" und „Wichtige Findings". Ein Vermerk in Checkbox-Form setzt NEEDS_REWORK bzw. NEEDS_FIXES und blockiert den Merge, entgegen D5. Festlegen: eigene Zeile ohne `- [ ]` außerhalb der Finding-Abschnitte, ohne Einfluss auf Empfehlung und Ergebnis. Zählverhalten per Repro bestätigt (Checkbox: 1, Zeile: 0).
- [ ] [logik, qualitaet] `.claude/commands/security-review.md:130` – Die Überschrift „A – Sicherheitsrisiko / Zweifelsfall … (Projekt-Fund bzw. Eigenbetrieb)" ist nicht auf Projekt-Funde eingeschränkt und liest sich für Factory-Risiken im Eigenbetrieb weiter als Issue-Weg. Der Nachsatz „gilt das nicht" in Zeile 141 lässt sich auf den letzten Teilsatz beziehen (AK157.8). Höhere Stufe nach `qualitaet`, weil es genau den Widerspruch betrifft, den AK157.8 ausschließt. Patch für `.claude/**` nötig.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-157-tests.sh:136` – Je Skill sind nur drei Phrasen verankert. „im Projekt" in Schritt A der drei Skills und der Nachsatz in `security-review.md` haben keine Assertion; sie können entfallen, ohne dass die Gruppe rot wird (AK157.10).
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-157-tests.sh:110` – „der Vermerk ist keine Checkbox-Zeile" prüft nur die Testkonstante `NOTE_157` und kann durch keine Änderung am Produktionsstand rot werden. Die Zeile aus `git-workflow.md` prüfen oder die Assertion streichen.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-157-tests.sh:47` – `missing_157` ist eine wörtliche Kopie von `missing_94`, `rule_section_157` baut `rule_section_94` nach, `security_missing_157` in der Projekt-Suite ist dieselbe Schleife ein drittes Mal. Nach `scripts/checks/tests/lib/assert-helpers.sh` ziehen, das beide Suiten sourcen.
- [ ] [architektur] `CHANGELOG.md:6` – Unter „Unreleased" fehlt der Eintrag zu #157. Konsumenten bekommen ein geändertes Verhalten und eine neue Handlungspflicht (selbst melden); daraus entstehen die Release-Notes (Factory-ADR-063 D6).

## Nitpicks (optional)
- [ ] [logik, architektur] `docs/factory/guidelines/git-workflow.md:241` – „für jeden Fund an einer Datei der Seite `factory`" erfasst Factory-Funde ohne Dateibezug nicht, die Regel 1 derselben Sektion kennt. „für jeden Factory-Fund" (wie ADR-043 Decision 8).
- [ ] [logik] `docs/factory/guidelines/git-workflow.md:220` – „Bei mehreren Dateien entscheidet die zuerst genannte": Eine Schwachstelle über eine Projekt- und eine Factory-Datei kann so öffentlich als Issue landen. Für Sicherheitsfunde sollte eine beteiligte Factory-Datei genügen.
- [ ] [logik] `docs/factory/guidelines/git-workflow.md:254` – Beim Meldeziel steht nur `factory.defaults.yml`; ein Override in `factory.config.yml` bleibt unerwähnt.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-157-tests.sh:143` – Die Mutationsprobe in `assert_skill_157` entfernt die gesuchte Phrase und prüft, dass sie fehlt; das ist immer grün. Den Absatz entfernen.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-157-tests.sh:133` – `"Edit(*.md)"` wird irgendwo in `settings.factory.json` gesucht; in `deny` statt `allow` bliebe der Test grün.
- [ ] [qualitaet] `docs/factory/guidelines/git-workflow.md:201` – Die eingeschobene Ausnahme trennt die Zweifelsregel vom Satz „Abgrenzungskriterium für die letzte Zeile". Eigener Absatz.
- [ ] [qualitaet, architektur] `.claude/commands/review.md:119` (ebenso `security-review.md:122`, `codify.md:75`) – „auch wenn unklar ist, ob es ausnutzbar ist" wiederholt D4, obwohl die Skills nur verweisen sollen (AK157.8). Patch für `.claude/**` nötig.
- [ ] [qualitaet] `.claude/commands/codify.md:76` (ebenso `review.md:120`) – Ungleichmäßiger Zeilenumbruch.
- [ ] [architektur] `docs/factory/lessons/factory-workflow.md:1489` – Die Lesson kennt als Ablage nur `create_issue_idempotent` oder `kleinfunde.md`; für Factory-Sicherheitsfunde ist beides jetzt verboten. Kurzer Verweis auf den „Vertraulichen Weg".

## Positives
- Die Regel steht an genau einer Stelle (`git-workflow.md`, „Vertraulicher Weg"); Tabelle, Zweifelsregel und Ziel-Tabelle sind nachgezogen.
- FS157.1 bis FS157.3 sind ausdrücklich geregelt; auch der Fehlerfall endet ohne öffentliche Ablage.
- AK157.6 ist ein echter Verhaltenstest (`git add -A` mit dem ausgelieferten Ignore-Fragment) mit Gegenprobe.
- Die Trennung der Suiten ist eingehalten: `SECURITY.md` prüft nur die Projekt-Suite.
- Keine neuen Abhängigkeiten, `create-issue.sh` bleibt unverändert; der ADR-Nachtrag hält Alternativen und Folgen fest.

## Empfehlung
NEEDS_REWORK
