# Review: Task 113

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)

Keine.

## Nitpicks (optional)
- [ ] [logik, architektur] `scripts/start-work.sh:244` – Die Meldung „Ungültiger Branch-Typ" setzt das Argument weiter in `echo -e` ein; `demo 'x\c'` gibt sie verstümmelt aus. Fehlerszenario 2 der Spec spricht allgemein von einem „ungültigen Argument mit Backslash-Folgen". Vorschlag: `printf '%b %s\n'` wie in `usage()`. Nitpick, weil Exit 1 und „nichts anlegen" richtig bleiben und Beispiel und Scope der Spec nur die Beschreibung betreffen.
- [ ] [architektur] `scripts/start-work.sh:160` – `print_help` nennt weder `--labels a,b`/`--labels=a,b` noch `--help`/`-h`. Wer sich bei einer Option vertippt, findet die richtige Schreibweise dort nicht. Nitpick, weil AK1 das nicht verlangt.
- [ ] [qualitaet] `scripts/start-work.sh:168` – Neben `print_help` ist der Name `usage` unscharf: Die Funktion meldet einen Fehler und beendet das Skript. Vorschlag: `usage_error`. Nur Benennung.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-113-tests.sh:176` – Die drei Belege für die Mutante `ohne-hilfe` (Zeilen 176–178) erwarten nur den Teilstring `Exit 1`, der auch `Exit 127` träfe. Vorschlag: zusätzlich `Zeile Fehler:` prüfen. Nitpick, weil der Beleg heute gilt: Die zweite Mutante läuft im selben Aufbau bis zum Worktree durch.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-113-tests.sh:29` – Wegwerf-Repo und `gh`-Stub (Zeilen 29–45) wiederholen den Grundaufbau von `mk_start_work_fixture_431` (`scripts/checks/tests/lib/assert-helpers.sh:231`). `gh`-Log und Preflight-Marke ließen sich darauf aufsetzen. Nitpick, weil der Helfer zusätzlich `.env.local` und eine Config anlegt, also nicht unverändert passt.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-113-tests.sh:137` – Bei `assert_created_113` schaltet ein leerer dritter Parameter die `gh`-Prüfung ab; der Aufruf ist ohne den Kommentar nicht lesbar. Vorschlag: die `gh`-Prüfung als eigene Assertion an die AK8-Aufrufe setzen.

## Positives
- Die Hilfe-Erkennung läuft vor `--labels`, Config-Zugriff und Preflight. Sie gewinnt damit an jeder Position und braucht weder `gh` noch `yq` (AK1–AK4).
- Eine einzige Bindestrich-Prüfung hinter der Modus-Weiche deckt beide Modi ab, vor Preflight, Fetch, Issue und Worktree (AK5, AK6).
- `print_help` ist aus `usage()` herausgelöst, Hilfe und Fehlerfall teilen sich den Text. Ein Options-Parser kam nicht dazu.
- „Nichts angelegt" wird über `gh`-Log, Preflight-Marke, Worktree-Pfad und Repo-Zustand geprüft, mit Gegenprobe für die Marke. Die Grenzfälle `-n`, `-e` und `-x\c` sind abgedeckt.
- Die Mutanten nutzen dieselben Prüffunktionen wie die Haupttests und laufen nur gegen Stub und Wegwerf-Repo (AK9).
- Die Testgruppe ist allein startbar und konsumenten-neutral (Factory-ADR-066, Factory-ADR-064 D6). Der CHANGELOG-Eintrag ist vorhanden, `OWNERSHIP.md` deckt die neue Testdatei per Muster.

## Prüfumfang
- Ausgeführt: `factory-lock-113-tests.sh` auf macOS, 47 grün, 0 rot.
- Nicht ausgeführt: die vollständige Factory- und Projekt-Suite sowie ein Lauf im Linux-Container.
- Out-of-Scope, in `docs/factory/kleinfunde.md` abgelegt: `echo -e` in der Aspekt-Label-Meldung, dreifache Liste der Branch-Typen, unvollständiger Kopfkommentar (alle `scripts/start-work.sh`).

## Empfehlung
APPROVED
