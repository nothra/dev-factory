# Review: Task 99

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)
- [x] [logik, qualitaet, architektur] `docs/factory/OPERATING.md:255` – Das Ablaufdiagramm nennt noch `1.4  Merge auf main`; der Abschnitt heißt seit diesem PR 1.3. Verletzt das AK „alle Verweise auf die Abschnitte stimmen". Nachgeprüft: es gibt keine Überschrift 1.4.
- [x] [logik, qualitaet, architektur] `scripts/project/tests/run-tests.sh:1705` – Der Verweis-Test prüft nur Markdown-Links, keine Nummern im Klartext (`§0.3`, Diagramm). Deshalb blieb der Fund oben unentdeckt, obwohl das AK den Test als Beleg nennt. Einstufung von `qualitaet` übernommen: Klartext-Verweise sind die Mehrheit der geänderten Stellen.
- [x] [logik] `QUICKSTART.md:127`, `docs/factory/INSTALL.md:163` – Der PR aus Weg B bekommt einen roten Check: `gh pr create --fill` setzt kein `Closes #<nr>`, der mitgelieferte Job `pr-closes-issue` verlangt es. Nachgeprüft: `pr-closes-keyword-check.sh` endet mit leerem Body und Branch `chore/factory-einbinden` mit Exit 1. Die Anleitung erklärt das nicht.
- [x] [logik] `QUICKSTART.md:124`, `docs/factory/INSTALL.md:160` – Ignore-Muster des bestehenden Projekts schließen Factory-Dateien still vom Commit aus. Nachgeprüft mit `.claude/` und `*.lock` in der `.gitignore`: `.claude/` und `factory.lock` fehlen nach `git add -A` im Index. Ohne sie fehlen die Skills in jedem Worktree, und das Integritäts-Gate prüft nichts. Die Anleitung braucht eine Prüfung vor dem Commit.
- [x] [architektur] `docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:1300` – Die ADR nennt den Weg für bestehende Projekte mit Vorlagen und Hooks „ein eigenes Issue"; dieser PR liefert ihn als Weg B. ADR und Anleitung widersprechen sich. Ein kurzer Nachtrag genügt.

## Nitpicks (optional)
- [x] [logik] `docs/factory/INSTALL.md:115`, `QUICKSTART.md:98` – `touch .gitignore && cp …` legt `.gitignore.project` immer an, die Vorlage mit `.env.local` kommt dadurch in Weg B nie an.
- [x] [logik] `docs/factory/INSTALL.md:138` – „Eigene Hooks" nennt nur `core.hooksPath`; vorhandene Hooks in `.git/hooks` ersetzt `install-hooks.sh` mit Warnung, aber ohne Backup (im Skript nachgelesen).
- [x] [logik] `scripts/checks/tests/run-tests.sh:6173` – Der Testname nennt den „mehrdeutigen Verdict", der geprüfte Text „ohne auswertbaren Verdict-Anker".
- [x] [qualitaet] `scripts/project/tests/run-tests.sh:1665` – Den neuen Guard-Helfern fehlt ein eingecheckter Mutationsbeleg; Lücken in den Kapitelnummern (`## 3.` → `## 7.`) meldet `numbering_gaps_99` nicht.
- [x] [qualitaet, architektur] `docs/factory/OPERATING.md:306` – Der Absatz zum einzeln aufgerufenen `/security-review` passt besser nach 2.1.
- [x] [qualitaet, architektur] `docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:201` und `:1238` – Alter Name `NEW-PROJECT.md` ohne Hinweis auf die Umbenennung.
- [x] [qualitaet] `docs/factory/kleinfunde.md:317` – Fundort `OPERATING.md:201` zeigt auf die falsche Zeile.
- [x] [qualitaet] `QUICKSTART.md:106`, `docs/factory/INSTALL.md:123` – Befehle zum Abholen und für den ersten Commit stehen doppelt und ohne Drift-Guard.
- [x] [qualitaet] `scripts/project/tests/run-tests.sh:1646` – Variablen tragen weiter das Präfix `np_` (für „new project").
- [ ] [architektur] `.claude/commands/setup-project.md` – „Vorlage aus `factory-sync.sh --init`" gilt nur für Weg A; Änderung nur über den Patch-Workflow; `tasks/patch-99.diff` liegt bereit.
- [x] [architektur] `docs/factory/OPERATING.md:386` – `docs/CHANGELOG.md` als „Konvention des Repos" ist eine Projektannahme (Bestand vor dem PR).
- [x] [architektur] `templates/README.md:14` – Aufruf von `start-work.sh` weicht von `INSTALL.md` und `QUICKSTART.md` ab (Bestand vor dem PR).

## Positives
- Der Vorbereitungsblock für Weg B wird im Test wörtlich aus `INSTALL.md` ausgeführt; geprüft werden Abholen ohne `--adopt`, Erhalt eigener Dateien, Commit und Push mit echten Hooks.
- Drift-Guards halten Werkzeugliste und Vorbereitungsblock in beiden Anleitungen gleich.
- Die Einordnung des Security-Gates als automatisches Gate stimmt mit `run-pipeline.sh` überein.
- Ownership ist vollständig, der CHANGELOG nennt die Folgen für Konsumenten.

## Empfehlung
NEEDS_REWORK
