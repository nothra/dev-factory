# Lessons: Build & Tooling

> Ausgelagerte `/codify`-Learnings (Volltext) – generische Factory-Learnings zu **Build & Tooling**.
> **Nicht** `@import`-geladen (ADR-037) – bei Bedarf gezielt lesen. Kanonische Quelle je
> Regel ist der jeweilige Eintrag hier; im @import-Pfad (`PROJECT-CONTEXT.md`) steht nur eine Index-Zeile.
> Wohin ein neues Learning gehört (Factory- oder Projekt-Lesson; im Konsumenten Issue `lesson-vorschlag`), regelt
> allein [`git-workflow.md` → „Fund-Ablage: Factory oder Projekt"](../guidelines/git-workflow.md) (Factory-ADR-063 E43).
> Projekt-Anteil dieses Themas: `docs/project/lessons/build-tooling.md`.

### Debug-/Lint-Artefakte nicht durch .gitignore gedeckt (aus nothra/tch-gastro-services#67)

Im Lint-Debugging entstanden `lint-out.tmp.txt` und `scripts/lint-debug.tmp.sh` im
Arbeitsbaum. `.gitignore` deckte `*.log` und `*-debug.log*` ab, aber keine `.tmp`-Muster.
Der Review musste explizit auf das Entfernungserfordernis hinweisen – ohne diesen Fund
wären die Dateien mit `git add .` ins Repo gewandert.

**Regel:** `.gitignore` enthält jetzt `*.tmp.txt` und `*.tmp.sh`. Neue Debugging-/Lint-
Hilfsskripte, die nicht eingecheckt werden sollen, immer nach einem dieser Muster benennen
(oder das Muster in `.gitignore` ergänzen), bevor sie erstellt werden – nicht nachträglich
aufräumen.

**Nachtrag (aus nothra/tch-gastro-services#324): Muster wiederholt sich bei einer Wegwerf-E2E-Verifikation, und ihr
eigener Kommentar behauptete eine falsche Gitignore-Abdeckung.** Ein `/implement`-Lauf legte
zur manuellen Verifikation `e2e/verify-324.tmp.spec.ts` und `.verify-324/` (Screenshot-Ordner)
an. Der Kommentar in der Spec-Datei behauptete „`*.tmp.*` ist gitignoret" – tatsächlich deckte
`.gitignore` nur `*.tmp.txt`/`*.tmp.sh`/`*.tmp.py` ab, keinen Wildcard `*.tmp.*` und kein
`.verify-*/`-Verzeichnis; `git status` zeigte beide Pfade als `Untracked`. Die Behauptung wurde
nie gegen den echten `.gitignore`-Inhalt geprüft, nur angenommen.

**Regel (erweitert):** `.gitignore` deckt jetzt zusätzlich `*.tmp.spec.ts` (seit Factory-Task #45 ohne `*.tmp.spec.tsx`,
das ein Ursprungs-Stack-Muster war; Wegwerf-E2E-Specs) und `.verify-*/` (Wegwerf-Verifikationsartefakte wie Screenshots) ab. Ein
Kommentar, der behauptet „Muster X ist gitignoret", ist selbst eine überprüfbare
Tatsachenbehauptung (vgl. `lessons/testing.md` nothra/tch-gastro-services#314-Learning zu unverifizierten
Verhaltensbehauptungen) – vor dem Anlegen einer Wegwerf-Datei `git check-ignore -v <pfad>`
gegen den geplanten Dateinamen laufen lassen, nicht das Muster erraten.

**Nachtrag (aus nothra/tch-gastro-services#374): drittes Vorkommnis – Wegwerf-Playwright-Config.** `playwright.capture.tmp.config.ts` für
die AK5.4-Aufnahmen stand im Review als `??` im `git status`; `*.tmp.spec.ts` deckte sie nicht ab. Das Muster
`*.tmp.config.ts` fehlt in `.gitignore` noch (Edit wurde in der Session nicht freigegeben, offen). Regel unverändert: vor dem Anlegen eines Wegwerf-Artefakts mit
`git check-ignore -v <pfad>` prüfen, dass ein Muster es deckt, nicht hinterher aufräumen.

**Nachtrag (aus Factory-Task #24): fünftes Vorkommnis – `tasks/telemetry-raw-<id>-*.tmp.txt` (von der Pipeline erzeugt) und `scripts/*.tmp.sh`-Sonden** lagen über sechs Skill-Läufe liegen, weil `rm` nicht freigegeben war; jeder Report vermerkte es, niemand löschte. Gitignoret heißt unkritisch für den Diff, aber stale für verzeichnisweite Scan-Guards (siehe `factory-workflow.md`). Sonden direkt nach Gebrauch über einen erlaubten Weg löschen (z. B. `bash scripts/…`-Wrapper) oder gar nicht erst anlegen.

**Nachtrag (aus nothra/tch-gastro-services#447): achtes Vorkommnis – sechs `scripts/*447.tmp.*`-Wegwerfdateien (Probe,
Audit-Abfrage, Testlauf-Log) blieben bis `/security-review` liegen.** Gezählt nach der Einzelliste `lessons/INDEX.md`, die als
sechstes und siebtes Vorkommnis bereits Factory-Task #47 führt. Die Dateien waren gitignoret (kein Commit-Risiko), aber `rm` war
nicht freigegeben, und das Testlauf-Log machte den verzeichnisweiten Content-Scan-Guard in `run-tests.sh` rot (vgl.
`lessons/factory-workflow.md` → „Content-scannender Anti-Regressions-Guard in run-tests.sh ist blind für Tracked-Status").
**Regel (verschärft):** Lässt sich eine Wegwerf-Datei später nicht löschen, gar nicht erst im Repo-Baum anlegen – Ausgabe
stattdessen per Pipe ins Terminal bzw. in die Task-Notiz –, oder die Datei im selben Bash-Aufruf, der sie erzeugt und nutzt, mit
explizitem Namen entfernen (`… ; rm -f scripts/probe447.tmp.sh`).

**Nachtrag (aus nothra/tch-gastro-services#444): neuntes Vorkommnis – `scripts/bump444.tmp.sh` blieb durch `/test`, `/refactor`
und `/security-review` liegen** (`rm` nicht freigegeben, in drei Berichten nur „bitte von Hand löschen“ vermerkt). Die verschärfte
Regel aus nothra/tch-gastro-services#447 wurde nicht angewandt. Regel unverändert: Wegwerf-Skript im selben Bash-Aufruf entfernen,
der es nutzt, oder gar nicht erst im Repo-Baum anlegen; ein Bericht-Vermerk „bitte löschen“ ersetzt das Löschen nicht.

## Ignore-Muster, die sich nur durch Groß-/Kleinschreibung von einem getrackten Namen unterscheiden, in Test-Repos mit `core.ignorecase false` prüfen (aus Factory-Task #122, `/implement`)

`tasks/INTERRUPT-*.md` (transientes Sentinel) steht neben dem getrackten `tasks/interrupt-<id>.md` und `tasks/interrupt-log.jsonl`.
`git init` setzt auf macOS `core.ignorecase=true`; dann träfe das Muster auch die Kleinschreibung, und ein Negativ-Test („bleibt
nicht ignoriert") wäre nur im macOS-Job rot. Regel: Ein Test-Repo für Ignore-Muster setzt `git config core.ignorecase false`,
bevor es `check-ignore` oder `git add -A` ausführt, und prüft das Muster positiv (greift) **und** negativ (Geschwisternamen
bleiben frei). Ein Muster im Factory-Fragment `docs/factory/gitignore.factory` wirkt erst in der `.gitignore`, wenn
`bash scripts/factory-sync.sh --compose` lief; `--compose --check` meldet sonst Drift.

→ `/implement`, `/review` – bei neuen oder geänderten Ignore-Mustern und deren Tests

## Wegwerf-Testproben `*.tmp.test.ts`: geleert ist nicht gelöscht (aus nothra/tch-gastro-services#358)

Ein Test-Sub-Agent legte eine Probe `*.tmp.test.ts` an, konnte sie nicht löschen und leerte sie nur. Die leere Datei wurde
mit einem späteren Commit eingecheckt und erst im Refactoring-Schritt entfernt. Das Factory-Ignore-Fragment deckte
`*.tmp.spec.ts` und `*.tmp.config.ts`, aber nicht `*.tmp.test.ts`.

**Regel:** `*.tmp.test.ts` steht jetzt in `docs/factory/gitignore.factory`. Stack-eigene Endungen wie `*.tmp.test.tsx` ergänzt
das Projekt in `.gitignore.project` (Factory-Task #45). Eine geleerte Datei ist nicht gelöscht: vor dem Commit die gestagten
Pfade auf `.tmp.` prüfen (`git diff --cached --name-only`).

→ `/implement`, `/test`, `/refactor` – beim Anlegen von Wegwerf-Proben
