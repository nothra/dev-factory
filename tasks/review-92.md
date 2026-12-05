# Review: Task 92

Drei Runden (Logik, Code-Qualität, Architektur) gegen `git diff origin/main...HEAD` (23 Dateien, +1331/−236),
Spec `docs/specs/spec-92-neuprojekt-factory-sync-init.md`, ADR-063 Nachtrag E51–E58. Rein lesend; die Nachstellung im
Scratch-Repo lief mangels Freigabe nicht, die Findings beruhen auf Code-Lesen.

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)
- [x] [scripts/checks/pre-commit.sh:41-43] Die Prüfung „Index = Arbeitsbaum" vergleicht `git diff --name-only` per `grep -qxF` mit dem rohen Lock-Pfad. Bei `core.quotePath=true` (Default) erscheinen Pfade mit Nicht-ASCII-Zeichen oder `"` gequotet (`"docs/\303\244.md"`), der Vergleich trifft nie. Szenario: Credential in übernommene Datei mit Umlaut-Pfad, `git add`, Arbeitsbaum zurücksetzen → Arbeitsbaum = Lock, Datei fällt aus dem Inhalts-Scan, Check 5a vergleicht nur Arbeitsbaum-Hashes → Commit mit Credential geht durch. Heute latent (keine Nicht-ASCII-Pfade im Manifest), `fl_validate_manifest` erlaubt sie aber. Fix: `-z`/NUL-getrennt vergleichen, robuster den Index-Blob (`git ls-files -s -z`) gegen den Lock-Hash prüfen (schließt auch `assume-unchanged`). Testfall mit Nicht-ASCII-Pfad in `factory-lock-92-tests.sh` ergänzen.
- [x] [scripts/checks/pre-commit.sh:31-58] Gate-Verhalten geändert (Inhalts-Checks 1–4 lassen unveränderte übernommene Dateien aus, gilt für **jeden** Konsumenten mit `factory.lock`), begründet aber nur in der Task-Notiz. Weder ADR-063-Nachtrag (Konsequenzen-Liste nennt `pre-commit.sh` nicht), Spec noch OPERATING §5.5a. Vorschlag: E59 im Nachtrag (Ausnahme nur bei identischem Hash, fail-safe zum vollen Scan) + ein Satz in OPERATING.
- [x] [CHANGELOG.md:6] Kein Eintrag unter `## Unreleased` für #92, obwohl ausgelieferte Dateien sich für Konsumenten spürbar ändern: neuer Modus `--init`, `init-factory.sh` entfällt (nächster Sync löscht sie), `pre-commit.sh`-Verhalten, neuer `/setup-project`-Ablauf. Lesson `lessons/factory-workflow.md` (INDEX.md:171) verlangt den Eintrag im selben PR; #91 hat es vorgemacht.
- [x] [docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:1246, docs/specs/spec-92-neuprojekt-factory-sync-init.md (AK92.10), scripts/checks/tests/factory-lock-92-tests.sh:5,279,326] Unqualifiziertes `#262` – in diesem Repo gibt es kein #262, gemeint ist `nothra/tch-gastro-services#262` (Projektregel „Referenzen qualifizieren"; die Shell-String-Ausnahme gilt nur für `run-tests.sh`).
- [x] [scripts/checks/tests/factory-lock-92-tests.sh:35-37,66-73,93] Gruppe sourct `lib/factory-lock-fixtures.sh`, umgeht aber `factory_lock_setup` und ruft den Wächter `factory_lock_template_unchanged` nicht auf (alle anderen Gruppen der Lib tun es, Spec #52 AK8). Dazu Duplikate: `world_92` ≈ `world_23`, `mut_manifest_92` ≈ `mut_manifest_23`, `T23="$T92"` koppelt an ein Implementierungsdetail von `stubs_23`. Setup über die Lib führen (ggf. Parameter für Vorlagen-Builder) und Wächter aufrufen.
- [x] [scripts/checks/tests/factory-lock-92-tests.sh:112] Testlücke AK92.5: Das Fixture-Upstream hat kein `templates/`, der Test kann „Vorlagen aus der aufrufenden Kopie" nicht von „aus dem Tag-Klon" unterscheiden. Im Upstream ein abweichendes `templates/README.md` committen und prüfen, dass das Ziel die Fassung der Kopie trägt.

## Nitpicks (optional)
- [ ] [scripts/checks/pre-commit.sh:42-44] Exit-Status der `while`-Schleife ist der des letzten `[ -f ] && ! grep && printf`; ist der letzte Lock-Pfad kein Kandidat, greift `|| return 1` → voller Scan. Fail-safe, aber die Lockerung wirkt zufällig je nach Sortierung. `if …; then printf; fi` statt `&&`-Kette.
- [ ] [scripts/checks/pre-commit.sh:36] Lock wird aus dem Arbeitsbaum gelesen, nicht aus dem Index (`git show :factory.lock`). Datei + Lock-Hash gemeinsam geändert → Datei fällt aus dem Scan, lokal grün; erst CI-Integrität fängt es. Entweder Index-Lock lesen oder bewusst festhalten.
- [ ] [scripts/factory-sync.sh:402] Leer-Prüfung nicht fail-closed: `ls -A` ohne Statusprüfung; scheitert `ls`, gilt das Ziel als leer. `listing="$(ls -A "$ROOT")" || die …`.
- [ ] [scripts/factory-sync.sh:138-155] Rückbau nicht gegen zweites SIGINT geschützt (`trap '' INT TERM` am Anfang von `cleanup_pull`), Fehler von `rm`/`cp` im Rückbau werden still ignoriert und das Ergebnis nicht gemeldet.
- [ ] [scripts/factory-sync.sh:453] `✓ Factory … eingebunden` erscheint vor `install_hooks_after_init`; scheitert der Installer, folgt auf den Haken das Banner „Bootstrap unvollständig". Der entfallene Test „kein Erfolgs-Banner ohne Hooks" (`nothra/tch-gastro-services#262`) hat keine Entsprechung. Haken nach der Hook-Installation ausgeben, `assert_absent "$out_92" '✓ Factory'` im Hooks-Fall.
- [ ] [scripts/factory-sync.sh:455] Abschlussmeldung „erster Commit + Push, dann /setup-project" weicht von `NEW-PROJECT.md` §5 ab (dort zuerst `start-work.sh`, dann `/setup-project` im Worktree).
- [ ] [scripts/factory-sync.sh:476,486] Versionsprüfung gegen `FL_VERSION_RE` doppelt; Helfer `require_version_format`.
- [ ] [scripts/factory-sync.sh:411-433] `stage_templates` prüft und kopiert – in `validate_templates` / `copy_templates_to_stage` teilen.
- [ ] [scripts/factory-sync.sh:132,273,386,451] `compose_in_stage` hängt an globalem `PROJECT_FRAGMENTS`; als Parameter übergeben.
- [ ] [scripts/checks/tests/factory-lock-92-tests.sh] SIGINT (Spec AK92.6) ungetestet (nur Schreibfehler und SIGTERM); FS92.4 prüft `-ne 0` statt Exit 1; versteckte Datei (`.env`) als Nicht-leer-Fall nicht eigens getestet.
- [ ] [scripts/checks/tests/factory-lock-92-tests.sh:295-300] pre-commit-Setup: `cp … 2>/dev/null` ins falsche Verzeichnis, dann `mkdir`/`mv`, ohne fail-closed-Abbruch → bei Setup-Fehler irreführend „pre-commit rot". Erst `mkdir -p`, dann kopieren, `|| exit 2`.
- [ ] [scripts/checks/tests/factory-lock-92-tests.sh:327-332] Strukturprüfung pinnt den Text `bash "$ROOT/scripts/install-hooks.sh"`, obwohl Z. 117-118/286 das Verhalten schon belegen – bricht bei reinem Umbenennen. Entfernen.
- [ ] [scripts/project/tests/run-tests.sh:1588,1599-1601] `git92` ≈ `git_23`, jq-Manifestbau ≈ `mk_manifest_23` – zweite Quelle des Manifest-Formats.
- [ ] [scripts/project/tests/run-tests.sh:1473ff] `templates_drift_92` liest `customization-points.txt` mit eigenem `grep -vE`; Produktion nutzt `fl_customization_points` (trimmt Whitespace/CR). Guard und Code können auseinanderlaufen – Lib sourcen.
- [ ] [scripts/project/tests/run-tests.sh:1557 / factory-lock-92-tests.sh:333-334] Prüfung „`init-factory.sh` existiert nicht" in beiden Suiten; das zerlegte Literal `"init-""factory.sh"` ohne Warum-Kommentar.
- [ ] [scripts/project/tests/run-tests.sh:1617] `case` im `gh`-Stub ist tot (jeder Zweig `exit 0`).
- [ ] [scripts/project/tests/run-tests.sh:1506] `grep -v 'nothra/dev-factory'` nimmt ganze Zeilen aus dem Scan; nur das Literal entfernen (`strip_literal_37`).
- [ ] [templates/docs/factory/PROJECT-CONTEXT.md:51] Liste „Eigene Anpassungsstellen" ist eine Kopie von `customization-points.txt` ohne Drift-Guard (für die Datei dieses Repos gibt es einen).
- [ ] [.claude/commands/setup-project.md:43] „danach kein `{{` mehr" deckt nur `PROJECT-CONTEXT.md`, `CLAUDE.md`, `README.md`; `templates/factory.config.yml:2` und `templates/.github/workflows/ci.yml:1` enthalten ebenfalls `{{PROJECT_NAME}}`. Liste ergänzen oder Platzhalter dort entfernen.
- [ ] [docs/factory/NEW-PROJECT.md] Schritt 4 `git push -u origin main` setzt lokalen Branch `main` voraus (älteres git / `init.defaultBranch=master` → „src refspec main does not match"); `HEAD:main` oder vorher `git branch -M main`. §7 „Erste Task" obwohl §5 schon eine anlegt. Z. 98-102 Befehl ohne `FACTORY_DIR=<projekt> bash <kopie>/…`, obwohl der Text das verlangt. macOS-Hinweis: `.DS_Store` macht das Ziel „nicht leer".
- [ ] [docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:1211] Status des Nachtrags noch „Proposed"; die anderen Nachträge tragen nach Umsetzung „Accepted (Datum, umgesetzt in #N)".
- [ ] [docs/factory/OPERATING.md §5.5a] Kanonische Modus-Beschreibung von `factory-sync.sh` nennt `--init` und `NEW-PROJECT.md` nicht; `README.md` verlinkt die neue Anleitung nicht.
- [ ] [ADR-063 E53] Vertrauen „aufrufende Kopie = Klon desselben Tags" ungeprüft; eine Warnung bei abweichender Versionszeile in `FACTORY.md` der Kopie wäre günstig (für AK2.7c bewusst abweichend, daher nur Warnung).

## Rework-Stand (/implement, 2026-12-05)

Alle sechs wichtigen Findings behoben. Nitpicks behoben: pre-commit `while`-Status und Index-Lock (neu geschrieben,
Gemeinsam-Änderung von Datei + Lock in E59 bewusst festgehalten), Leer-Prüfung fail-closed, Rückbau gegen zweites
Signal geschützt und Fehler gemeldet, Erfolgsmeldung nach den Hooks (+ `assert_absent` im Hooks-Fall), Abschlussmeldung =
NEW-PROJECT.md §4–5, `require_version_format`, Tests (`.env`, FS92.4 Exit 1, pre-commit-Setup fail-closed,
Strukturpin entfernt), Projekt-Suite (`fl_customization_points`, Literal statt Zeile, toter `case`, Doppelprüfung),
NEW-PROJECT.md (`HEAD:main`, „Weitere Tasks", `FACTORY_DIR=<projekt> bash <kopie>/…`, `.DS_Store`), ADR-Status
Accepted, OPERATING §5.5a + README-Link, Lib-Kopfkommentar.

Offen gelassen: Z. 27/28 (`stage_templates` teilen, `PROJECT_FRAGMENTS` als Parameter) → `/refactor`; Z. 29 SIGINT
nicht testbar (Gruppe als Hintergrundjob erbt SIGINT ignoriert; Begründung im Test); Z. 32 (`git92`/jq-Manifestbau in
der Projekt-Suite); Z. 37 (Drift-Guard Vorlagen-PROJECT-CONTEXT); Z. 38 (`/setup-project`-Platzhalterliste, nur per
Patch-Workflow); Z. 42 (Versions-Warnung, Spec-Erweiterung).

## Positives
- `--init` ist wirklich eine Variante des Abhol-Modus: `open_workspace`/`fetch_verify_apply` werden geteilt, Rückbau und Lock-Reihenfolge gelten für beide Modi; der Test belegt, dass der Rückbau mitten in Phase 2 greift (Zähler n ≥ 3).
- Alle Vorprüfungen laufen vor jedem Netzzugriff (belegt per protokollierendem `curl`-Stub); die Leer-Definition erfasst ignorierte Dateien, leere Verzeichnisse und Symlinks.
- `fl_customization_points` aus `fl_protected_findings` herausgelöst: eine Quelle für Manifest- und Vorlagenprüfung, gleiches fail-closed-Verhalten.
- `pre-commit.sh`-Lockerung strikt fail-safe (jeder Fehler → voller Scan), drei Mutationstests unterscheiden Projektdatei, geänderte übernommene Datei, Index ≠ Arbeitsbaum.
- Saubere Suiten-Trennung (ADR-064 D6): ausgelieferte Gruppe nur mit Fixture-`templates/`, Happy Path mit echten Vorlagen, Drift-Guard (Negativtest je Richtung) und OWNERSHIP-Prüfung in der Projekt-Suite; AK2.7b läuft End-to-End (Bare-Remote, `start-work.sh`, alle Gates).
- Ownership vollständig (`ownership-check.sh`: 325 Dateien eindeutig), keine Herkunftsbegriffe in Vorlagen, `@import`-Grenze eingehalten (580/750 Zeilen).

## Außerhalb des Scopes (vorbestehend, nicht in diesem PR)
- `scripts/checks/pre-commit.sh:58`: `git diff --cached` ohne `--no-color --no-ext-diff` – bei `color.diff=always` oder `diff.external` laufen alle `^\+`-Prüfungen still grün (fail-open). Nicht verifiziert; Kandidat für ein Issue (Sicherheitsrelevanz, Schwelle ADR-043 → Issue).
- `scripts/factory-sync.sh:360`: `trap 'exit 130' INT TERM` beendet auch bei SIGTERM mit 130 statt 143 (kosmetisch).
- `scripts/checks/tests/lib/factory-lock-fixtures.sh:5`: Kopfkommentar listet nur Gruppen 23–66.

## Empfehlung
NEEDS_REWORK
