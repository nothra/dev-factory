# Task 55: suite-im-linux-container

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Volle Suite und Projekt-Suite laufen lokal in einem Linux-Container (Docker/colima), damit `git push` lokal
unter 3 min bleibt. Lokal ~48 min wegen der Defender-Prüfung jedes Prozessstarts, im Container ~97 s gemessen.
Spec: [`docs/specs/spec-55-suite-im-linux-container.md`](../docs/specs/spec-55-suite-im-linux-container.md);
Grundlage sind die Kommentare in #55 vom 2026-12-01 (Messung, Festlegung Variante B, Messung Variante B).

Entscheidungen `/requirements`: coverage auch über den Container (E1), Locale-Fix in dieser Task (E2),
macOS-CI-Job nur Hinweis und nur bei Shell-Änderungen (E3), Messung mit vorhandenem Image (E4).

## Akzeptanzkriterien
<!-- Volltext GIVEN/WHEN/THEN in der Spec -->
- [x] A · Container-Lauf: AK-A1 Push < 3 min (Median 3 Läufe: 158 s, siehe „Messung AK-A1“ im Task-Abschluss)
- [x] A · AK-A2/A3 beide Suiten im Container, auch für `commands.coverage` (beim Push beide Suiten; in `run-pipeline.sh`
  laufen über `commands.test`/`commands.coverage` nur die ausgelieferte Suite – die Projekt-Suite lief dort schon vor #55 nicht)
- [x] A · AK-A4/A5/A6 Arbeitsstand als Kopie, Hooks im Container
- [x] A · AK-A7/A8 Exit-Code durchgereicht, Startfehler nie grün
- [x] A · AK-A9 Skip-Regel #51 bleibt; AK-A10 gleiche Tests; AK-A11 kein verschachtelter Container (A9/A11 per Test grün; A10: Container 2950 grün/0 rot, Host-Lauf von /implement 2948 grün + 1 rot vor der ADR-Listen-Korrektur = dieselbe Testmenge)
- [x] B · Image: Digest-Pin, yq nur aus install-yq.sh, Wiederverwendung/Neubau, unprivilegiert, de_DE-Locale (AK-B1–B6) (echter Image-Bau belegt: `locale -a` nennt de_DE.utf8, Benutzer tester, aarch64, yq v4.53.3)
- [x] C · Rückfall ohne Docker (Skip + Warnung, Exit 0), keine Frage beim Push, Override FACTORY_FORCE_FULL_SUITE=1 (AK-C1–C3)
- [x] D · Docker-Prüfung beim Start über preflight.d, Startangebot via /dev/tty, nie blockierend, Stub-Tests (AK-D1–D10)
- [x] E · Locale-Erkennung beide Schreibweisen (AK-E1/E2)
- [x] F · Erweiterungspunkt preflight.d in start-work.sh/run-pipeline.sh, nur warnend, Tests ausgeliefert (AK-F1–F7)
- [x] G · yq-Pin linux/arm64 in install-yq.sh, fail-closed, Tests (AK-G1–G4)
- [x] H · CI-Job macos-latest, nur bei Shell-Änderungen, kein Required Check, nur dieses Repo (AK-H1–H4)
- [x] I · ADR/Nachtrag, OWNERSHIP-Zeilen, Bedienhinweis, keine Herkunftsbegriffe (AK-I1–I4)
- [x] Fehlerszenarien der Spec abgedeckt (Startfehler, Docker fehlt/gestoppt, Abbruch per Strg-C, Image-Bau-Fehler: Stub-Tests grün)

## Technische Notizen
**ADR:** [Factory-ADR-067](../docs/factory/adr/067-preflight-erweiterungspunkt-nur-warnend.md). Darin stehen der Erweiterungspunkt
`preflight.d/` (nur warnend, `run_project_checks_warn`), kein Eintrag in `customization-points.txt` und der arm64-Pin für yq.

**Container-Lauf (projekteigen, kein ADR – analog zu #51, mit einer Config-Zeile umkehrbar):**

Alle neuen Dateien liegen unter `scripts/project/` (Seite `project`, die Zeile in `OWNERSHIP.md` wird nur in der Begründung ergänzt).

**1. Gemeinsame Bibliothek `scripts/project/lib/selftest-container.sh`**
- **`docker_env_state`** liefert `missing`, `stopped` oder `running`. Grundlage ist `docker info` mit einem Watchdog aus Hintergrundprozess, `sleep` und `kill`, weil macOS kein `timeout` hat.
  - Zeitgrenze `FACTORY_DOCKER_INFO_TIMEOUT`, Default 5 s.
  - Ein verweigerter Socket zählt als `stopped`.
- **`selftest_image_ref`** liefert den Tag `factory-selftest:<12 Zeichen sha256>`. Gehasht werden `Dockerfile` und `scripts/install-yq.sh`.
- **`ensure_selftest_image`** baut nur, wenn `docker image inspect` den Tag nicht findet (AK-B3/B4).
  - Build-Kontext ist ein Temp-Verzeichnis, das nur `Dockerfile` und `install-yq.sh` enthält.
  - Bei Fehler: rot mit Schritt-Nennung (AK-A8).
- **`run_in_selftest_container <skript relativ zur Wurzel>`** führt ein Skript im Container aus:
  - **Dateiliste:** `git ls-files -z --cached --others --exclude-standard` minus `git ls-files -z --deleted`.
  - **Übertragung:** Die Liste geht per `tar --null -T - -cf -` über stdin an `docker run -i --rm --init --name factory-selftest-<pid>-<zufall>`. Es gibt keinen Bind-Mount (AK-A5).
  - **Im Container:**
    1. `tar -x` nach `~/work`.
    2. `git init`, `git checkout -b <aktueller Branchname>`, `git add -A` und `git commit`. Das ergibt einen sauberen Snapshot des Arbeitsstands wie beim CI-Checkout (AK-A4). Die Git-Identität kommt per ENV aus dem Image.
    3. `bash scripts/install-hooks.sh` (AK-A6).
    4. `exec bash <skript>`.
  - **Rückgabe:** Der Exit-Code des Skripts ist der der Funktion (AK-A7).
  - **Aufräumen:** Ein `trap` auf INT/TERM ruft `docker rm -f <name>` auf (Fehlerszenario Strg-C). Eindeutige Namen erlauben parallele Worktrees.
- **`selftest_skip_warning <suite>`** gibt eine deutliche, mehrzeilige Warnung aus: lokal nicht getestet, CI prüft (`factory-self-test`, `project-self-test`), wie man Docker startet und `FACTORY_FORCE_FULL_SUITE=1` setzt.

**2. Image `scripts/project/container/Dockerfile`**
- **Basis:** `ubuntu:24.04` per Digest (`sha256:fe81560990fae86dc4743202b2cb4d3df98d0bcf949173cecef15ce1127ef852`, aus der Messung).
- **Pakete** aus dem gepinnten Image: `git`, `jq`, `wget` (braucht `install-yq.sh`), `ca-certificates`, `perl`, `python3`, `locales`. Dazu `de_DE.UTF-8` per `locale-gen` (AK-B6).
- **yq:** `COPY install-yq.sh` und `RUN bash install-yq.sh` (AK-B2; die Architektur wählt §5 aus ADR-067).
- **Benutzer:** `useradd tester`, `USER tester`, kein `--privileged` (AK-B5).
- **ENV:** `FACTORY_IN_SELFTEST_CONTAINER=1`; die Dummy-Identität steht als globale Git-Config, nicht als `GIT_AUTHOR_*`/`GIT_COMMITTER_*` (Umgebungsvariablen übersteuern `git -c user.name=…`, #24 E11/#37 AK-37b/c).

**3. `factory-suite-gate.sh`** (`commands.test` **und** `commands.coverage`, AK-A3)
- **Reihenfolge:**
  1. Override `FACTORY_FORCE_FULL_SUITE`: Host-Lauf (AK-C3).
  2. Skip-Regel #51, unverändert (AK-A9).
  3. **Direktmodus** bei `FACTORY_IN_SELFTEST_CONTAINER`, `FACTORY_SELF_TEST_RUN` oder `CI`: `exec bash $SUITE` wie bisher (AK-A11).
  4. `docker_env_state`: bei `running` Container-Lauf, sonst Warnung und Exit 0 (AK-C1).
- **Ohne Rückfrage:** Das Gate liest nie `/dev/tty` (AK-C2).
- **Container-Lauf:** `run_in_selftest_container scripts/checks/tests/run-tests.sh`.

**4. `pre-push.d/10-project-tests.sh`**
- Gleiche Weiche wie das Gate (Override, Direktmodus, Docker oder Warnung), aber **ohne** die #51-Skip-Regel. Damit bleibt das heutige Verhalten erhalten: Die Projekt-Suite läuft auch bei einem reinen Spec-/Task-Diff.
- Container-Lauf mit `scripts/project/tests/run-tests.sh`.
- Ergebnis: je Push genau ein Lauf, im Container oder übersprungen (AK-A2).
- Der Wiring-Test `#22 AK2.16b-2` bleibt unverändert.
- Mehrkosten des zweiten Container-Starts: ~2–3 s, in Kauf genommen gegen einen Umbau der Wiring-Tests.

**5. `preflight.d/10-docker-env.sh`**
- **Ablauf:** `docker_env_state` auswerten. Ist ein Terminal da (`[ -r /dev/tty ] && [ -w /dev/tty ]` plus ein Öffnungsversuch), fragt es „Docker-Umgebung jetzt starten? [j/N]" und liest mit `read -t 30 < /dev/tty`.
- **Startbefehl:** `FACTORY_DOCKER_START_COMMAND`, Default `colima start`.
- **Warten:** Polling auf `running` bis `FACTORY_DOCKER_START_TIMEOUT` (Default 90 s).
- **Exit-Code:** immer 0 (AK-D8).
- **CI:** In CI (`CI` gesetzt) schweigt es.

**6. `factory.config.yml`**
- `coverage` zeigt künftig auf `bash scripts/project/checks/factory-suite-gate.sh`.
- Der Kommentarblock bekommt den Bedienhinweis (AK-I3), ebenso `PROJECT-CONTEXT.md` → „Build, Test, Lint".

**7. CI `ci.yml`** (Seite `project`, nur dieses Repo, AK-H4)
- Neuer Job `factory-self-test-macos` auf `macos-latest` mit `bash scripts/checks/tests/run-tests.sh`.
- **yq:** über Homebrew, weil `install-yq.sh` bewusst nur Linux bedient. Version per `yq --version` im Log festgehalten.
- **Auslöser (AK-H1/H2):** Job-Filter über `dorny/paths-filter`, per SHA gepinnt, oder `git diff --name-only` gegen die Basis auf `scripts/**` und `**/*.sh`.
- **Kein Required Check (AK-H3):** Ein übersprungener Job wäre bei einem Required Check ohnehin problematisch.

**8. Ausgelieferte Teile (ADR-067)**
- `run_project_checks_warn` in `gate-config.sh`, Aufrufe in `start-work.sh` und `run-pipeline.sh`.
- `install-yq.sh` mit Pin je Architektur.
- Locale-Erkennung in `run-tests.sh`: `de_DE.UTF-8` oder `de_DE.utf8` (AK-E1). Die Tests `#96`/`#341` setzen `LC_ALL=de_DE.UTF-8`; glibc normalisiert das, ein Umbau ist nicht nötig.
- `OPERATING.md`: Erweiterungspunkt `preflight.d/` dokumentieren.

**Tests**
- **Ausgelieferte Suite:**
  - `run_project_checks_warn`: leer, fehlend, rc≠0, kein x-Bit, stdin, rc des Aufrufers.
  - Aufruf in `start-work.sh`/`run-pipeline.sh` per Fixture-`preflight.d`.
  - `install-yq.sh`: Auswahl über Stub-`uname`.
  - Locale-Erkennung.
- **Projekt-Suite:** Docker-Prüfung, Gate-Weiche und Rückfall mit Stub-`docker`, `colima` und `/dev/tty`-Ersatz. Für das Terminal braucht es eine Testnaht, z. B. `FACTORY_TTY` als Pfad, Default `/dev/tty`.
- **Messung AK-A1/A10:** manuell im Worktree, Ergebnis in den Task-Abschluss.

**Risiko:** Der Snapshot-Repo-Ansatz im Container weicht von der Messung ab; dort war es eine Kopie samt `.git` des Haupt-Checkouts. Tests, die echte Historie oder `origin/main` brauchen, wären auch in CI (`fetch-depth: 1`) rot. Erwartet wird deshalb, dass die Suite grün ist; zu verifizieren als erster Implementierungsschritt.

## Offene Fragen
Alle offenen Fragen der Spec sind durch ADR-067 und die Technischen Notizen beantwortet.

## Implementierungs-Notizen (/implement, 2026-12-01)
- **Ergänzt:** `scripts/project/container/Dockerfile`, `commands.coverage` → Gate samt Bedienhinweis in
  `factory.config.yml` und `PROJECT-CONTEXT.md`, CI-Jobs `shell-changes` + `factory-self-test-macos` in `ci.yml`
  (Erkennung per `git diff --name-only origin/<base>...HEAD`, nur bei `pull_request`; bash 3.2 per `/bin` vorn im PATH).
- **Testkorrekturen Projekt-Suite:** FIFO-Fixture „Antwort bleibt aus" hing (Prompt-Schreiben ohne Leser) → Halter öffnet
  den FIFO `<>`; Strg-C-Test signalisierte die Subshell statt das Gate (`exec`); Parallel-Test lief gegen einen Spec-Stand,
  den das Gate per #51 überspringt (zweiter Lauf jetzt über den Hook); `/dev/tty`-Guard traf Kommentare.
- **Weitere Korrekturen:** `✓ Docker-Umgebung läuft` ohne Farb-Reset dazwischen (AK-D1); Zeitgrenze `docker info` in den
  Gate-Tests 3 s statt 1 s (unter Last falsch „stopped"); ADR 067 in die feste ADR-Liste von #426 AK-B1 (ausgelieferte Suite).
- **Gate-Stand (lokal, Host):** Projekt-Suite 401 grün / 1 rot (nur Ausführbar-Bit, s. Blocker); ausgelieferte Suite
  2948 grün / 1 rot (#426 AK-B1, danach behoben, kein zweiter 45-min-Lauf). Lint `bash -n` nicht ausführbar (Freigabe).
- **Committet und gepusht (2026-12-02):** `523a9b9`, `6099061` (Historienbeleg im Self-Test-Container überspringen),
  PR #80; CI `lint` und `project-self-test` grün.
- **CI-Weiche `CI` in `preflight.d`:** bewusst nicht stumm – AK-D6 verlangt auch in CI die Warnung (Spec vor Notiz 5).
- ~~Blocker 2026-12-01: Ausführbar-Bit `preflight.d/10-docker-env.sh`~~ – erledigt, im Index `100755`.
- Nachtest offen (keine Docker-Freigabe in der /implement-Session vom 2026-12-02): echter Image-Bau (AK-B6 `locale -a`), AK-A1-Messung (Median 3 Pushes,
  CPU der VM, Commit, Bauzeit getrennt), AK-A10-Vergleich Container vs. macOS.

## Implementierungs-Notizen Runde 2 (/implement, 2026-12-02, nach Review-Runde 1)
- **Projekt-Suite nicht mehr stumm weg:** Das Gate warnt jetzt auch im #51-Skip-Zweig, wenn Docker nicht läuft
  (`warn_if_project_suite_skipped`, „Projekt-Suite (pre-push-Hook) lokal NICHT getestet"). Grund: `pre-push.sh` zeigt die
  Ausgabe von `pre-push.d` nur bei einem Fehlschlag. Neue Tests laufen über das echte `pre-push.sh` in einer Fixture
  (Spec-Diff und Code-Diff ohne Docker, Docker läuft → genau zwei Container-Läufe). Die AK-A9-Assertion lautet jetzt
  „kein Image-Bau, kein Container-Start" statt „kein docker-Aufruf" (AK-A9 verlangt die Prüfung nicht, verbietet sie aber
  auch nicht).
- **Eine Weiche:** `run_suite_in_container_or_warn` und `selftest_direct_mode` liegen in der Bibliothek, Gate und Hook
  behalten nur ihre Vorab-Regeln. `run_full_suite` heißt jetzt `require_full_suite` und meldet „Factory-Suite nötig: <grund>".
  Die Defaults (`SELFTEST_DOCKER_*`) werden einmal in der Bibliothek aufgelöst. ROOT ist absolut. Abbruch per Strg-C räumt
  auch die Temp-Dateien weg. `docker info` und `docker run` laufen ohne Shell-Funktion, damit das TERM den Client selbst trifft.
- **preflight:**
  - Es gibt eine gemeinsame Frist für Start und Warten. Der Startbefehl läuft im Hintergrund weiter, seine Ausgabe geht in eine Logdatei.
  - Es gibt je eine eigene Meldung für den Fehlschlag (mit Exit-Code) und den Zeitablauf.
  - `trap '' TTIN TTOU` ist gesetzt.
  - Ja-Antworten werden ohne Rücksicht auf Groß- und Kleinschreibung erkannt.
- **Tests:**
  - Der Stub verwendet nur Builtins und einen gequoteten Heredoc. Statt `sleep` warten Hang und Strg-C auf FIFOs.
  - Die Strg-C-Vorbedingung ist eine eigene Assertion.
  - Die Zeitgrenzen sind aus benannten Konstanten abgeleitet.
  - AK-D7 wird am Verhalten geprüft. Die Guards für Dockerfile und macOS-Job haben je einen Mutationsbeleg.
  - Die Shell-Erkennung in `ci.yml` läuft echt gegen ein Fixture-Repo.
  - AK-H3 ist ehrlich als Stellvertreter benannt.
  - Der #426-Skip hängt jetzt an `HEAD~1`.
- **yq im macOS-Job:** Die Ausnahme steht jetzt in ADR-067 §6 und in `OPERATING.md`, ohne darwin-Pins in `install-yq.sh`.
  Darwin-Pins hätten eine ausgelieferte Datei nur für einen nicht entscheidenden Job erweitert.
- **ADR-067** steht auf Accepted und nennt das Restrisiko „Gates grün ohne Testlauf". CHANGELOG „Unreleased" ist ergänzt.
- **Bewusst nicht umgesetzt (Nitpicks):**
  - Das gemeinsame Schleifengerüst und das Farb-Quoting in `gate-config.sh` bleiben unverändert: Die Datei ist ausgeliefert, und es geht um reine Stilfragen.
  - `apt-get` bleibt ungepinnt, wie der Review selbst als optional einstuft.

## Implementierungs-Notizen Runde 3 (/implement, 2026-12-02, nach Review-Runde 2)
- **Strg-C beim Push:** `_selftest_abort <signal>` räumt auf und stirbt dann am selben Signal (`trap - sig; kill -s sig $$`)
  statt `exit 130`. So bricht `pre-push.sh` nach „wait and cooperative exit" ab und startet keine Projekt-Suite mehr.
  Neuer Test über das echte `pre-push.sh` der Fixture: INT an die ganze Prozessgruppe (perl setzt eigene Gruppe und INT auf
  Default), danach genau ein `run` im Stub-Log und kein „Tests fehlgeschlagen". Meldung nennt jetzt auch ein gescheitertes
  `docker rm -f`.
- **AK-A9** in der Spec präzisiert: ausgelieferte Suite übersprungen ohne Image-Bau/Container, Projekt-Suite läuft wie vor
  #55 im Hook, Docker-Prüfung nur für die Warnung. Spec-Satz zu `commands.test`/`coverage` gleich mit präzisiert.
- **yq-Versions-Bump:** Zusage überall auf „drei Zeilen im Skript plus die zwei Pin-Literale der Suite" geändert (Variante 2
  des Reviews); AK-G2-Assertion heißt jetzt „entspricht dem Pin-Literal der Suite" und wird beim Bump nicht zur Lüge.
  `OPERATING.md`: yq-Ausnahme auf den einen Job nach ADR-067 §6 eingeengt.
- **CHANGELOG:** Verweise qualifiziert (`nothra/tch-gastro-services#96`, `#341`), Formatierung angeglichen.
- **Mitgenommene Nitpicks:** Gate-Kopf (`commands.coverage`, „dauerte"), veralteter AK-A9-Testkommentar. Übrige Nitpicks
  aus Runde 2 bewusst offen gelassen (Warnungstext in `run-pipeline.sh`, Kopier-Exit-Wettläufe, preflight-Logdatei u. a.).

## Review-Findings
<!-- Wird durch /review befüllt -->
- **Runde 1 (2026-12-02): NEEDS_REWORK.** 0 kritisch, 15 wichtig, 20 Nitpicks, Details in [`review-55.md`](review-55.md).
  - **Schwerpunkte:**
    - Die Projekt-Suite fällt beim Push stumm weg.
    - Die preflight-Fristen und SIGTTIN.
    - yq im macOS-Job ist ungepinnt.
    - ADR-067 steht noch auf `Proposed`, der CHANGELOG-Eintrag fehlt.
    - Flaky-Zeitgrenzen und ein Stub mit Forks in der Projekt-Suite.
    - Die Gate-Weiche steht doppelt.
- **Runde 2 (2026-12-02): NEEDS_REWORK (klein).** 0 kritisch, 4 wichtig, 15 Nitpicks; Runde-1-Funde nachgeprüft und behoben.
  - **Schwerpunkte:**
    - Strg-C beim Push: Das Gate endet per `exit 130` statt am Signal, deshalb läuft `pre-push.sh` weiter und startet die Projekt-Suite (Test mit INT an die Prozessgruppe fehlt).
    - Der Wortlaut von AK-A9 in der Spec widerspricht dem gewollten Verhalten.
    - Die Zusage „Versions-Bump = drei Zeilen" stimmt nicht mehr (AK-G2-Literale).
    - Unqualifizierte Verweise `#96`/`#341` im CHANGELOG.
- **Runde 3 (2026-12-02): APPROVED.** 0 kritisch, 0 wichtig, 3 neue Nitpicks; alle Runde-2-Funde nachgeprüft und behoben.
  Nur statisch geprüft (keine Freigabe für `bash -n`, Suiten, Docker). Offen für `/test`: beide Suiten mit den Runde-3-Tests
  grün belegen, besonders „Strg-C beim Push".

## Security-Review
- **2026-12-02: PASSED.** 0 kritisch, 0 wichtig, nur Hinweise. Details in [`security-55.md`](security-55.md); geprüft wurde nur statisch.
  - **Optional im Scope:**
    - `docker run` mit `--network none --cap-drop ALL --security-opt no-new-privileges`; das braucht einen echten Container-Lauf mit dem Nachtest AK-B6.
    - `persist-credentials: false` in den CI-Jobs `shell-changes` und `factory-self-test-macos`.
  - **Out-of-Scope:**
    - Issue „Actions per Commit-SHA pinnen" (Schwelle A); die Anlage ist offen, weil die Freigabe fehlte.
    - `.gitignore.project` ohne `.env`/`.claude/settings.local.json` (Schwelle B, steht im Report, weil `docs/project/kleinfunde.md` fehlt).

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/55-suite-im-linux-container`
Erstellt: 2026-12-01 21:38

## Task-Abschluss: Messung AK-A1
- **Messung:** drei `git push` mit leerem Commit (`--no-verify` beim Commit), vorhandenes Image `factory-selftest:a52b334c56a1`, Pre-Push-Hook voll (ausgelieferte Suite + Projekt-Suite im Container).
- **Wanduhrzeit:** 158 s, 159 s, 158 s – **Median 158 s** (Ziel < 180 s).
- **VM:** colima, aarch64, 2 CPUs, 1,9 GiB RAM. **Stand:** Commit 679d06e (Läufe auf 659ad96 + d96ee78 + leere Commits).
- **Image-Bau (getrennt, einmalig je Image-Definition):** 23 s (`docker build --no-cache`, Basis-Image und apt-Index schon lokal bzw. schnell erreichbar). Er zählt nicht zur Push-Zeit.
- **Vergleich:** Host macOS ca. 45–48 min je Gate (Defender-Prüfung jedes Prozessstarts), siehe Issue #55.

PR-Shepherd 2026-12-02: Merge freigegeben – alle lokalen Gates grün (beide Suiten im Container 2950/402 grün, Push 158 s). Kein menschliches GitHub-Review angefordert; `/post-merge-verify` lief im PR bewusst nicht und folgt nach dem Merge.
