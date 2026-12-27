# Review: Task 94

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)
- [ ] [logik, architektur] `docs/factory/guidelines/git-workflow.md:247` – Ein nicht neutral formulierbarer Fund bleibt laut Regel „im Report des Skills". `/refactor` schreibt aber keinen Report und `/test` nur einen optionalen Coverage-Report; beide vermerken Funde in der Task-Datei (`.claude/commands/refactor.md:53`, `.claude/commands/test.md:121-122`). Für zwei der fünf Skills fehlt FS94.1 damit ein definiertes Ziel, unter Stage 3 kann der Fund verloren gehen. Fix: „im Report bzw. in der Task-Datei", wie in Zeile 252; das Guard-Fragment `bleibt der Fund im Report` passt weiter. Den Wortlaut von FS94.1 in der Spec mitziehen. – Einstufung: logik Wichtig, architektur Nitpick; es gilt die höhere Stufe. Am Skill-Text nachgeprüft.
- [ ] [logik, architektur] `docs/factory/INSTALL.md:54` – Der Hinweis nennt als Auslöser nur „einen Fehler der Factory". Im Konsumenten werden auch Kleinfunde und Lesson-Vorschläge zu Issues im Factory-Repo (`git-workflow.md:226-227`), bei `/codify` mit dem Volltext als Body (`.claude/commands/codify.md:40`). Wer nur `INSTALL.md` liest, unterschätzt, wie oft und wie viel öffentlich wird. Fix: z. B. „einen Fehler der Factory oder ein Learning zur Factory". – Einstufung: logik Wichtig, architektur Nitpick; es gilt die höhere Stufe. An Ablage-Tabelle und Skill-Text nachgeprüft; AK94.5 ist dem Wortlaut nach erfüllt.

## Nitpicks (optional)
- [ ] [logik, architektur] `docs/factory/guidelines/git-workflow.md:243-244` – Die Formulierungsregel spricht nur vom „Factory-Fund" und nennt Felder, die zu Defekten passen. Ein Halbsatz „gilt auch für Lessons (`lesson-vorschlag`)" würde E76 eindeutig auf deren Volltext erstrecken.
- [ ] [qualitaet, architektur] `scripts/checks/tests/factory-lock-94-tests.sh:57` – `rule_section_94` schneidet denselben Abschnitt aus wie `fund_rule_flat_91` (`scripts/checks/tests/run-tests.sh:8341`), mit eigenem Überschriften-Literal. Ein gemeinsamer Helfer neben `md_section` in `lib/assert-helpers.sh` würde eine Umbenennung auf eine Stelle begrenzen.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-94-tests.sh:25` – Eigenes `trap … EXIT` statt des vorhandenen Helfers `test_group_trap` (`lib/test-groups.sh:148`), der auch TERM behandelt.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-94-tests.sh:94` – `grep -F -A5` koppelt den Test an die Absatzlänge; heute kommen schon die Leerzeile und die nächste Listenzeile mit. Robuster wäre ein Gegenstück zu `without_paragraph_94`, das genau den Absatz ausgibt.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-94-tests.sh:50-54` – „Das lässt sich nicht abschalten" und der Name des Repos (`INSTALL.md:55-56`) stehen nicht in `INSTALL_HINT_94`; entfällt nur einer dieser Sätze, bleibt der Guard grün. AK94.7 verlangt das nicht.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-94-tests.sh:61` – `INSTALL.md` trägt den Hinweis als Blockzitat. Nach dem Flachen steht an jedem Umbruch ein `> ` im Text, ein harmloser Neuumbruch innerhalb einer Phrase macht den Guard rot. Abhilfe: führendes `> ` in `prerequisites_94` entfernen.

## Positives
- `assert_guarded_94` verlangt nach dem Entfernen des Absatzes, dass jede einzelne Aussage als fehlend gemeldet wird. So fällt auch eine Aussage auf, die anderer Text zufällig erfüllt.
- Die Positionsprobe zu AK94.5 prüft wirklich „vor dem ersten Einbindungsschritt", nicht nur das Vorhandensein.
- Die Regel steht an einer Stelle; `INSTALL.md` fasst kurz zusammen und verweist, die Skills bleiben unverändert (AK94.4).
- Die genannten Felder und Prüfkategorien stimmen mit `_cri_herkunft` und `content_guard_check` überein.
- Der ADR-Nachtrag führt E75/E76 lückenlos fort, nennt die verworfenen Alternativen und den Anlass für eine Neuentscheidung.
- Der `@import`-Dauerkontext wächst nicht, die neue Testdatei ist über den Glob in Suite und OWNERSHIP abgedeckt.

## Testnachweis
- Vom Koordinator ausgeführt: `factory-lock-94-tests.sh` 19 grün, `factory-lock-91-tests.sh` 110 grün, `factory-lock-104-tests.sh` 213 grün, jeweils 0 rot. `create-issue.sh` und `content-guard.sh` sind nicht im Diff (AK94.8).
- Nicht ausgeführt: die vollständige Self-Test-Suite und die Projekt-Suite.

## Out-of-Scope
- `docs/factory/OPERATING.md:202` beschreibt die Anlage von Factory-Funden ohne Hinweis auf die Sichtbarkeit (Perspektive architektur). Unterhalb der Schwelle, abgelegt in `docs/factory/kleinfunde.md`.

## Empfehlung
NEEDS_REWORK
