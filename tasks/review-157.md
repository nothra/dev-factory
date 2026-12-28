# Review: Task 157

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)
- [ ] [logik, qualitaet] `.claude/commands/review.md:119` (ebenso `codify.md:75`, `security-review.md:122`) – Die Skills nehmen nur „Ein Sicherheitsrisiko der Factory" von Schritt A aus, nicht den unklaren Fall. Direkt davor schicken `review.md` und `codify.md` „einen Zweifelsfall (im Zweifel Issue)" in Schritt A. Ein Factory-Fund mit unklarer Ausnutzbarkeit kann so öffentlich als Issue landen, gegen D4/AK157.4. „Ein echtes oder mögliches Sicherheitsrisiko der Factory" schreiben, wie in „Vertraulicher Weg". Patch für `.claude/**` nötig.
- [ ] [qualitaet, architektur] `.claude/commands/security-review.md:130` – „A – Sicherheitsrisiko im Projekt / Zweifelsfall im Projekt" nimmt auch Factory-Zweifelsfälle ohne Ausnutzbarkeit aus: Eine klar nicht ausnutzbare Härtung passt weder zu A noch zu B, obwohl sie Issue bleiben soll (D4, AK157.4). Nur das Sicherheitsrisiko einschränken („A – Sicherheitsrisiko im Projekt / sonstiger Zweifelsfall"); Guard `factory-lock-157-tests.sh` mitändern. Patch für `.claude/**` nötig.
- [ ] [logik] `scripts/checks/tests/factory-lock-157-tests.sh:93` – Zwei Aussagen der Regel sind ungeschützt: „In der Task-Datei steht sie immer." (AK157.7, FS157.3) und „Lokal ablegen, Vermerk setzen" (FS157.3). Beide können entfallen, ohne dass die Gruppe rot wird (AK157.10). Nachgeprüft: Der Test nennt keinen der beiden Sätze.

## Nitpicks (optional)
- [ ] [logik] `docs/factory/guidelines/git-workflow.md:255` – „außerhalb der Finding-Abschnitte" schließt `## Empfehlung` und `## Ergebnis` nicht aus. Steht der Vermerk dort vor dem Verdict, liest `report_verdict` keins. Festen Platz nennen, z. B. nach `## Isolation`.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-157-tests.sh` (`repeats_rule_157`) – `'ob es ausnutzbar ist'` ist kein Wortlaut der Regel („ob eine Schwachstelle der Factory ausnutzbar ist") und erkennt ihre Wiederholung nicht.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-157-tests.sh` (FS157.3) – Die Mutation ergänzt auch `deny`, aber `allows_md_157` liest nur `allow`. `deny` prüfen oder Ergänzung und Wortlaut streichen.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-157-tests.sh` (`assert_guarded_157`) – Fast eine Kopie von `assert_guarded_94`; absatzweises Entfernen steht dreimal. Gemeinsamen Helfer in `lib/assert-helpers.sh` prüfen.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-157-tests.sh` (`whole_157`) – Reiner Durchreicher auf `flat_286`.
- [ ] [qualitaet, architektur] `docs/factory/guidelines/git-workflow.md` („Vertraulicher Weg", erster Absatz) – Dass mehrere Dateien abweichend von Regel 1 behandelt werden, ist unausgesprochen und schwer lesbar; Regel 1 verweist nicht darauf.
- [ ] [qualitaet] `docs/factory/guidelines/git-workflow.md` – „ausnutzbare Schwachstelle, auch unklar", „echtes oder mögliches Sicherheitsrisiko" und „Echtes Sicherheitsrisiko" bezeichnen dasselbe.
- [ ] [architektur] `docs/factory/guidelines/git-workflow.md:208` – „Klar nicht ausnutzbare Härtungen bleiben Issues" passt nicht ganz zur Schwellen-Tabelle (Kleinfunde). Der Satz folgt D4.
- [ ] [architektur] `docs/factory/OPERATING.md:202` – Der Abschnitt „Factory-Funde" nennt nur `create_factory_issue`; Verweis auf den „Vertraulichen Weg" ergänzen.
- [ ] [architektur] `CONTRIBUTING.md` – Kein Verweis auf `SECURITY.md`.

## Positives
- Die Regel steht an genau einer Stelle; die Skills verweisen dorthin, und ein Guard prüft das Wiederholungsverbot.
- Die Ablage unter `logs/` ist mit einem echten `git add -A`-Verhaltenstest samt Gegenprobe belegt.
- FS157.1 bis FS157.3 sind in der Regel ausdrücklich behandelt.
- `missing_statements` und `fund_rule_section` liegen in der gemeinsamen Lib; `SECURITY.md` prüft nur die Projekt-Suite.
- Keine neuen Abhängigkeiten, der Seam bleibt unverändert.

## Empfehlung
NEEDS_REWORK
