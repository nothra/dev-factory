# Spec: Konsumenten-Teilmenge der Self-Test-Suite (#110)

## Kontext

Folge-Task B aus [Factory-ADR-068](../factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md) §5/§7. Beim
Konsumenten sind die Factory-Dateien hash-gleich zum Release; das erzwingt `factory-integrity`. Die volle Self-Test-Suite
prüft dort denselben Code ein zweites Mal. Fehler im Factory-Testcode blockieren dabei Konsumenten-Merges, z. B. #61.
Künftig läuft beim Konsumenten nur noch eine Teilmenge. Sie enthält die Prüfungen, die dort anders ausgehen können. Die
volle Suite bleibt im Factory-Repo, und ein Release entsteht nur von einem Commit, auf dem sie grün war.

## Entscheidungen des Maintainers (2026-12-13)

- **E1 · Name bleibt `factory-self-test`.** Der Job im ausgelieferten `factory-ci.yml` wählt den Umfang selbst: ohne
  `factory.lock` (Factory-Repo) die volle Suite, mit `factory.lock` (Konsument) die Teilmenge. Die Konsumenten müssen
  ihr Ruleset nicht migrieren. ADR-029 bekommt einen Nachtrag zum Umfang.
- **E2 · Schnitt = vorhandene Tests verschieben + neue Smoke-Tests.** Die vorhandenen Abschnitte zu Config-Schichtung,
  `commands.*`, `pre-*.d` und Hook-Installation ziehen aus `run-tests.sh` in die Teilmengen-Datei um. Dazu kommen neue
  Smoke-Tests gegen die echte Config und die Runner-Versionen.
- **E3 · Echte Config.** Die Smoke-Tests lesen `factory.defaults.yml` und `factory.config.yml` des Repos, in dem sie
  laufen. Projekteigene Dateien wie `ci.yml`, `release.yml` oder `OWNERSHIP.md` lesen sie nicht. Das entspricht der
  bestehenden Ausnahme im Neutralitäts-Guard (#28 AK6) und hält ADR-064 D6 ein.
- **E4 · Release wartet mit Timeout.** `release.yml` wartet auf den Check-Run `factory-self-test` des Tag-Commits:
  grün → Release, rot oder Zeit abgelaufen → kein Release.

## Scope

**Inbegriffen:**
- neue Teilmengen-Datei `scripts/checks/tests/consumer-subset-tests.sh`, eine Testgruppe nach ADR-066: allein startbar,
  in der vollen Suite als Gruppe mitgestartet
- Umzug dieser Abschnitte aus `scripts/checks/tests/run-tests.sh` in die Teilmengen-Datei:
  1. `Stufe-2.5: Factory-Config Phase 1b – run-pipeline liest die Config` (Config-Schichtung mit `factory.defaults.yml`)
  2. `nothra/tch-gastro-services#431 AK-H3/H4/F-6: run-pipeline.sh liest die Gate-Kommandos aus der Config`
  3. `nothra/tch-gastro-services#431 T1a-2 · Gruppe G: Erweiterungspunkte in den Git-Gates` (`pre-commit.d`/`pre-push.d`)
  4. `nothra/tch-gastro-services#431 T1a-2 · Gruppe H: Gate-Kommandos aus der Konfiguration` (`commands.*`)
  5. `nothra/tch-gastro-services#431 /test-Ergänzungen: Fail-closed bei unlesbarer Config, Fail-open beim Install-Schritt`
  6. die Teile `nothra/tch-gastro-services#262 install-hooks.sh (idempotente Hook-Installation)` und `nothra/tch-gastro-services#262 commit-msg-Hook end-to-end` (beide hängen am
     Git des Runners und teilen den Helfer `ih_repo`); der Flag-Guard `commit-msg-check.sh` bleibt in der Suite
  7. `Hook-Umgebung: GIT_DIR & Co. schlagen nicht in Wegwerf-Repos durch` (Factory-Issue #6)
- neue Smoke-Tests in der Teilmengen-Datei:
  - **Runner-Versionen:** bash ≥ 3.2 (Mindestversion der Factory-Skripte), `git worktree` ist verfügbar, `yq --version`
    entspricht der in `scripts/install-yq.sh` gepinnten Version
  - **Echte Config:** die Schichtung `factory.defaults.yml` × `factory.config.yml` des laufenden Repos lädt über
    `scripts/lib/gate-config.sh`. Jeder in der echten Config gesetzte `commands.*`-Wert ist genau der Wert, den die Gates
    auflösen. Die Kommandos selbst führt der Test nicht aus.
- Drift-Guard in der vollen Suite: Er legt die Abschnittsliste der Teilmengen-Datei fest. Er prüft auch, dass keiner der
  Abschnitte zusätzlich in `run-tests.sh` steht und dass die volle Suite die Datei als Gruppe startet.
- Auswahl-Skript `scripts/checks/factory-self-test.sh`: ohne `factory.lock` → volle Suite, mit `factory.lock` → Teilmenge.
  Der Job `factory-self-test` in `factory-ci.yml` ruft es auf.
- Release-Bedingung: neuer Modus in `scripts/factory-release-check.sh`, der auf den Check-Run `factory-self-test` des
  Tag-Commits wartet. `release.yml` ruft ihn vor dem Manifest auf und bekommt die Berechtigung `checks: read`.
- Doku: Nachtrag in ADR-068 (Entscheidungen der Folge-Task B), Nachtrag in ADR-029 (Umfang von `factory-self-test` beim
  Konsumenten, keine Ruleset-Migration). In `/setup-project` und `OPERATING.md` steht ausdrücklich, dass `commands.test`
  beim Konsumenten seine Produkt-Suite ist. Dazu kommen der Release-Ablauf in `OPERATING.md`, `CHANGELOG.md` und
  `OWNERSHIP.md`.

**Nicht inbegriffen:**
- Inhaltliche Änderung der umgezogenen Tests; sie ziehen unverändert um, nur die Abschnitts-Helfer werden mitgenommen
- Schema-Validierung der Config: Das bleibt Aufgabe von `config-validation` (ADR-041). Die Teilmenge prüft, wie die Gates
  die geschichtete Config **verwenden**, nicht ob sie gültig ist.
- `preflight.d` (ADR-067): nur warnend, kein Git-Gate; bleibt in der vollen Suite
- Ausführen von `commands.*` des Konsumenten in der Teilmenge (seine Produkt-Suite gehört in seinen Job `test`)
- Ruleset-Änderungen in Konsumenten-Repos

## Akzeptanzkriterien

- [ ] **AK1** GIVEN die Teilmengen-Datei `consumer-subset-tests.sh` WHEN sie allein gestartet wird THEN führt sie genau
  die sieben umgezogenen Abschnitte und die Smoke-Tests aus, gibt die Zusammenfassung aus und endet mit 0 nur ohne rote Assertion
- [ ] **AK2** GIVEN die volle Suite `run-tests.sh` WHEN sie läuft THEN startet sie die Teilmengen-Datei als Testgruppe
  (parallel, `FACTORY_SELF_TEST_SERIAL=1` seriell). Ihr Ergebnis zählt nach dem Gruppenvertrag (ADR-066 D3/D4) mit,
  und keiner der umgezogenen Abschnitte steht noch in `run-tests.sh`
- [ ] **AK3** GIVEN der Drift-Guard WHEN ein Abschnitt in der Teilmengen-Datei hinzukommt, fehlt oder zusätzlich in
  `run-tests.sh` steht THEN wird die volle Suite rot (Mutationsbeleg)
- [ ] **AK4** GIVEN die Smoke-Tests WHEN die echte `factory.config.yml` ein `commands.<k>` setzt THEN prüft die Teilmenge,
  dass die Gates genau diesen Wert auflösen. Ohne `factory.config.yml` gelten die Defaults, und die Prüfung bleibt grün.
- [ ] **AK5** GIVEN die Smoke-Tests beim Konsumenten (`factory.lock`) WHEN das installierte `yq` nicht die in `install-yq.sh`
  gepinnte Version hat THEN ist die Teilmenge rot und nennt Soll und Ist. In der vollen Suite des Factory-Repos ist es nur
  ein Hinweis, weil der macOS-Hinweis-Job yq nach Factory-ADR-067 §6 bewusst ungepinnt nimmt. Die bash-Version wird nur
  protokolliert: Unter bash < 3.2 scheitern die Factory-Skripte vorher. *(geschärft in Review-Runde 1)*
- [ ] **AK6** GIVEN `scripts/checks/factory-self-test.sh` WHEN im Repo-Wurzelverzeichnis kein `factory.lock` liegt THEN
  läuft die volle Suite; WHEN ein `factory.lock` liegt THEN läuft nur die Teilmenge. Der Exit-Code ist der des gewählten Laufs.
- [ ] **AK7** GIVEN `factory-ci.yml` WHEN der Job `factory-self-test` läuft THEN ruft er `scripts/checks/factory-self-test.sh`
  auf. Jobname und Trigger bleiben unverändert, damit die Required Checks im Ruleset unverändert gelten.
- [ ] **AK8** GIVEN ein Release-Tag WHEN der neueste Check-Run `factory-self-test` der App `github-actions` auf dem
  Tag-Commit `success` meldet THEN läuft der Release weiter
- [ ] **AK9** GIVEN ein Release-Tag WHEN dieser Check-Run noch läuft oder fehlt THEN fragt der Release-Check wiederholt nach
  (Default 60 Versuche × 30 s = 30 min; `FACTORY_RELEASE_WAIT_TRIES`, `FACTORY_RELEASE_WAIT_INTERVAL`). Meldet der Lauf `success`, geht es
  weiter; sonst endet der Check mit Exit 1, und es entsteht kein Release.
- [ ] **AK10** GIVEN ein Release-Tag WHEN der neueste Check-Run mit einer anderen Conclusion als `success` endet (z. B.
  `failure`, `cancelled`) THEN bricht der Release-Check sofort ab, ohne Release
- [ ] **AK11** GIVEN `release.yml` WHEN der Tag-Workflow läuft THEN ruft er die Wartestufe vor Manifest und Release auf
  und hat die Berechtigung `checks: read`
- [ ] **AK12** GIVEN `/setup-project` und `OPERATING.md` WHEN ein Konsument `commands.test` einrichtet THEN steht dort
  ausdrücklich, dass `commands.test` seine Produkt-Suite ist und nicht die Factory-Suite
- [ ] **AK13** GIVEN ADR-068 und ADR-029 WHEN die Task gemergt ist THEN dokumentieren Nachträge die Entscheidungen E1–E4,
  den Umfang von `factory-self-test` beim Konsumenten und dass keine Ruleset-Migration nötig ist
- [ ] **AK14** GIVEN die neuen Dateien WHEN der PR geprüft wird THEN hat jede eine Zeile in `OWNERSHIP.md` (Seite
  `factory`), und der Neutralitäts-Guard (#28 AK6) umfasst die Teilmengen-Datei

## Fehlerszenarien

- [ ] **F1** Die Teilmengen-Datei fehlt oder ist nicht lesbar: `factory-self-test.sh` endet fail-closed mit Exit ≠ 0 und
  fällt nicht auf „grün" zurück
- [ ] **F2** `yq` fehlt beim Konsumenten: Die Teilmenge ist rot (der Job installiert `yq` vorher über `install-yq.sh`),
  sie überspringt nicht still. In der vollen Suite des Factory-Repos bleibt es beim bisherigen `skip_yq` und einem Hinweis.
- [ ] **F3** `gh api` scheitert oder antwortet ungültig (Netz, Rechte, kein JSON): Der Release-Check versucht es bis zum
  Timeout weiter und endet dann mit Exit 1; ein Fehler gilt nie als grün
- [ ] **F4** Check-Runs gleichen Namens von einer anderen App als `github-actions` zählen nicht (Schutz gegen einen
  vorgetäuschten grünen Check)
- [ ] **F5** Mehrere Läufe auf dem Tag-Commit (Re-run): Es zählt der neueste. Ein roter Lauf nach einem grünen bricht
  ab, ein grüner Re-run nach einem roten Lauf gibt frei.
- [ ] **F6** Ungültige Werte (Versuche keine positive ganze Zahl, Intervall keine ganze Zahl ≥ 0): Exit 2, fail-closed;
  ein leerer Wert gilt wie nicht gesetzt (Default), wie bei `pr-check-wait.sh`
- [ ] **F7** (Security-Review) Tag-Commit liegt nicht auf `origin/main` oder enthält eine `factory.lock`: Exit 1 vor jeder
  Abfrage, kein Release; fehlt der Ref `origin/main`: Exit 2, fail-closed

## Offene Fragen

- [x] Mindestversion bash: **3.2** – die Factory-Skripte sind ausdrücklich bash-3.2-fest (macOS-Default, `bash-gotchas.md` §4); entschieden in `/architecture` (ADR-068 E-B2)
