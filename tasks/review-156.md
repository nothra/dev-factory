# Review: Task 156

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)

Keine.

## Nitpicks (optional)
- [ ] [logik, qualitaet, architektur] `.claude/commands/pipeline.md:43` – „zum dritten Mal `NEEDS_REWORK`" gilt nur beim Default `MAX_REVIEW_ITERATIONS=2`. `docs/factory/OPERATING.md:122-123` schränkt mit „standardmäßig" ein, der Skill nicht. Nitpick, weil der Exit-Code und der Verweis auf `OPERATING.md` stimmen; Änderung über den Patch-Weg.
- [ ] [logik] `docs/factory/GLOSSAR.md:35-36` – „ersetzt `/bug-fix` die Spec aus Phase 1" ist unvollständig: Laut `docs/factory/OPERATING.md:68` ersetzt der Weg Spec und `/implement`.
- [ ] [logik] `docs/factory/OPERATING.md:93-96`, `:110` – In beiden Diagrammen fehlt der Weg ohne `/pr-shepherd` (Merge ohne Shepherd bzw. Ende nach Schritt 6). Laut Task-Datei nach der Sichtprüfung bewusst offen.
- [ ] [logik] `docs/factory/OPERATING.md:120-123` – Die Haltepunkte nennen den Abbruch vor Schritt 1 nicht (Preflight, fehlende Gate-Kommandos); der Preflight steht erst in Abschnitt 1.2.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-156-tests.sh:96`, `:99-107` – `skills_156` bildet `pipeline_skills_81` (`scripts/checks/tests/run-tests.sh:10019`) fast wörtlich nach. Ein Helfer in `lib/` verhinderte, dass beide auseinanderlaufen. Laut Task-Datei bewusst offen.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-118-tests.sh:61` – Der Testname sagt „in der Reihenfolge des Skripts", verglichen wird mit der festen Liste `want_steps_118`. Treffender: „in der festen Reihenfolge".
- [ ] [qualitaet] `docs/factory/OPERATING.md:406`, `scripts/checks/tests/factory-lock-157-tests.sh:126`, `scripts/checks/tests/run-tests.sh:10008-10009` – Überlange Zeilen nach der Umbenennung: neu umbrechen bzw. Trennlinie kürzen.

Out of Scope, als Kleinfund in `docs/factory/kleinfunde.md` abgelegt:
- „Skript-Kommentare nennen die frühere Bezeichnung der Betriebsart" (gemeldet von logik und qualitaet; Eintrag bestand schon)
- „Lesson zum Env-Schutz der Suite nennt den früheren Variablennamen" (gemeldet von architektur; neu)
- „Config und Factory-CI nutzen ‚Phase 1a/1b' für Einführungsstufen" (gemeldet von architektur; neu)

## Positives
- Das wichtige Finding der ersten Runde ist behoben: Der `CHANGELOG.md` nennt die Umbenennung, die neuen Schrittnamen und „Für Konsumenten zu tun".
- Kein geändertes Verhalten: `scripts/run-pipeline.sh` ändert nur Kommentare, Ausgabetexte und den Variablennamen (AK156.9).
- Der E2E-Test prüft die Umgebung aller neun `claude`-Aufrufe samt Schritt 2b, auch wenn der Aufrufer `MANUAL` exportiert (AK156.14).
- Der Abgleich zwischen Skript und Skills leitet Name, Wert und Skill-Liste aus dem Skript ab und ist durch zwei Mutationen belegt (FS156.4).
- Die Suchen nach alten Begriffen haben Kontrollproben und prüfen die Existenz ihrer Pfade; die Negativ-Prüfungen suchen den neuen Text (FS156.1).
- Haltepunkte, Exit-Codes und Neustart in der Doku stimmen mit dem Skript überein; `pipeline.md` verweist, statt zu kopieren.
- Der Nachtrag in Factory-ADR-004 lässt den Ursprungstext unangetastet.

Prüftiefe: Die Perspektiven haben die Testgruppen 118, 134, 156 und 157 sowie `ownership-check.sh` und
`import-context-limit-check.sh` ausgeführt, alle grün. Die beiden vollständigen Suiten, die Darstellung der Diagramme auf
GitHub und der PR-Text (AK156.15) wurden in diesem Review nicht geprüft. Die Task-Datei fasst unter „Rework nach `/review`"
Funde der ersten Runde zusammen; mindestens die Perspektiven logik und qualitaet kannten diese Notizen.

## Empfehlung
APPROVED
