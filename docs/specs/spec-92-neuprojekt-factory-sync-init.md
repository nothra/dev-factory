# Spec: Neues Projekt per `factory-sync.sh --init` aufsetzen (T2b-2)

> **Teil-Spec T2b-2** des Epics nothra/tch-gastro-services#424 (Klammer-Task nothra/tch-gastro-services#441).
> Kriterien-Quelle: spec-428 im Ursprungs-Repo, Abschnitt „Neues Projekt aufsetzen" (AK2.7a–d); Schnitt:
> spec-441 (T2b-1 = #91, **T2b-2 = dieses Issue #92**, T2b-3 = nothra/tch-gastro-services#441).
> Technische Grundlage: [ADR-063](../factory/adr/063-factory-eigenes-repo-vendored-manifest.md) D10, verfeinert im
> Nachtrag 2026-12-05 „Neuprojekt per `--init`" (E51–E59). Die AK-Nummern aus spec-428 bleiben erhalten und
> stehen hier **verfeinert und testbar** auf dem Ist-Stand `v0.9.0` + #91. Neu sind AK92.x.

## Kontext

Ein neues Projekt kommt heute nur über `scripts/init-factory.sh` zur Factory. Dieses Skript stammt aus der Zeit
vor `factory.lock`: es setzt voraus, dass die Factory-Dateien schon im Repo liegen (Kopie von Hand), fragt
Werte interaktiv ab und ersetzt Platzhalter per `sed -i ''` (nur BSD). Es schreibt kein `factory.lock`, prüft
keine Release-Hashes und liefert keine Anpassungsstellen. Ein so aufgesetztes Projekt ist kein Konsument im
Sinne von ADR-063/064: das Integritäts-Gate greift nicht, der Update-PR findet keine Version.

ADR-063 D10 legt fest: `init-factory.sh` geht in **`factory-sync.sh --init <version>`** auf – Dateien der Version
+ `factory.lock` + Vorlagen der Anpassungsstellen + Hooks, beschrieben in `docs/factory/NEW-PROJECT.md`,
zweifach nachgewiesen (offline Self-Test, einmal echt gegen ein Wegwerf-Repo).

## Begriffe

- **Ziel-Repo:** das Repo, in dem `--init` aufgerufen wird (aktuelles Arbeitsverzeichnis).
- **Aufrufende Kopie:** die Factory-Kopie, deren `scripts/factory-sync.sh` ausgeführt wird (laut
  `NEW-PROJECT.md` ein Klon des Tags der gewünschten Version).
- **Leer:** Das Ziel-Repo-Wurzelverzeichnis enthält außer `.git` **keinen** Eintrag – keine getrackte,
  ungetrackte oder ignorierte Datei, kein Verzeichnis, keinen Symlink (Entscheidung des Entwicklers 2026-12-05:
  „nur `.git`"). Ein GitHub-Repo mit README/LICENSE/.gitignore ist damit **nicht** leer.
- **Vorlagen:** die Dateien unter `templates/` der aufrufenden Kopie; je Vorlage ein Zielpfad, der in
  `scripts/checks/customization-points.txt` steht.

## Scope

**Inbegriffen:**
- Modus `factory-sync.sh --init <version>` (E51–E57): Vorbedingungen, Abholen wie `<version>`, Vorlagen
  einsetzen, zusammengesetzte Dateien, `factory.lock`, `install-hooks.sh`.
- `templates/` im Factory-Repo (Seite `project`, wird nicht ausgeliefert) mit den Vorlagen der Anpassungsstellen.
- `docs/factory/NEW-PROJECT.md` (Seite `factory`) als Anleitung.
- Entfernen von `scripts/init-factory.sh` samt Verweisen (OWNERSHIP, `git-workflow.md`, ADR-042-Nachtrag, Tests).
- `/setup-project` auf den Konsumenten-Stand bringen (Gate-Kommandos in `factory.config.yml`, nicht in
  `pre-commit.sh`/`pre-push.sh`; Vorlagen-Config aus `--init` ist der erwartete Ausgangszustand) – `.claude/**`,
  also **Patch-Workflow** (`tasks/patch-92.diff`, Anwendung durch den Menschen).
- Offline-Self-Test (AK2.7b) und der **einmalige echte Nachweis** (AK2.7c) mit Ergebnis im PR.
- `pre-commit.sh` lässt unveränderte übernommene Dateien aus den Inhalts-Checks aus (E59, AK92.14) – gefunden vom
  Offline-Nachweis: sonst blockiert schon der erste Commit eines neuen Projekts an Mustern in der Factory-Doku.
- ADR-063 Nachtrag (E51–E59), ADR-042 Nachtrag (Aufrufer von `install-hooks.sh`).

**Nicht inbegriffen:**
- Einbinden der Factory in ein **bestehendes, nicht leeres** Projekt. Dafür bleibt der vorhandene Weg
  `factory-sync.sh <version> [--adopt]` (ohne Vorlagen und Hooks); ein bequemer Retrofit-Weg wäre ein eigenes Issue.
- Interaktive Abfrage von Projektwerten in `--init` – das macht danach `/setup-project`.
- Anlegen des GitHub-Repos, Secrets (`FACTORY_SYNC_TOKEN`), Ruleset `protect-main` – menschliche Schritte, in
  `NEW-PROJECT.md` beschrieben, nicht automatisiert.
- Release v0.10.0 und die Einbindung im Ursprungs-Projekt (nothra/tch-gastro-services#441).

## Akzeptanzkriterien

### Aufsetzen (`--init`)

- [ ] **AK2.7a** GIVEN ein leeres Git-Repo (nur `.git`) und eine aufrufende Kopie WHEN man im Ziel-Repo
  `bash <kopie>/scripts/factory-sync.sh --init <version>` nach `docs/factory/NEW-PROJECT.md` ausführt THEN enthält
  das Ziel-Repo genau: (1) jede Datei des Release-Manifests mit dem Manifest-Hash, (2) `factory.lock` als Byte-Kopie
  des Manifests, (3) je Vorlage aus `templates/` die Datei am Zielpfad, (4) `.claude/settings.json` und `.gitignore`
  als Zusammensetzung der Fragmente (`--compose --check` grün), (5) installierte Hooks laut `install-hooks.sh` – und
  **keine weitere Datei**; Exit 0, nichts committet.
- [ ] **AK92.1** GIVEN die Vorlagen WHEN der Self-Test sie prüft THEN liegt je Eintrag der Anpassungsstellen-Liste,
  den ein neues Projekt braucht (`CLAUDE.md`, `factory.config.yml`, `docs/factory/PROJECT-CONTEXT.md`, `README.md`,
  `.claude/settings.project.json`, `.gitignore.project`, `.github/workflows/ci.yml`), genau eine Vorlage vor; jede
  Vorlage hat einen Zielpfad aus `customization-points.txt` (Drift-Guard in beide Richtungen, `CHANGELOG.md` und
  `.github/workflows/release.yml` ausdrücklich ohne Vorlage).
- [ ] **AK92.2** GIVEN die Vorlagen WHEN der Self-Test sie durchsucht THEN enthalten sie keinen Begriff aus der
  Konventionsliste in `PROJECT-CONTEXT.md` („Erlaubte Stellen für Herkunftsbegriffe") und keinen Bezug auf dieses
  Repo als Projekt (`dev-factory` nur als Quell-Repo-Angabe); Platzhalter stehen einheitlich als `{{NAME}}`.
- [ ] **AK92.3** GIVEN die Vorlage `factory.config.yml` WHEN `config-validation-check.sh` im initialisierten Repo
  läuft THEN ist sie gültig, und ihre `commands.*` laufen in einem Repo ohne Anwendungscode grün (lint/test/typecheck/
  coverage gesetzt, als „anzupassen" kommentiert).
- [ ] **AK92.4** GIVEN `--init` WHEN es das Quell-Repo bestimmt THEN liest es `upstream.repo` aus der Config der
  **aufrufenden Kopie** (Ziel-Repo hat noch keine), mit derselben Slug-Prüfung wie der Abhol-Modus; das geschriebene
  `factory.lock` nennt dieses Repo.
- [ ] **AK92.5** GIVEN die Vorlagen WHEN `--init` sie einsetzt THEN stammen sie aus `templates/` der aufrufenden Kopie
  (nicht aus dem Tag-Klon) – Entscheidung des Entwicklers 2026-12-05, Begründung ADR-063 E53.

### Selbst-Test offline

- [ ] **AK2.7b** GIVEN ein per `--init` aufgesetztes Temp-Repo gegen ein **Fixture-Release** (`FACTORY_RELEASE_BASE_URL`,
  `FACTORY_UPSTREAM_GIT_URL` auf `file://`, kein Netz) mit lokalem Bare-Remote als `origin` und einem `gh`-Stub auf
  `PATH` WHEN der erste Commit auf `main` gepusht ist und `start-work.sh <id> <slug>`, `pre-commit.sh`, `pre-push.sh`
  und `factory-integrity-check.sh` darin laufen THEN enden alle mit Exit 0 (Projekt-Suite, da sie `templates/` dieses
  Repos liest – ADR-064 D6).

### Abbruch ohne Änderung

- [ ] **AK2.7d** GIVEN `--init` im Ziel-Repo WHEN eine Vorbedingung verletzt ist – (a) `factory.lock` vorhanden,
  (b) Ziel-Repo nicht leer (z. B. nur `README.md`, nur eine ignorierte Datei, nur ein leeres Verzeichnis),
  (c) Arbeitsverzeichnis ist kein Git-Repo-Wurzelverzeichnis, (d) Ziel-Repo ist die aufrufende Kopie selbst –
  THEN endet es mit Exit 1, nennt den Grund (bei (b) die gefundenen Einträge) und hat **nichts** geschrieben
  (Verzeichnisinhalt inkl. `.git/hooks` vor/nach identisch); die Prüfung läuft vor jedem Netzzugriff.
- [ ] **AK92.6** GIVEN `--init` WHEN Manifest, Tag-Klon oder Hash-Prüfung scheitert oder der Lauf während der
  Übernahme abbricht (SIGINT/SIGTERM, Schreibfehler) THEN bleibt das Ziel-Repo leer (Rückbau wie im Abhol-Modus) und
  der Exit-Code ist ≠ 0.
- [ ] **AK92.7** GIVEN `--init` WHEN es mit `--adopt`, `--compose`, `--check`, ohne Version, mit mehr als einer
  Version oder mit einer Version außerhalb `vX.Y.Z` aufgerufen wird THEN Exit 1 mit Verwendungshinweis, nichts
  geschrieben.
- [ ] **AK92.8** GIVEN die Dateien sind übernommen WHEN `install-hooks.sh` fail-closed abbricht (z. B. gesetztes
  `core.hooksPath`) THEN endet `--init` mit Exit ≠ 0 und dem Hinweis „Bootstrap unvollständig – keine Git-Hooks" samt
  Befehl zum Nachziehen; die übernommenen Dateien bleiben (wie bisher `init-factory.sh`, ADR-042).

### Echter Nachweis

- [ ] **AK2.7c** GIVEN die ausdrückliche Freigabe des Entwicklers im Chat WHEN einmal ein **privates** Wegwerf-Repo
  auf GitHub angelegt und nach `NEW-PROJECT.md` mit der aufrufenden Kopie dieses Branches gegen die **echte** Version
  `v0.9.0` aus `nothra/dev-factory` aufgesetzt wird THEN steht im PR-Body ein Abschnitt „Echter Nachweis" mit
  Version, Befehlen in Reihenfolge und Ergebnis je Schritt (grün/rot), und das Wegwerf-Repo ist danach gelöscht
  (Beleg: `gh repo view` schlägt fehl). **Manueller Schritt in der Session nach Phase 2, vor dem Merge** – die
  Pipeline hakt diese Checkbox nicht ab.

### Anleitung, Aufräumen, Doku

- [ ] **AK92.9** GIVEN `docs/factory/NEW-PROJECT.md` WHEN man sie liest THEN beschreibt sie in Reihenfolge:
  Voraussetzungen (Werkzeuge, leeres Repo ohne README/LICENSE/.gitignore anlegen), Klon des Tags, `--init`, erster
  Commit + Push, `/setup-project`, menschliche Schritte (Secret `FACTORY_SYNC_TOKEN` im Environment `factory-update`,
  Ruleset `protect-main` mit Required Checks), erste Task per `start-work.sh`; und verweist für bestehende Projekte auf
  `factory-sync.sh <version> [--adopt]`. Ein Self-Test prüft, dass jeder darin genannte Befehl bzw. Skriptpfad existiert.
- [ ] **AK92.10** GIVEN das Repo WHEN der Self-Test läuft THEN existiert `scripts/init-factory.sh` nicht mehr, keine
  ausgelieferte Datei verweist darauf außer als historische Erwähnung in ADRs, `git-workflow.md` nennt `--init` als
  Aufrufer von `install-hooks.sh`, und die bisherigen nothra/tch-gastro-services#262-Fälle prüfen dasselbe Verhalten (Delegation an
  `install-hooks.sh`, fail-closed → Exit ≠ 0) jetzt an `--init`.
- [ ] **AK92.11** GIVEN `OWNERSHIP.md` WHEN `ownership-check.sh` läuft THEN stehen `templates/**` auf Seite `project`
  und `docs/factory/NEW-PROJECT.md` auf Seite `factory`; die Zeile `scripts/init-factory.sh` ist entfernt.
- [ ] **AK92.12** GIVEN `/setup-project` WHEN es in einem per `--init` aufgesetzten Repo läuft THEN leitet es die
  Gate-Kommandos in `factory.config.yml` → `commands.*` an (keine Anweisung mehr, `pre-commit.sh`/`pre-push.sh` zu
  ändern), behandelt die Vorlagen-Config als erwarteten Ausgangszustand (ersetzt Platzhalter, statt „bestehende Config"
  abzulehnen) und befüllt die `{{…}}`-Platzhalter in `PROJECT-CONTEXT.md`, `CLAUDE.md`, `README.md`. Lieferung als
  `tasks/patch-92.diff`, vom Menschen angewendet; ein Self-Test prüft den Skill-Text nach dem Anwenden.
- [ ] **AK92.13** GIVEN ADR-063 WHEN `/architecture` gelaufen ist THEN steht der Nachtrag „Neuprojekt per `--init`"
  (E51–E59) mit Datum und Bezug zu D10, ADR-042 hat einen Nachtrag zum neuen Aufrufer.
- [x] **AK92.14** (E59) GIVEN ein per `--init` aufgesetztes Repo, dessen übernommene Dateien Debug-/Credential-Muster
  enthalten, WHEN der erste Commit die ganze Factory staged THEN besteht `pre-commit.sh`; eine übernommene Datei wird
  wieder gescannt, sobald Index-Blob, Arbeitsbaum-Blob und der Hash aus dem **gestagten** `factory.lock` nicht
  übereinstimmen (auch bei Nicht-ASCII-Pfad, `assume-unchanged` oder nur im Arbeitsbaum nachgezogenem Lock); ohne
  gestagtes `factory.lock` und bei jedem Fehler wird alles gescannt; Projektdateien werden immer gescannt
  (ausgelieferte Suite, `factory-lock-92-tests.sh`).
- [x] **AK92.15** (E59, Security-Review #92) GIVEN ein gestagtes `factory.lock`, das einen Pfad in einem Projektbereich oder
  an einer Anpassungsstelle nennt (von Hand samt Hash ergänzt) WHEN `pre-commit.sh` läuft THEN gibt es keine Ausnahme: Warnung
  „geschützte Pfade" und voller Scan (ein Credential in `tasks/…` oder `CLAUDE.md` blockiert); greift die Ausnahme, nennt das
  Gate die Anzahl der ausgenommenen Dateien und warnt, wenn das gestagte Lock gegenüber `HEAD` neu oder geändert ist
  (ausgelieferte Suite, `factory-lock-92-tests.sh`, Negativtests + Gegenprobe nach dem ersten Commit).

## Fehlerszenarien

- [ ] **FS92.1** Kein Netz / Tag ohne Release / Manifest ungültig → Exit 1, „nicht eingebunden", Ziel-Repo leer (AK92.6).
- [ ] **FS92.2** Manifest liefert eine Anpassungsstelle oder einen Projektbereich-Pfad → abgelehnt wie im Abhol-Modus,
  Ziel-Repo leer.
- [ ] **FS92.3** `templates/` fehlt in der aufrufenden Kopie oder eine Vorlage zielt auf einen Pfad, den auch das Manifest
  liefert oder der nicht in `customization-points.txt` steht → Exit 1 vor jedem Schreiben (fail-closed).
- [ ] **FS92.4** Werkzeug fehlt (`jq`, `git`, `curl`, `yq`, Hash-Werkzeug) → Exit 1, nichts geschrieben.
- [ ] **FS92.5** Ziel-Repo enthält einen Symlink oder ein Verzeichnis statt einer Datei → zählt als „nicht leer" (AK2.7d b).

## Offene Fragen

- [x] **Q1 · Vorlagen-Quelle** → aufrufende Kopie (Entwickler 2026-12-05; AK92.5, E53).
- [x] **Q2 · Was ist „leer"?** → nur `.git` (Entwickler 2026-12-05). `--init` in ein nicht leeres Repo bleibt
  ausgeschlossen (AK2.7d); Retrofit bestehender Projekte nicht in #92.
- [x] **Q3 · Wegwerf-Repo** (spec-428 Q5) → **privat**, Anlage und Löschung nur nach ausdrücklicher Freigabe im Chat;
  zum Löschen braucht `gh` den Scope `delete_repo` (`gh auth refresh -s delete_repo`, Schritt des Entwicklers).
- [x] **Q4 · `/setup-project`** → in #92 korrigieren, Patch-Workflow (AK92.12).

## Zuordnung

| Quelle | Hier |
|---|---|
| spec-428 AK2.7a | AK2.7a, AK92.1–92.5 |
| spec-428 AK2.7b | AK2.7b |
| spec-428 AK2.7c | AK2.7c |
| spec-428 AK2.7d | AK2.7d, AK92.6–92.8 |
| ADR-063 D10 | AK92.9–92.11, AK92.13 |
| Q4 | AK92.12 |
| ADR-063 E59 (aus dem Offline-Nachweis) | AK92.14 |
| Security-Review #92 (E59-Ausnahme) | AK92.15 |
