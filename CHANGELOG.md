# Changelog

Format: ein Abschnitt je Version (`## vX.Y.Z – <Datum>`), neueste oben. Ein Abschnitt zum Tag ist
Voraussetzung für das Release (Factory-ADR-063 D6).

## Unreleased

### Behoben

- **`start-work.sh --help` legt nichts mehr an (#113):** `--help` und `-h` geben an jeder Position nur die Hilfe aus
  (Exit 0). Eine mit `-` beginnende Beschreibung, etwa eine vertippte Option, lehnt das Skript in beiden Modi ab (Exit 1),
  statt Issue, Worktree und Draft-PR anzulegen. **Für Konsumenten zu tun:** nichts.
- **`/pr-shepherd` scheitert nicht mehr am Turn-Limit, wenn der PR schon gemergt ist (#171):** Endet ein Versuch mit Fehler,
  prüft `run-pipeline.sh` den Endzustand; ist der PR gemergt oder Auto-Merge eingeschaltet, zählt der Schritt als Erfolg. Ein
  Interrupt stoppt sofort statt nach weiteren Versuchen, und die Ausgabe nennt `/pr-shepherd <id>` zum Fortsetzen ohne neuen
  Pipeline-Lauf. Das Turn-Limit steigt von 8 auf 30. **Für Konsumenten zu tun:** nichts; ein eigenes
  `skills.pr-shepherd.max_turns` in `factory.config.yml` gilt weiter.

## v0.14.0 – 2026-12-29

Bündelt alles seit v0.13.0 (#94, #117, #118, #156, #157, #158, #164). Die Pipeline meldet den Stand zwischen den
Schritten, Schwachstellen der Factory werden vertraulich gemeldet, und ein Glossar vereinheitlicht die Begriffe.
**Für Konsumenten zu tun:** projekteigene Dateien auf `FACTORY_STAGE` prüfen (Breaking, siehe unten).

### Neu

- **Statuszeile zwischen den Pipeline-Schritten (#118):** `run-pipeline.sh` meldet nach jedem Skill samt Gates in einer
  Zeile Uhrzeit, Schrittdauer, Gesamtlaufzeit und nächsten Schritt, bei einem Abbruch den betroffenen Schritt. `/pipeline`
  weist die Session an, das Skript im Hintergrund zu starten und diese Zeilen weiterzugeben; das Kernprinzip in `FACTORY.md`
  nennt diesen Start als einzige Ausnahme. **Für Konsumenten zu tun:** nichts.

### Geändert

- **Einheitliche Begriffe, `FACTORY_STAGE=3` heißt jetzt `FACTORY_RUN_MODE=AUTOMATIC` (#156, #117):** Das neue Glossar
  `docs/factory/GLOSSAR.md` definiert die Begriffe der Factory. Die Betriebsarten heißen „automatisch" und „manuell" statt
  Stage 3 und Stage 2. **Breaking:** der alte Variablenname entfällt ohne Übergang (Nachtrag in Factory-ADR-004). `run-pipeline.sh` gibt
  „Schritt 1" bis „Schritt 7" statt „Phase 1" bis „Phase 7" aus, der Ablauf ist unverändert. `OPERATING.md` erklärt den
  automatischen, den manuellen und den Bug-Fix-Weg an einer Stelle; `/pipeline` und `/bug-fix` stimmen jetzt mit dem Skript
  überein. **Für Konsumenten zu tun:** projekteigene Dateien auf `FACTORY_STAGE` prüfen und auf
  `FACTORY_RUN_MODE=AUTOMATIC` anpassen, sonst greift eine daran geknüpfte Interrupt-Regel nicht mehr. Wer die
  Pipeline-Ausgabe auswertet, sucht „Schritt N" statt „Phase N".
- **Sichtbarkeit von Factory-Funden benannt (#94, Factory-ADR-063 Nachtrag):** Ein Fund aus einem Konsumenten landet
  als Issue im öffentlichen Factory-Repo, mit Projekt-Slug und Fund-Text; abschalten lässt sich das nicht. `INSTALL.md`,
  `QUICKSTART.md` und `README.md` sagen das vor der Einbindung, `git-workflow.md` regelt, wie ein Fund ohne Fachinhalte
  formuliert wird. **Für Konsumenten zu tun:** prüfen, ob das für dein Projekt passt; am Verhalten ändert sich nichts.
- **Schwachstellen der Factory werden vertraulich gemeldet (#157):** `/review`, `/security-review` und `/codify` legen ein
  echtes oder mögliches Sicherheitsrisiko der Factory nicht mehr als öffentliches Issue an. Die Details stehen nur lokal in
  `logs/vertraulich-<task-id>.md`, Report und Task-Datei tragen einen neutralen Vermerk. Regel: `git-workflow.md` →
  „Fund-Ablage", „Vertraulicher Weg". **Für Konsumenten zu tun:** bei einem solchen Vermerk den Fund selbst über
  „Security" → „Report a vulnerability" im Factory-Repo melden, bevor du den Worktree entfernst.
- **macOS-Hinweis-Job läuft täglich statt je PR (#164, Factory-ADR-067 Nachtrag 2026-12-28):** GitHub teilte ihm oft
  keinen Runner zu und brach ihn nach 15 min ab. Er startet jetzt täglich auf `main` und per
  `gh workflow run ci.yml --ref <branch>`. **Für Konsumenten zu tun:** nichts, der Job wird nicht ausgeliefert.
- **`/codify` bekommt 20 statt 8 Turns (#158):** Das alte Limit riss in 15 von 22 Pipeline-Läufen mit Telemetrie
  mindestens einmal (Turns aus den Input-Tokens abgeleitet); scheiterten alle drei Versuche, brach die Pipeline vor `/pr-shepherd` ab. `/pr-shepherd` bleibt bei 8.
  **Für Konsumenten zu tun:** nichts; ein eigenes `skills.codify.max_turns` in `factory.config.yml` gilt weiter.

## v0.13.0 – 2026-12-27

Bündelt alles seit v0.12.0 (#99, #145, #147). Die Einbindung ist neu beschrieben (`INSTALL.md`, Quickstart), der
`@import`-Dauerkontext ist kleiner, und das Kollisions-Gate prüft auch Projekt-ADRs. **Für Konsumenten zu tun:** doppelte
Nummern in `docs/adr/` vor dem nächsten Push auflösen und eigene Verweise auf `NEW-PROJECT.md` sowie auf die
umnummerierten Abschnitte in `OPERATING.md` anpassen.

### Geändert

- **Kollisions-Gate prüft auch Projekt-ADRs (#147, Factory-ADR-063 Nachtrag 2026-12-26):**
  `scripts/checks/adr-number-collision-check.sh` prüft neben `docs/factory/adr/` auch `docs/adr/`, je mit eigener
  Nummernfolge; Unterordner zählen nicht. **Für Konsumenten:** doppelte Nummern in `docs/adr/` blockieren nach dem
  Update den Push. Geprüft wird `docs/adr/` nur im lokalen pre-push-Hook, nicht in CI – ein eigener CI-Check dafür
  bleibt sinnvoll.
- **Dauerkontext verschlankt (#145, Factory-ADR-047 Nachtrag 2026-12-26):** `docs/factory/FACTORY.md` und
  `guidelines/clean-code.md` sind zusammen 2.949 Bytes kleiner; ein Konsument gewinnt so viel Luft bis zum Deckel des
  `@import`-Kontexts. Keine Regel entfällt: Doppelungen sind entfernt, Details stehen an ihrem kanonischen Ort, der Volltext der
  TypeScript-Fallback-Regel steht in `lessons/code-style.md` (Laden bei: auch `/implement`). Der Abschnitt „Self-Improvement
  Loop" ist entfallen, die Pflicht zu `/codify` trägt Prinzip 6. Die Grenzen (750 Zeilen, 38.000 Bytes) bleiben.
  **Für Konsumenten zu tun:** nichts; wer den entfallenen Abschnitt verlinkt, verweist auf Prinzip 6.
- **README überarbeitet, Quickstart ergänzt (#99):** Die neue `QUICKSTART.md` führt durch Voraussetzungen und
  Einbindung.
- **Anleitung zum Einbinden und Betriebshandbuch überarbeitet (#99):** `docs/factory/INSTALL.md` ersetzt
  `docs/factory/NEW-PROJECT.md` und beschreibt neues und bestehendes Projekt als zwei gleichwertige Wege. Der Weg für
  bestehende Projekte nennt jetzt die nötige Vorbereitung (ohne sie brach `factory-sync.sh` ab), prüft auf ignorierte
  Factory-Dateien und öffnet einen PR, der sein Issue schließt. `docs/factory/OPERATING.md` beschreibt nur noch den
  Betrieb der Factory, ohne Verweise auf ein Betriebsdokument des Projekts. Die alten Abschnitte 0.2 (Secrets), 0.3
  (Production-Branch) und der Platzhalter 0.4 sind entfallen, die Abschnitte sind lückenlos nummeriert: 0.5 bis 0.8
  heißen jetzt 0.2 bis 0.5, aus 1.4 wird 1.3. Das Security-Gate steht jetzt in 1.2 (Pipeline) und 2.1 (Einzelaufruf),
  weil es kein Menschen-Gate ist; aus 4.3 wird 4.2.
  **Für Konsumenten zu tun:** eigene Verweise auf `NEW-PROJECT.md` und auf die umnummerierten Abschnitte anpassen (0.2
  bis 0.5 sind neu belegt, alte Verweise führen sonst zum falschen Abschnitt); die alte Datei entfernt
  `factory-sync.sh`.

## v0.12.0 – 2026-12-26

Bündelt alles seit v0.11.0 (#101, #110, #112, #122, #123, #134, #138, #141). `/review` und `/security-review` prüfen in
isolierten Sub-Agenten, `/test` arbeitet unabhängig von der Implementierung, die Pipeline nutzt standardmäßig die
5.6-Modelle, und ein neues Push-Gate verhindert doppelte ADR-Nummern. **Für Konsumenten zu tun:** nach `factory-sync.sh`
prüfen, dass die Agent-Definitionen `.claude/agents/factory-*.md` angekommen sind, `bash scripts/install-hooks.sh` erneut
ausführen, ein bereits getracktes `tasks/INTERRUPT-*.md` aus dem Index nehmen und Verweise `Factory-ADR-040` auf den
Issue-Seam auf `Factory-ADR-069` umstellen. **Breaking** für Umgebungen ohne Sub-Agenten: dort laufen `/review` und
`/security-review` nicht mehr.

### Geändert

- **Modell-Defaults der Pipeline auf 5.6 (#141):** `model_tiers.heavy` ist `claude-opus-5-6`, `model_tiers.light` ist
  `claude-sonnet-5-6`. **Für Konsumenten zu tun:** nichts, außer `claude` kennt die neuen IDs noch nicht (CLI
  aktualisieren). Wer `light` selbst überschreibt, behält seinen Wert.
- **Ausführungsklassen nachgeschärft (#138, Factory-ADR-072):** `/test` gehört zur neuen Klasse „unabhängig": die
  Tests schreibt die neue Agent-Definition `factory-test` ohne Gesprächsverlauf und ohne Einschätzung der Session. Die
  Task-Datei trägt danach im Abschnitt `## Testunabhängigkeit` je Lauf die Zeile `- Tests: Sub-Agent factory-test` oder
  `- Tests: nicht unabhängig – <Grund>` (ohne Sub-Agent arbeitet die Session weiter, kein Abbruch). `/implement` und
  `/bug-fix` laufen wieder in der Session und verbrauchen ihr Turn-Budget selbst; `/refactor` bleibt „delegiert". Jede
  Finding-Zeile im Review-Report nennt direkt nach der Checkbox ihre Perspektive (`[logik]`, `[logik, architektur]`,
  `[koordinator]`); Zählung und Verdict von `run-pipeline.sh` bleiben unverändert. **Für Konsumenten zu tun:** nach
  `factory-sync.sh` prüfen, dass `.claude/agents/factory-test.md` angekommen ist; eigene Auswertungen der Review-Reports
  dürfen die Perspektiven-Angabe nicht als Teil der Fundstelle lesen.
- **`/review` und `/security-review` prüfen in isolierten Sub-Agenten (#134, Factory-ADR-071):** Die drei
  Review-Perspektiven laufen parallel in eigenen Sub-Agenten (`factory-review-logik`, `-qualitaet`, `-architektur`),
  die Security-Prüfung in `factory-security`. Keine Perspektive sieht den Gesprächsverlauf, eine andere Perspektive
  oder den Report der Vorrunde. Beide Reports tragen einen neuen Abschnitt `## Isolation` vor den ausgewerteten
  Überschriften; `report_verdict` bleibt unverändert. Ohne Sub-Agenten schreiben beide Skills keinen Report, unter
  Stage 3 lösen sie den neuen Interrupt `SUBAGENT_UNAVAILABLE` aus. `/implement`, `/bug-fix`, `/test` und `/refactor`
  delegieren an einen Sub-Agenten mit ihrer Persona und arbeiten ohne ihn selbst weiter (für `/implement`, `/bug-fix`
  und `/test` abgelöst durch #138, Eintrag oben). Neue ausgelieferte Dateien:
  `.claude/agents/factory-*.md`. **Für Konsumenten zu tun:** nach `factory-sync.sh` prüfen, dass die vier
  Agent-Definitionen unter `.claude/agents/` angekommen sind. Eine Umgebung ohne Sub-Agenten kann `/review` und
  `/security-review` nicht mehr ausführen. Eigene Auswertungen der Reports dürfen den Abschnitt `## Isolation` nicht
  als Finding zählen.

- **`factory-self-test` beim Konsumenten nur als Teilmenge (#110, Factory-ADR-068 Nachtrag 2026-12-13):** Der Job behält
  Namen und Required-Check-Status, ruft aber `scripts/checks/factory-self-test.sh` auf. Ohne `factory.lock` (Factory-Repo)
  läuft die volle Suite, mit `factory.lock` nur `scripts/checks/tests/consumer-subset-tests.sh`. Die Teilmenge prüft
  Config-Schichtung, `commands.*`, `pre-*.d`, Hook-Installation und Runner (gepinntes `yq`, `git worktree`) unter der
  eigenen Config. Fehler im übrigen Factory-Testcode blockieren den Konsumenten-Merge nicht
  mehr. Ein Release entsteht nur noch, wenn `factory-self-test` auf dem Tag-Commit grün ist
  (`factory-release-check.sh --self-test`). **Für Konsumenten zu tun:** nichts am Ruleset. `commands.test` bleibt die
  eigene Produkt-Suite. Wer dort die Factory-Suite eingetragen hat, ersetzt sie durch die Projekt-Tests.
- **ADR-Nummer 040 nicht mehr doppelt, neues Push-Gate (#123):** Die ADR „Idempotenter Issue-Seam“ trägt jetzt die Nummer
  069 (vorher 040; die Endzustands-Verifikation bleibt Factory-ADR-040). Neues Gate
  `scripts/checks/adr-number-collision-check.sh` im pre-push-Hook (Check 6a2) und über die Self-Test-Suite in CI blockiert
  jede künftige doppelte Nummer in `docs/factory/adr/`. **Für Konsumenten zu tun:** eigene Verweise `Factory-ADR-040`, die den
  Issue-Seam (`create_issue_idempotent`) meinen, auf `Factory-ADR-069` umstellen; `adr-links-check.sh` findet sie nicht, weil
  040 weiter existiert. `factory-sync.sh` löscht die alte Datei `040-idempotenter-issue-seam-fuer-pipeline-retries.md` als
  „entfallen“.

### Behoben

- **Interrupt-Sentinel wird nicht mehr versehentlich committet (#122):** Der Factory-Anteil der `.gitignore`
  (`docs/factory/gitignore.factory`) ignoriert jetzt `tasks/INTERRUPT-*.md`. Breites Staging (`git add -A`,
  `git add tasks/`) nimmt das transiente Sentinel aus `raise-interrupt.sh` nicht mehr in einen Task-PR mit. Ein Sentinel
  auf `main` zählte sonst in `metrics.sh` dauerhaft einen offenen Interrupt, und `run-pipeline.sh` löschte im Pre-flight
  eine getrackte Datei. Die Audit-Spur `tasks/interrupt-log.jsonl` bleibt getrackt. **Für Konsumenten zu tun:** ein bereits
  getracktes Sentinel mit `git rm --cached tasks/INTERRUPT-<id>.md` aus dem Index nehmen und committen, denn `.gitignore`
  erfasst keine getrackten Dateien. Prüfen lässt sich das mit `git ls-files 'tasks/INTERRUPT-*.md'`.
- **pre-push bewertet die Ziel-Refs statt des aktuellen Branches (#101, Factory-ADR-070):** Check 7 liest die Ziele, die
  git dem Hook übergibt. Ein reiner Tag-Push vom Checkout auf `main` ist erlaubt und überspringt die Suiten
  (`commands.test`; Skripte in `pre-push.d/` erhalten `FACTORY_PUSH_TAGS_ONLY=1`). `git push origin HEAD:main` und das
  Löschen von `main`/`master` blockiert der Hook jetzt schon lokal. Ein Handaufruf von `pre-push.sh` ohne `--hook` verhält
  sich wie bisher. **Für Konsumenten zu tun:** `bash scripts/install-hooks.sh` erneut ausführen. Bis dahin ruft der alte
  Hook-Rumpf `pre-push.sh` ohne `--hook` auf, und es gilt das bisherige Verhalten. Ein eigenes Suiten-Skript in
  `pre-push.d/` darf bei `FACTORY_PUSH_TAGS_ONLY=1` mit Exit 0 enden.
- **Turn-Staffelung senkt ein erhöhtes `max_turns` nicht mehr (#112, Factory-ADR-065 Nachtrag 2026-12-13):**
  `select_max_turns` lieferte ab `max_turns_by_size.mid.from` pauschal das Stufen-Budget. Wer `skills.implement.max_turns`
  über die Stufen angehoben hatte (etwa 80), bekam bei 6–11 AK nur 40 und ab 12 AK nur 60 Turns, also bei den großen
  Tasks weniger als bei kleinen. Jetzt gilt je Stufe `max(max_turns, Stufen-Budget)`, auch im Fail-Safe. Mit den Defaults
  (20 / 6:40 / 12:60) ändert sich nichts. **Für Konsumenten zu tun:** nichts. Wer ein Budget nur für kleine Tasks deckeln
  will, setzt `max_turns` niedrig; ein festes Budget für alle Größen setzt `MAX_TURNS`, niedrigere Kosten für große
  Tasks setzen `max_turns_by_size.*.max_turns`. `max_turns` ist Grundbudget und Untergrenze, keine Obergrenze (die ist 80).

## v0.11.0 – 2026-12-13

Bündelt alles seit v0.10.0 (#46, #83, #95, #103, #104, #109, #124). Der Start der Pipeline über `factory-poll` entfällt,
die Skills finden Task- und Spec-Dateien direkt, die Inhaltsprüfung erkennt präzise Token-Formate, und `start-work.sh`
lehnt unbekannte Aspekt-Labels ab. **Für Konsumenten zu tun:** `factory-sync.sh` löscht `scripts/factory-poll.sh` und
`.github/workflows/factory-poll.yml` als „entfallen“. Danach im eigenen Repo das Environment `factory-poll` samt Secret
`FACTORY_CREATE_ISSUE_TOKEN` und die Labels `factory::*` löschen (falls vorhanden) und den PAT hinter dem Secret bei
GitHub widerrufen. Wer `start-work.sh --labels` mit einem Label außerhalb der eigenen Config nutzt (etwa
`factory-pipeline`), trägt es unter `labels.aspects_extra` ein oder lässt es weg. **Breaking** nur für Konsumenten, die
die Pipeline über das Label `factory::run` gestartet haben.

### Neu

- **Feature-Inventur der Pipeline-Zusatzfunktionen (#46, Factory-ADR-068):** Je Zusatzfunktion stehen Beleg,
  Testkosten und Entscheidung in ADR-068: `factory-poll` entfällt (umgesetzt in #109), Post-Merge-Verify bleibt
  optional, die übrigen sechs bleiben. Dazu der Grundsatz, dass Konsumenten die Self-Test-Suite nur als Teilmenge
  brauchen. **Für Konsumenten:** nichts zu tun.

### Entfernt

- **factory-poll und `FACTORY_CREATE_ISSUE_TOKEN` entfallen (Factory-ADR-068, #109):** Der Start der Pipeline in CI über
  das Label `factory::run` (`scripts/factory-poll.sh`, `.github/workflows/factory-poll.yml`, Factory-ADR-008) ist
  entfernt, ebenso die Label-Zustandsmaschine `factory::*` und das eigene Token für Factory-Funde aus CI (#103).
  `create_factory_issue` nutzt im Konsumenten wieder nur das aktive `gh`-Login, der Issue-Seam verwirft
  `factory::`-Labels nicht mehr. Phase 2 startet lokal mit `run-pipeline.sh`; die Prozess-Messung entsteht nur noch aus
  lokalen Läufen. **Für Konsumenten:** die Dateien löscht der nächste `factory-sync.sh`. Das Environment `factory-poll`
  samt Secret `FACTORY_CREATE_ISSUE_TOKEN` und die Labels `factory::*` im eigenen Repo können gelöscht werden; den
  Fine-grained PAT hinter dem Secret zusätzlich unter GitHub → Settings → Developer settings widerrufen, denn das Löschen
  des Secrets entwertet ihn nicht. Funde aus CI landen wieder per F8 in der Task-Datei.

### Geändert

- **Skills finden Task- und Spec-Dateien mit Namenszusatz (#83):** Die Skills unter `.claude/commands/` verweisen auf
  `tasks/task-<id>-*.md` und `docs/specs/spec-<id>-*.md` statt auf Pfade ohne Zusatz, die `start-work.sh` nie anlegt.
  Agenten mussten die Dateien bisher suchen; das kostete Turns. **Für Konsumenten:** nichts zu tun.
- **Inhaltsprüfung erkennt präzise Credential-Formate (#104, #95, Factory-ADR-063 Nachtrag 2026-12-07 E60–E66):**
  `scripts/lib/content-guard.sh` erkennt jetzt GitHub-, Anthropic-, OpenAI- (`sk-`, auch `sk-proj-`/`sk-svcacct-`), AWS-
  und Slack-Token, die Kopfzeile eines privaten Schlüssels und `Bearer` mit Literalwert (≥ 20 Zeichen mit Ziffer, Prosa
  bleibt erlaubt) – auch unquotiert. Das gilt im Fund-Seam `create_factory_issue` **und** in `pre-commit.sh` Check 4
  (auch für ein Token am Zeilenanfang). Nur im Seam lehnt zusätzlich eine unscharfe Regel unquotierte
  Schlüsselwort-Zuweisungen ab (`token=…`, `GITHUB_TOKEN: …`, auch mit JSON-Schlüssel `"passwd": …`; Verweise und
  Platzhalter wie `$TOKEN` oder `<token>` bleiben erlaubt, auch in Anführungszeichen); das Gate bleibt dafür still. Der
  Env-Abgleich bezieht in einem zusätzlichen Worktree die Env-Dateien des Haupt-Worktrees ein; gibt es keine, schreibt
  `create_factory_issue` einmal den Hinweis „Env-Abgleich entfällt" auf stderr (Exit-Code unverändert). Neue Funktion
  `content_guard_env_files`. **Für Konsumenten:** nichts zu tun. Check 4 kann jetzt Commits blockieren, die es vorher
  durchließ; bereits getrackte Zeilen melden sich erst bei ihrer nächsten Änderung. Abhilfe: den Wert durch eine
  Variable oder einen Platzhalter (`$TOKEN`, `<token>`) ersetzen oder bei einer bloßen Erwähnung das Präfix ohne Wert
  nennen.
- **`start-work.sh` lehnt unbekannte Aspekt-Labels ab (#124, Factory-ADR-063 Nachtrag 2026-12-13 E73/E74):** Labels aus
  `--labels`/`--labels=`/`FACTORY_ASPECT_LABELS` müssen in `labels.aspects ∪ labels.aspects_extra` stehen
  (Groß-/Kleinschreibung zählt), sonst bricht das Skript vor Issue, Branch und Worktree ab – in beiden Modi und auch,
  wenn die Config nicht lesbar ist. Bisher fiel ein unbekanntes Label bei der Issue-Anlage still weg. Der Issue-Seam
  (`create_issue`, `create_factory_issue`) bleibt fail-open. Die Skill-Texte `review.md`, `codify.md`,
  `security-review.md` und `OPERATING.md` bieten `factory-pipeline` nicht mehr als Aspekt-Label an; sie nennen die
  generischen Aspekte plus `labels.aspects_extra`, Harness-Funde gehen über `create_factory_issue` (Fund-Ablage).
  **Für Konsumenten:** wer `--labels` mit einem Label außerhalb der eigenen Config aufruft (etwa `factory-pipeline`),
  trägt es unter `labels.aspects_extra` in `factory.config.yml` ein oder lässt es weg.

### Behoben

- **`pr-check-wait.sh` wertet den richtigen Check-Lauf aus (#103):** Der Helfer für `/pr-shepherd` liest den
  `statusCheckRollup` des PR-Heads statt `gh pr checks`. Dort konnte der übersprungene Draft-Lauf den bestandenen Lauf
  nach `gh pr ready` verdecken. Das in #103 eingeführte Token `FACTORY_CREATE_ISSUE_TOKEN` ist mit #109 wieder
  entfallen (siehe „Entfernt“). **Für Konsumenten:** nichts zu tun.

## v0.10.0 – 2026-12-06

Bündelt alles seit v0.9.0 (#91, #92): Funde an Factory-Dateien landen aus Konsumenten direkt als Issue im Factory-Repo,
und ein neues Projekt entsteht per `factory-sync.sh --init`. **Für Konsumenten zu tun:** nichts – der Sync löscht
`scripts/init-factory.sh` als „entfallen", die `pre-commit.sh`-Ausnahme greift automatisch, sobald `factory.lock`
gestagt ist. Nicht breaking.

### Neu

- **Factory-Funde aus Konsumenten ins Factory-Repo (#91, Factory-ADR-063 Nachtrag 2026-12-05):** Neue Seam-Funktion
  `create_factory_issue` in `scripts/lib/create-issue.sh`. In einem Konsumenten (Repo mit `factory.lock`) legt sie
  Funde an Factory-Dateien als Issue im Factory-Repo (`upstream.repo`) an, mit Herkunftsblock (Projekt, Task, PR);
  Kleinfunde tragen das Label `kleinfund`, Lesson-Vorschläge `lesson-vorschlag`. Vorher prüft `scripts/lib/content-guard.sh`
  Titel und Body auf Credentials, E-Mail-Adressen und Werte aus `.env`-Dateien (Exit 3, nichts gesendet). Ist das
  Factory-Repo nicht erreichbar, landet der Fund im Abschnitt „Factory-Funde (nicht übertragen)" der Task-Datei (F8).
  Die Zuordnungsregel Factory/Projekt steht nur noch in `git-workflow.md` → „Fund-Ablage: Factory oder Projekt"; die
  Skills `/review`, `/security-review`, `/test`, `/refactor` und `/codify` verweisen darauf. Im Factory-Repo selbst
  (kein `factory.lock`) bleibt alles wie bisher. `pre-commit.sh` Check 4 bezieht sein Credential-Muster jetzt aus
  `content-guard.sh` und verhält sich unverändert. **Für Konsumenten:** nichts zu tun.
- **Neues Projekt per `factory-sync.sh --init <version>` (#92, Factory-ADR-063 Nachtrag E51–E59):** Ein leeres Repo
  (nur `.git`) bekommt die Dateien einer Version, `factory.lock`, die Vorlagen der Anpassungsstellen aus `templates/`
  der aufrufenden Kopie und die Git-Hooks; nichts wird committet. Anleitung: `docs/factory/NEW-PROJECT.md`.
  `/setup-project` befüllt danach die `{{…}}`-Platzhalter und `factory.config.yml` → `commands.*` statt die Gate-Skripte
  zu ändern; der Skill ist dafür auf den Konsumenten-Stand gebracht (übernommene Dateien bleiben unangetastet).

### Geändert

- **`pre-commit.sh` scannt unveränderte übernommene Dateien nicht mehr (#92, E59):** Die Inhalts-Checks (Konflikte,
  Debug, TODO, Credentials) lassen übernommene Dateien aus, deren Index- und Arbeitsbaum-Stand dem Hash im gestagten
  `factory.lock` entspricht – sonst blockierte schon der erste Commit eines neuen Projekts an Mustern in der
  Factory-Doku. Geänderte übernommene Dateien und alle Projektdateien werden weiter gescannt; scheitert die Prüfung,
  wird alles gescannt. Nennt das gestagte Lock einen Projektbereich oder eine Anpassungsstelle, gibt es keine Ausnahme
  (voller Scan, Warnung). Die Ausnahme ist nie still: `pre-commit.sh` nennt die Anzahl ausgelassener Dateien und warnt,
  wenn das Lock gegenüber `HEAD` neu oder geändert ist (AK92.15). Im Factory-Repo (kein `factory.lock`) unverändert.

### Entfernt

- **`scripts/init-factory.sh` (#92, E57):** aufgegangen in `factory-sync.sh --init`. Der nächste Sync löscht die Datei
  bei Konsumenten als „entfallen". **Für Konsumenten:** nichts zu tun.

## v0.9.0 – 2026-12-04

Bündelt alles seit v0.8.0 (#41, #43, #55, #60, #61, #62, #63, #64, #66, #67, #70, #72, #76, #81, #87). **Für Konsumenten
zu tun:** `factory-integrity` (#62) und `task-checkboxes` (#76) als Required Checks in `protect-main` eintragen
(`OPERATING.md` §0.7/§0.8). **Breaking nur für selbst gehostete Runner** ohne Docker, ohne passwortloses `sudo`/`iptables`
oder unter Runner-Version 2.327.1 (#41, #66, #43); GitHub-gehostete Runner: nichts zu tun.

### Neu

- **Merge-Gate `task-checkboxes` (Factory-ADR-029, Nachtrag #76):** Neuer Workflow `factory-task-checkboxes.yml` mit dem
  Job `task-checkboxes` (`scripts/checks/task-checkboxes-check.sh`): rot, solange `tasks/task-<id>-*.md` zur Task-ID des
  Head-Branches eine offene Checkbox hat; im Draft übersprungen, `ready_for_review` startet nur diesen Workflow.
  **Für Konsumenten:** nach dem Merge des Updates `task-checkboxes` als Required Check in `protect-main` eintragen
  (`OPERATING.md` §0.8), sonst blockiert er nicht. Neue Helfer für `/pr-shepherd`: `scripts/checks/pr-check-wait.sh`
  (wartet nach `gh pr ready` auf einen bestandenen Gate-Lauf) und `scripts/checks/final-state-check.sh` (Endzustand über
  `lib/verify-final-state.sh`). Folgen nach dem Update:
  - Vor dem Update abgezweigte Branches enthalten den Workflow nicht und hängen nach dem Eintragen auf „Expected – Waiting
    for status": gegen `origin/main` rebasen.
  - Offene PRs mit Task-Dateien aus der alten Vorlage werden beim Verlassen des Drafts oder beim nächsten Push rot, bis
    alle Haken gesetzt sind.
  - Jede offene Checkbox der Task-Datei zählt, nicht nur die Status-Haken: Akzeptanzkriterien, die Vorlagen-Zeile
    `- [ ] GIVEN …`, eigene Abschnitte.
  - Branches ohne `<typ>/<zahl>-` (z. B. `feature/ABC-12-x`) und Task-IDs ohne Task-Datei bleiben ungeprüft grün.
  - Bekannte Grenzen des Musters: `+ [ ]`, `1. [ ]` und `> - [ ]` zählen nicht, `- [ ]` in Codeblöcken zählt mit.

- **Erweiterungspunkt `scripts/project/checks/preflight.d/` beim Start (Factory-ADR-067, #55):** `start-work.sh` (vor
  Issue-Anlage und Worktree) und `run-pipeline.sh` (im Preflight, auch bei `--dry-run`) führen die ausführbaren Skripte
  dieses Verzeichnisses lexikalisch aus, über die neue Funktion `run_project_checks_warn` in `scripts/lib/gate-config.sh`.
  Anders als `pre-*.d` ist der Punkt **nur warnend**: Ein Fehlschlag oder ein fehlendes Ausführbar-Bit ergibt eine `⚠`-Zeile
  mit Skriptname, Ablauf und Exit-Code des Aufrufers bleiben unverändert. stdin der Skripte ist `/dev/null`, die Ausgabe
  erscheint direkt. Vertrag für Skripte: `OPERATING.md` → Erweiterungspunkte. Ohne Verzeichnis ändert sich nichts.
- **`install-yq.sh` auch für Linux/arm64 (Factory-ADR-067 §5, #55):** Je Architektur ein eigener gepinnter SHA-256
  (`amd64` unverändert, `arm64` neu), Auswahl über `uname -m`; jede andere Architektur und jedes andere OS bricht weiter
  fail-closed ab. Ein Versions-Bump ändert jetzt drei Zeilen (`YQ_VERSION`, `YQ_SHA256_AMD64`, `YQ_SHA256_ARM64`) und
  die zwei Pin-Literale der ausgelieferten Suite. Für Konsumenten nichts zu tun.

### Geändert

- **Stage-3-Regel „Interrupt statt Rückfrage" in jedem Pipeline-Skill (#81):** `/implement` (allgemein, ADR-Sonderfall
  bleibt), `/review`, `/test`, `/refactor`, `/security-review` und `/codify` stellen unter `FACTORY_STAGE=3` keine
  Rückfrage mehr, sondern eskalieren über `scripts/raise-interrupt.sh` (Typ z. B. `MISSING_INFO`, ADR-004) – eine
  unbeantwortete Rückfrage endete sonst als stiller Exit 0. Neuer Guard in der ausgelieferten Suite: jeder Skill, den
  `run-pipeline.sh` per `run_skill` aufruft, muss die Regel samt Interrupt-Skript, ADR-004 und Vorfall-Verweis tragen;
  ein neu aufgerufener Skill ohne Regel macht die Suite rot.
- **Release-Code im Job `fetch` nur noch im Container (Factory-ADR-063, Nachtrag 2026-11-20 E28–E34, #41):** `factory-update.yml`
  ruft `factory-update.sh fetch-isolated` auf. Der Code des noch ungeprüften Release läuft in einem unprivilegierten Container
  (ohne Capabilities, ohne Runner-Dateien, ohne Token-Variablen) und erreicht das Runtime-Token des Laufs nicht mehr, das
  Caches im Scope von `main` schreiben darf. Bundle und Update-PR bleiben unverändert. Neuer CI-Job `fetch-container-smoke`.
  **Breaking für selbst gehostete Runner ohne Docker:** Dort endet der Job `fetch` rot, ohne Rückfall auf eine Ausführung ohne
  Container. GitHub-gehostete Runner haben Docker, dort ist nichts zu tun.
- **Netz des Fetch-Containers abgeschottet (Factory-ADR-063, Nachtrag 2026-11-21 E35–E41, #66):** Der Container hängt in einem
  eigenen Docker-Netz ohne IPv6; Regeln auf dem Runner sperren für ihn den Host (Bridge-Gateway), `169.254.0.0/16`
  (Metadaten-Dienst) und den Azure-WireServer `168.63.129.16` außer DNS. Das Internet bleibt erreichbar. Der Smoke-Job
  `fetch-container-smoke` prüft die Sperre im echten Container. **Breaking für selbst gehostete Runner ohne passwortloses `sudo`
  oder `iptables`:** Dort endet der Job `fetch` rot, ohne Rückfall auf ein Netz ohne Sperre. Mehrere Runner-Instanzen an einem
  Docker-Host führen `fetch` nacheinander aus (Lock `/tmp/factory-fetch.lock`, `flock`), sofern sie dasselbe `/tmp` sehen
  (sonst Factory-ADR-063 Restrisiko 6, `OPERATING.md` §0.6). GitHub-gehostete Runner: nichts zu tun.
- **`factory-integrity` als Required Check im Konsumenten (Factory-ADR-029, Nachtrag 2026-11-24, #62):** In Repos mit
  `factory.lock` gehört der Job `factory-integrity` zu den Required Checks von `protect-main`, zusätzlich zu den bestehenden
  Checks; im Factory-Repo bleibt er No-op und nicht required. **Für Konsumenten zu tun (einmalig, `OPERATING.md` §0.7):** erst
  die Erst-Einbindung nach `main` mergen, **danach** `factory-integrity` im Ruleset eintragen. Danach hängt jeder PR, dessen
  Branch den Job noch nicht enthält, auf „Expected – Waiting for status" (Abhilfe: gegen `main` rebasen). Soll-Ist-Abgleich und
  Notfallverfahren (Factory-Repo/Tag/Release-Manifest nicht erreichbar) stehen im Nachtrag.
- **GitHub-Actions auf Node-24-Majors (#43):** Die ausgelieferten Workflows (`factory-ci.yml`, `factory-update.yml`,
  `factory-poll.yml`) binden `actions/checkout@v7`, `actions/upload-artifact@v7` und `actions/download-artifact@v8` ein statt
  der `@v4`-Majors mit der abgekündigten Laufzeit Node 20; die Warnung „Node.js 20 is deprecated" entfällt. Ein Guard der
  Self-Test-Suite verhindert die Rückkehr auf einen Major unter v5. `download-artifact@v8` bricht bei einem Digest-Mismatch
  zwischen `fetch` und `publish` per Default ab (vorher Warnung) – gewollt fail-closed. **Breaking für selbst gehostete
  Runner unter Version 2.327.1:** Dort scheitert jeder ausgelieferte Workflow beim Laden der Action; Runner aktualisieren.
  GitHub-gehostete Runner: nichts zu tun.
- **Anhang „Branch-Protection richtig einordnen" in `OPERATING.md` an Factory-ADR-029 angeglichen (#72):** Branch-Protection
  per Ruleset `protect-main` ist Voraussetzung (PR-Pflicht, Required Checks, Integritäts-Gate nach §0.7), keine optionale
  Hygiene mehr; projektspezifische Aussagen zum Deploy-Gate sind aus der ausgelieferten Datei entfernt. Ein Guard der
  Self-Test-Suite verhindert die Rückkehr der alten Einstufung.
- **Lessons nachgetragen (#60, #64):** Learnings aus nothra/tch-gastro-services#427 und nothra/tch-gastro-services#428
  stehen jetzt in `docs/factory/lessons/` (`testing.md`, `build-tooling.md`, `factory-workflow.md`) samt Index sowie in
  `guidelines/bash-gotchas.md` (u. a. Mutationsbeleg bei Floor-Bumps, Umgang mit Wegwerf-Artefakten).

### Behoben

- **Offene Status-Checkboxen der Task-Datei vor dem Merge (#76):** Jeder Status-Haken der Vorlage ist jetzt in genau dem
  Skill-Text benannt, der ihn setzt (`/implement`, `/review`, `/test`, `/refactor`, `/security-review`, `/codify`,
  `/pr-shepherd`); `/requirements` ersetzt die Vorlagen-Zeile `- [ ] GIVEN …`. Der Merge scheitert an offenen Haken über
  das neue Gate `task-checkboxes` (siehe „Neu"). `/pr-shepherd` Schritt 6 setzt `Fertig / PR erstellt`, prüft das Gate,
  committet, löst erst dann den Draft auf, wartet auf einen bestandenen Gate-Lauf und weist nach dem Merge-Befehl den
  Endzustand über `scripts/checks/final-state-check.sh` nach (sonst `INCOMPLETE_OUTCOME`) – keine „Merge freigegeben"-Notiz mehr vor dem
  Nachweis. Der Hinweis-Hook `completion-check.sh` nutzt dasselbe Checkbox-Muster wie das Gate.
- **Locale-Erkennung der Self-Test-Suite unter glibc (#55):** `locale -a` meldet die deutsche UTF-8-Locale unter glibc als
  `de_DE.utf8`, unter macOS als `de_DE.UTF-8`; die Suite erkannte nur die zweite Schreibweise und übersprang die
  Locale-Tests (nothra/tch-gastro-services#96, nothra/tch-gastro-services#341) unter Linux auch dann, wenn die Locale
  installiert war. Beide Schreibweisen zählen jetzt. Für Konsumenten nichts zu tun.
- **`pre-commit.sh` prüft einen großen Staged-Diff fail-closed (#70):** Konfliktmarker, Debug-Statements und Credentials
  wurden per `git diff --cached | grep -q` gesucht; bei einem Diff über der Pipe-Puffergröße und frühem Treffer brach `git diff`
  an SIGPIPE ab, die Prüfung meldete „✓" und der Commit ging durch. Der Diff wird jetzt einmal gelesen und per Here-String
  geprüft; ein Lesefehler blockiert den Commit mit der Meldung „Staged-Diff nicht lesbar". Scheitert `grep` selbst
  (Exit > 1 oder keine Temp-Datei für den Here-String), blockiert der Check mit „Prüfung nicht ausführbar" statt „✓"
  zu melden. Für Konsumenten nichts zu tun.
- **`ownership-check.sh` liest getrackte Pfade byte-genau (#63):** `git ls-files -z` statt Quoting-Abhängigkeit: Pfade mit
  Nicht-ASCII-Zeichen, Anführungszeichen, Backslash oder Tab werden korrekt zugeordnet, der Tabellenmodus überspringt keinen
  Pfad mit `|` mehr, ein Zeilenumbruch im Pfad endet fail-closed mit Exit 2.
- **`ownership-check.sh` räumt Temp-Dateien per EXIT-Trap auf (#87):** auch bei Abbruch per Signal (SIGTERM); Temp-Dateien
  liegen unter `${TMPDIR:-/tmp}`, ein Fehler beim Anlegen endet mit Exit 2.
- **Pipeline-Summary findet die Task-Datei (#67):** `run-pipeline.sh` las in der Abschluss-Zusammenfassung
  `tasks/task-<id>.md` statt `tasks/task-<id>-<slug>.md` (Factory-ADR-013) und meldete die Task-Datei als fehlend; die
  Summary nutzt jetzt dieselbe Datei wie der Pipeline-Start.
- **SIGPIPE-Flakes in den Self-Tests (#61):** `printf … | grep -q` konnte unter Last sporadisch rot werden; die Suiten prüfen
  per Here-String (Helfer `grep_in`), ein Guard (`pipe_grep_q_lines`) verhindert neue Fundstellen. Für Konsumenten nichts zu tun.

## v0.8.0 – 2026-11-15

Bündelt alles seit v0.7.0 (#37, #44, #45, #47, #49, #51, #52). Mit dieser Version entfällt die Einschränkung zu
`FACTORY_SYNC_TOKEN` aus v0.7.0 (siehe #37): das Secret darf im Konsumenten jetzt im Environment `factory-update` angelegt werden.
Es sind mehrere Breaking-Änderungen mit Migration enthalten (#37, #44, #49); die Versionsnummer v0.8.0 steht jetzt für
diesen Stand (nicht für T2b).

### Geändert

- **Factory-Lessons-Index ausgeliefert (Factory-ADR-037/047 Nachtrag, #44):** Der Index der Factory-Lessons steht nicht
  mehr in `docs/factory/PROJECT-CONTEXT.md` (Anpassungsstelle, wurde nie ausgeliefert), sondern zweistufig in
  ausgelieferten Dateien: Übersicht je Lesson-Datei mit „Laden bei"-Trigger in `docs/factory/FACTORY.md`, Einzelzeilen in
  der neuen `docs/factory/lessons/INDEX.md` (nicht `@import`-geladen). `/codify` schreibt dorthin. Der
  `@import`-Deckel misst zusätzlich Bytes, beide Grenzen neu hergeleitet: `MAX_IMPORT_LINES` 750 (vorher 1100),
  `MAX_IMPORT_BYTES` 38.000 (neu). „Portabilität in Gate-/Shell-Skripten" steht jetzt in `bash-gotchas.md` § 20.
  **Breaking ohne Migration:** Mit altem Index (~53 KB) in `PROJECT-CONTEXT.md` ist `pre-push` Check 6
  (`import-context-limit-check.sh`) nach dem Sync rot. **Migration:** Den Abschnitt `#### Factory-Lessons` samt
  Einzelzeilen aus dem eigenen `docs/factory/PROJECT-CONTEXT.md` entfernen, **im selben PR wie den Sync**;
  Projekt-Lessons bleiben dort.

- **Turn-Budget von `/implement` nach AK-Zahl gestaffelt (Factory-ADR-065, #49):** `run-pipeline.sh` gibt
  `/implement` bei 1–5 AK 20 Turns, bei 6–11 AK 40, ab 12 AK 60 – auch in den Rework-Iterationen nach `/review`.
  Neuer Knopf `skills.implement.max_turns_by_size` (Gate-Regel 4d: Budgets in `[1, 80]`, `mid.from >= 2`,
  `high.from > mid.from`). `MAX_TURNS` sticht die Staffelung weiterhin. **Breaking:** ohne Spec
  `docs/specs/spec-<id>-*.md`, ohne Abschnitt `## Akzeptanzkriterien` oder mit 0 AK bricht die Pipeline jetzt im
  Preflight ab (vorher nur Warnung) – auch mit `--dry-run`. **Migration:** vor dem Lauf `/requirements <id>`
  ausführen.

- **Worktree-Dateispiegelung konfigurierbar (Factory-ADR-063 Nachtrag 2026-11-01, #47):** `start-work.sh` spiegelt nicht
  mehr fest die `.env.local`, sondern genau die Dateien aus dem neuen Schlüssel `start_work.copy_files` (Liste relativer
  Dateipfade, Default `[]`; Schutzlogik unverändert: nie überschreiben, Modus erhalten, kein Abbruch; neu: kopiert
  wird nur, was im Worktree gitignoret ist, sonst Warnung und Überspringen). Das Config-Gate
  prüft die Einträge (Regel 9). Opt-out heißt jetzt `FACTORY_WT_SKIP_COPY=1`, `FACTORY_WT_SKIP_ENV=1` bleibt als Alias.
  `start_work.hint` erscheint immer, wenn gesetzt – auch ohne Kopie und im In-Place-Modus. **Migration:** wer die
  bisherige Kopie behalten will, setzt in `factory.config.yml` `start_work.copy_files: [".env.local"]`; ohne den Eintrag
  entfällt die Kopie nach dem Update still.

- **Token und Release-Code getrennt (Factory-ADR-063 Nachtrag 2026-10-31, #37):** `factory-update.yml` besteht aus vier Jobs
  (`guard`, `preflight`, `fetch`, `publish`); das Token liegt nur in `preflight`/`publish` als Secret des Environments
  `factory-update` (Branch-Regel `main`), der Code des abgeholten Release läuft nur in `fetch` ohne Secret, das Ergebnis
  wandert als `git bundle` zu `publish`, das es prüft und den Commit neu erzeugt. **Umziehen vor dem Update:** ein bestehendes
  Repository-Secret `FACTORY_SYNC_TOKEN` ins Environment verschieben und löschen, sonst endet `guard` rot
  (`docs/factory/OPERATING.md` §0.6).

- **Ursprungs-Stack aus ausgelieferten Anweisungstexten entfernt (#45):** Agent-Personas, Skills, Guidelines, Lessons,
  die Kommentare in `pre-push.sh` und `gitignore.factory` enthalten keine Stack-Details des Ursprungs-Projekts mehr
  (Test-/Build-Werkzeuge, Framework-Routen, ORM-Beispiele); die Stellen sind generisch formuliert. `gitignore.factory`
  führt das Muster `*.tmp.spec.tsx` nicht mehr; wer es braucht, trägt es in `.gitignore.project` ein. Im Factory-Repo
  prüft ein neuer Stack-Begriff-Guard in der Projekt-Suite die ausgelieferten Pfade, der C1-Guard erkennt jetzt auch
  Komposita der langen Begriffe.

- **Self-Test-Suite läuft in parallelen Gruppen (Factory-ADR-066, #52):** `scripts/checks/tests/factory-lock-tests.sh` ist in
  fünf Gruppen (`factory-lock-23`, `-24a`, `-24b`, `-37a`, `-37b`) mit gemeinsamen Helfern in `lib/factory-lock-fixtures.sh`
  geteilt; `run-tests.sh` startet sie über `lib/test-groups.sh` als Teilprozesse, Ausgabe und Zähler erscheinen in
  Startreihenfolge. Abdeckung unverändert. `FACTORY_SELF_TEST_SERIAL=1` führt die Gruppen nacheinander aus (Fehlersuche, knappe
  Rechner). CI-Job `factory-self-test` (Linux): 3 min 14 s → 1 min 44 s. **Hinweis:** Wer `factory-lock-tests.sh` direkt
  aufruft oder referenziert, nutzt jetzt `run-tests.sh` bzw. die Gruppendateien.

- **Nur Factory-Repo, nicht ausgeliefert – Suite-Gate im pre-push (#51):** `commands.test` zeigt auf
  `scripts/project/checks/factory-suite-gate.sh`; bei einem Diff, der nur unter `tasks/` oder `docs/specs/` liegt, überspringt
  es lokal die ausgelieferte Suite (CI bleibt fail-closed). `FACTORY_FORCE_FULL_SUITE=1` erzwingt den vollen Lauf. Konsumenten
  merken davon nichts.

## v0.7.0 – 2026-10-31

Erste Version, die ein Konsumenten-Repo selbst abholen und aktuell halten kann (T2a, Epic
`nothra/tch-gastro-services#424`). Bis v0.7.1 gilt die Einschränkung zu `FACTORY_SYNC_TOKEN` unten.

### Neu

- **Konsumenten-Vertrag (Factory-ADR-064, #22):** `ownership-check.sh` kennt zwei Modi. Mit `factory.lock` im Wurzelverzeichnis
  gilt allein der Lock (Seite `factory` = seine Pfadmenge), ohne Lock weiter `OWNERSHIP.md`. Die Liste der
  Anpassungsstellen liefert die Factory als `scripts/checks/customization-points.txt` mit.

- **Abholen und Integritäts-Gate (Factory-ADR-063 Nachtrag 2026-10-25, #23):** `bash scripts/factory-sync.sh <version> [--adopt]`
  holt einen Tag aus `upstream.repo` (neuer Schlüssel in `factory.defaults.yml`, Default `nothra/dev-factory`), prüft jede Datei
  gegen das Release-Manifest, übernimmt atomar (Backup + Rückbau) und schreibt `factory.lock`. `--adopt` erlaubt die
  Erstabholung über abweichende Dateien. `scripts/checks/factory-integrity-check.sh` verhindert, dass ein Projekt übernommene
  Dateien still ändert: lokale Stufe offline in `pre-commit.sh`/`pre-push.sh`, CI-Stufe (`--ci`, Job `factory-integrity`)
  zusätzlich gegen das Release-Manifest des Tags. Beschreibung in `docs/factory/OPERATING.md` §5.5a.

- **Update-Workflow (Factory-ADR-063 Nachtrag 2026-10-30, #24):** `.github/workflows/factory-update.yml` läuft täglich und per
  `workflow_dispatch`, erkennt eine neuere Version in `upstream.repo`, holt sie mit `factory-sync.sh` ab und pflegt dafür **einen**
  Update-PR auf dem festen Branch `chore/factory-update` (Release Notes jeder übersprungenen Version im Body). Er merged nie und
  setzt kein Auto-Merge; über den PR entscheiden die Gates und der Mensch. Push und PR laufen mit dem PAT `FACTORY_SYNC_TOKEN`
  (nicht `GITHUB_TOKEN`, damit die Gates am PR laufen); ohne `factory.lock` ist der Lauf ein grüner No-op. Logik in
  `scripts/factory-update.sh`, Einrichtung und Rotation des Tokens in `docs/factory/OPERATING.md` §0.6. Das Gate
  `pr-closes-issue` lässt den Update-PR ohne Issue durch (nur dieser Branch im selben Repo).

### Geändert

- Die Compose-Tests der ausgelieferten Self-Test-Suite bauen ihre Projekt-Fragmente selbst; der Abgleich „committete
  `settings.json`/`.gitignore` == Zusammensetzung“ liegt beim Konsumenten im Integritäts-Gate, im Factory-Repo in der Projekt-Suite.
- Die ausgelieferte Self-Test-Suite ist konsumenten-neutral; Prüfungen, die das Factory-Repo voraussetzen, laufen in
  `scripts/project/tests/` (lokal über `pre-push.d/`, in CI als Job `project-self-test`) (#28).
- Der @import-Deckel-Test liest `CLAUDE.md`/`PROJECT-CONTEXT.md` des Konsumenten nicht mehr: er läuft nur noch in der
  Projekt-Suite des Factory-Repos, die Kontextgröße ist Sache des Projekts (#32).
- Ausgelieferte Dateien verweisen für die Dateizuordnung (Lesson-/Kleinfund-Ort, Besitzer-Kopf) auf
  `bash scripts/checks/ownership-check.sh --list factory` statt auf `docs/factory/OWNERSHIP.md` – im Konsumenten gibt es
  sonst tote Links (#27).

### Breaking

- `docs/factory/OWNERSHIP.md` wird nicht mehr ausgeliefert (Factory-ADR-064 D5). Mit `factory.lock` bestimmt allein der Lock
  die Seite `factory`; ein Projekt ohne Lock pflegt `OWNERSHIP.md` selbst (Seite `project`).
- Mit `factory.lock` lehnen `pre-commit.sh`/`pre-push.sh` und der CI-Job `factory-integrity` jede lokale Änderung an einer
  übernommenen Datei ab. Änderungen an Factory-Dateien gehen ab jetzt über das Factory-Repo und eine neue Version.

### Bekannte Einschränkungen

- **#37 offen – `FACTORY_SYNC_TOKEN` erst ab v0.7.1 hinterlegen.** `factory-update.sh` führt im selben Job Code des noch
  ungeprüften Release aus, der an das schreibberechtigte Token kommen kann. Das Secret daher im Konsumenten erst nach dem
  Fix in v0.7.1 anlegen. Bis dahin endet der Workflow bei vorhandenem `factory.lock` ohne Token sauber mit Fehler
  (`FACTORY_SYNC_TOKEN fehlt …`, FS-T2.3), ohne etwas zu ändern; Updates holt der Mensch manuell mit
  `bash scripts/factory-sync.sh <version>`.

## v0.6.1 – 2026-10-24

Patch-Release ohne Verhaltensänderung.

### Geändert

- Lizenz Apache-2.0 ergänzt (`LICENSE`).
- Bezeichnung der Factory in Doku, Workflows und Skripten neutralisiert (#18).

## v0.6.0 – 2026-10-24

Erste Version der Factory als eigenständiges Repo. Sie wurde mit ihrer Historie aus
[`nothra/tch-gastro-services`](https://github.com/nothra/tch-gastro-services) herausgelöst (Epic
`nothra/tch-gastro-services#424`, Factory-ADR-063); Autoren und Daten der Commits sind unverändert.

### Neu

- **Eigenes Repo mit Release-Mechanik:** SemVer-Tags `vX.Y.Z`, GitHub Release mit Release Notes und dem Manifest
  `factory-release.json` (Pfad + SHA-256 je ausgelieferter Datei, Seite `factory` laut `docs/factory/OWNERSHIP.md`
  am Tag). `scripts/factory-release-manifest.sh` und `scripts/factory-release-check.sh` sind Teil der Auslieferung.
- **Dateizuordnung:** `docs/factory/OWNERSHIP.md` ordnet jede Datei genau einer Seite zu (`factory` = ausgeliefert,
  `project` = Anpassungsstelle); `scripts/checks/ownership-check.sh` erzwingt das im Push-Gate.
- **Anpassungsstellen statt Mischdateien:** `CLAUDE.md` importiert `docs/factory/FACTORY.md` (generisch) und
  `docs/factory/PROJECT-CONTEXT.md` (projekteigen); `.claude/settings.json` und `.gitignore` entstehen per
  `scripts/factory-sync.sh --compose` aus Factory- und Projekt-Fragment; Erweiterungspunkte der Git-Gates unter
  `scripts/project/checks/pre-commit.d/` und `pre-push.d/`.
- **Gate-Kommandos aus der Konfiguration:** `commands.{lint,test,typecheck,format,coverage,install}` in
  `factory.config.yml` (kein pnpm-Default); `labels.{kinds,aspects,aspects_extra}` und `start_work.hint`.
- **Factory-ADRs** liegen unter `docs/factory/adr/` (Nummern unverändert), generische Lessons unter
  `docs/factory/lessons/`.
- **Self-Tests:** die Suite isoliert sich von der Git-Hook-Umgebung (`GIT_DIR` & Co.), sodass sie sicher als
  `commands.test` im pre-push-Hook eines Worktrees läuft.

### Breaking

- Adoptierende Projekte beziehen die Factory-Dateien künftig aus diesem Repo (Release-Manifest) statt aus einem
  Template-Klon; die Umstellung ist der nächste Schritt (T2) und noch nicht vollzogen.
- `commands.*` müssen in `factory.config.yml` gesetzt sein; ein fehlendes Pflicht-Kommando bricht das Gate mit dem
  Schlüsselnamen ab (kein stiller pnpm-Fallback).
- Factory-ADRs liegen nicht mehr in `docs/adr/`, sondern in `docs/factory/adr/`; Verweise sind als `Factory-ADR-NNN`
  zu schreiben.
- `.claude/settings.json` und `.gitignore` sind Ergebnis von `factory-sync.sh --compose` und werden nicht mehr von
  Hand geändert (Fragment ändern, neu zusammensetzen, beides committen).
- Verweise auf das Ursprungs-Repo sind als `nothra/tch-gastro-services#<nr>` qualifiziert; ein unqualifiziertes `#<nr>`
  meint dieses Repo.
