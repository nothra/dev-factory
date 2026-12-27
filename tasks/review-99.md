# Review: Task 99

Runde 2 (2026-12-27). Runde 1 (17 Findings, alle behoben) steht in der Git-Historie dieser Datei.

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)
- [x] [logik] `docs/factory/INSTALL.md:165`, `QUICKSTART.md:124` – Die Ignore-Prüfung meldet auch Dateien, die nicht ignoriert sind: `git check-ignore -v` gibt Treffer auf Ausnahmen (`!factory.lock`) aus. Nachgeprüft. Wer der Anleitung folgt und das gemeldete Muster entfernt, macht die Datei erst dadurch ignoriert.
- [x] [logik] `docs/factory/INSTALL.md:165`, `QUICKSTART.md:124` – Die Ignore-Prüfung erfasst `.claude/settings.json` und die Anpassungsstellen (`CLAUDE.md`, Fragmente, `factory.config.yml`, `PROJECT-CONTEXT.md`) nicht. Nachgeprüft: beide Testdateien fehlen nach `git add` ohne Meldung. Ohne `.claude/settings.json` wird `factory-integrity` in CI rot. Verletzt das AK zur Meldung ignorierter Dateien.
- [x] [logik] `QUICKSTART.md:106` – Der Quickstart warnt nicht, dass `install-hooks.sh` vorhandene Git-Hooks ohne Sicherung ersetzt, und erklärt einen Abbruch nur mit gleichnamigen Dateien; bei gesetztem `core.hooksPath` (husky) hilft `--adopt` nicht. Nachgeprüft im Skript.

## Nitpicks (optional)
- [x] [logik, architektur] `QUICKSTART.md:95` – Der Hinweis aus `INSTALL.md`, `.env.local` in `.gitignore.project` zu ergänzen, fehlt.
- [x] [logik] `docs/factory/INSTALL.md:175`, `QUICKSTART.md:137` – Scheitert `gh issue create`, öffnet der nächste Befehl trotzdem einen PR mit leerem `Closes #`.
- [x] [logik] `CHANGELOG.md:21` – Der Entfall der alten Abschnitte 0.2 und 0.3 fehlt; ihre Nummern sind jetzt anders belegt.
- [x] [qualitaet] `scripts/project/tests/run-tests.sh:1732` – `heading_anchors_99` schreibt nur ASCII klein, GitHub auch Umlaute.
- [x] [qualitaet] `scripts/project/tests/run-tests.sh:1715` – Der Kommentar zu `operating_refs_99` nennt die Grenzen nicht: Verweise auf einen falschen, aber vorhandenen Abschnitt und Umbrüche nach `OPERATING.md` bleiben unbemerkt.
- [x] [qualitaet] `scripts/project/tests/run-tests.sh:1850` – Exit-Codes des Vorbereitungsblocks und von `factory-sync.sh` gehen verloren; `set -e` fehlt.
- [x] [qualitaet] `scripts/project/tests/run-tests.sh:1836` – Der Weg-B-Nachweis überschreibt den `gh`-Stub von #92; ein eigener Stub-Ordner trennt das.
- [x] [qualitaet] `scripts/project/tests/run-tests.sh:1735` – `OPERATING_99` erst hier definiert, Zeile 1700 schreibt den Pfad aus.
- [x] [qualitaet] `docs/factory/OPERATING.md:306` – Der Punkt „Security-Gate" ist lang; zwei Unterpunkte lesen sich leichter.
- [x] [architektur] `docs/factory/OWNERSHIP.md:122`, `templates/factory.config.yml:7` – Beide nennen die Vorlagen nur für `--init`, nicht für Weg B.
- [x] [architektur] `scripts/factory-sync.sh:8` – Der Kopfkommentar nennt `FACTORY_DIR` nur als Test-Override, Weg B nutzt es regulär.
- [ ] [architektur] `.claude/commands/setup-project.md:1` – Überschrift „für neues Projekt"; Änderung nur über den Patch-Workflow; `tasks/patch-99.diff` liegt bereit.
- [x] [architektur] `CHANGELOG.md:27` – „Das Security-Gate steht nur noch in 1.2" stimmt nicht mehr, 2.1 beschreibt den Einzelaufruf.
- [x] [architektur] `QUICKSTART.md:49` – Bis zum nächsten Release lädt der Quickstart v0.12.0, dort heißt `INSTALL.md` noch `NEW-PROJECT.md`. Löst sich mit dem Release, keine Änderung in diesem PR.

## Positives
- Die Befehlsblöcke von Weg B laufen im Test wörtlich aus `INSTALL.md`; der PR-Body wird gegen das echte Gate geprüft.
- Zwei Perspektiven haben die Projekt-Suite im isolierten Klon ausgeführt: 589 grün, 0 rot.
- Umnummerierung vollständig, keine veralteten Verweise gefunden; Guards mit Mutationsbelegen.
- ADR-063, Ownership und die Trennung der beiden Suiten sind eingehalten.

## Empfehlung
NEEDS_REWORK
