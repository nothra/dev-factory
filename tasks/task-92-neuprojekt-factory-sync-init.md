# Task 92: neuprojekt-factory-sync-init

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
`scripts/init-factory.sh` geht in `factory-sync.sh --init <version>` auf (ADR-063 D10, Nachtrag E51–E58): ein leeres
Git-Repo (nur `.git`) bekommt die Dateien einer Version, `factory.lock`, die Vorlagen der Anpassungsstellen aus
`templates/` der aufrufenden Kopie und die Hooks. Dazu `docs/factory/NEW-PROJECT.md`, Offline-Self-Test, `/setup-project`
auf Konsumenten-Stand (Patch-Workflow) und einmal der echte Nachweis gegen `v0.9.0` mit privatem Wegwerf-Repo.
Spec: `docs/specs/spec-92-neuprojekt-factory-sync-init.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] AK2.7a `--init` in leerem Repo: Manifest-Dateien, `factory.lock`, Vorlagen, zusammengesetzte Dateien, Hooks – sonst nichts
- [x] AK92.1 Vorlagen ↔ Anpassungsstellen deckungsgleich (Drift-Guard beide Richtungen)
- [x] AK92.2 Vorlagen ohne Herkunftsbegriffe, Platzhalter `{{NAME}}`
- [x] AK92.3 Vorlagen-`factory.config.yml` gültig, `commands.*` grün ohne Anwendungscode
- [x] AK92.4 Quell-Repo aus der Config der aufrufenden Kopie
- [x] AK92.5 Vorlagen aus `templates/` der aufrufenden Kopie
- [x] AK2.7b Offline-Self-Test: `start-work.sh`, `pre-commit.sh`, `pre-push.sh`, `factory-integrity-check.sh` grün
- [x] AK2.7d Abbruch ohne Änderung (Lock vorhanden, nicht leer, kein Repo-Wurzelverzeichnis, aufrufende Kopie selbst)
- [x] AK92.6 Fehler/Abbruch während Abholen oder Übernahme → Ziel-Repo bleibt leer
- [x] AK92.7 ungültige Argument-Kombinationen → Exit 1, nichts geschrieben
- [x] AK92.8 `install-hooks.sh` scheitert → Exit ≠ 0 + Banner, Dateien bleiben
- [x] AK2.7c Echter Nachweis (manuell nach Phase 2, Freigabe im Chat, privates Wegwerf-Repo, danach gelöscht) – Ergebnis im PR-Body
- [x] AK92.9 `docs/factory/NEW-PROJECT.md` vollständig, genannte Befehle existieren
- [x] AK92.10 `init-factory.sh` entfernt, Verweise und #262-Tests umgestellt
- [x] AK92.11 OWNERSHIP: `templates/**` project, `NEW-PROJECT.md` factory, `init-factory.sh` entfernt
- [x] AK92.12 `/setup-project` auf Konsumenten-Stand (`tasks/patch-92.diff`, Mensch wendet an)
- [x] AK92.13 ADR-063 Nachtrag E51–E59, ADR-042 Nachtrag
- [x] AK92.14 (E59) erster Commit besteht `pre-commit.sh`; übernommene Datei wird gescannt, sobald Index, Arbeitsbaum und gestagtes Lock auseinanderlaufen
- [x] AK92.15 (Security-Review) gestagtes Lock mit geschütztem Pfad → keine Ausnahme, voller Scan; Ausnahme sichtbar (Anzahl, Warnung bei Lock ≠ HEAD)
- [x] FS92.1 kein Netz / kein Release / Manifest ungültig → Ziel-Repo leer
- [x] FS92.2 Manifest liefert geschützten Pfad → abgelehnt, Ziel-Repo leer
- [x] FS92.3 `templates/` fehlt oder Vorlage mit unzulässigem Zielpfad → Exit 1 vor dem Schreiben
- [x] FS92.4 Werkzeug fehlt → Exit 1, nichts geschrieben
- [x] FS92.5 Symlink/Verzeichnis im Ziel-Repo zählt als nicht leer

## Technische Notizen
ADR-063 Nachtrag 2026-12-05 „Neuprojekt per `--init`" (E51–E58), ADR-042 Nachtrag. Kernpunkte: Ziel = cwd;
„leer" = nur `.git`; Vorlagen und `upstream.repo` aus der aufrufenden Kopie; `--init` ist eine Variante von `run_pull`
(keine zweite Phasen-Implementierung); Happy-Path-Self-Test in der Projekt-Suite (liest `templates/`), Fehlerfälle mit
Fixture-`templates/` in der ausgelieferten Suite. `.claude/commands/setup-project.md` nur per Patch-Datei.

Entscheidung 2026-12-05 (AK2.7b, gefunden vom Offline-Nachweis): `pre-commit.sh` blockierte den ersten Commit eines
neuen Projekts, weil der Staged-Diff die ganze Factory enthält und deren Doku/Tests Debug- und Credential-Muster nennen.
Die Inhalts-Checks (Konflikte, Debug, TODO, Credentials) lassen jetzt übernommene Dateien aus, deren Index-, Arbeitsbaum-
und Lock-Hash übereinstimmen – genau der Stand, den Check 5a (Integrität) sichert. Jeder Fehlschlag dabei (Lock ungültig,
Lib fehlt, Hash scheitert) heißt: alles scannen. Im Factory-Repo (kein Lock) unverändert. Tests: `factory-lock-92-tests.sh`
(grün + drei Mutationen: Projektdatei, geänderte übernommene Datei, Index ≠ Arbeitsbaum). Für `/review` und
`/security-review` vorgemerkt: lockert einen Inhalts-Check, Begründung oben.

Erledigt 2026-12-05 (früherer Blocker): Patch angewendet (Commit ccba465); Projekt-Suite 491 grün / 0 rot,
`factory-lock-92-tests.sh` 117 grün / 0 rot. Offen nur AK2.7c (echter Nachweis, manuell nach Phase 2).

Erledigt 2026-12-05 · AK2.7c: echter Nachweis mit Freigabe des Entwicklers im Chat gegen privates Wegwerf-Repo
`nothra/df-init-probe-20261205` und die echte Version `v0.9.0`, aufrufende Kopie = dieser Branch (`625cf6a`). Ergebnis
je Schritt im PR-Body (Abschnitt „Echter Nachweis"): `--init`, `start-work.sh`, Gates und `Factory CI` grün. Zwei
Funde: (1) pre-commit von `v0.9.0` blockiert den ersten Commit – mit E59/AK92.14 dieses PRs behoben, wirkt ab dem
nächsten Release; (2) Vorlage `ci.yml` war ungültiges YAML – behoben in `6fdb2b5` samt Guard in der Projekt-Suite
(parsebar + gleichlautend mit `commands.*`, per Mutation belegt), danach `CI` im Wegwerf-Repo grün. Wegwerf-Repo
gelöscht; Beleg: `gh repo view nothra/df-init-probe-20261205` → „Could not resolve to a Repository".

Früherer Blocker 2026-12-05: `/implement` ohne Freigaben (nicht-interaktive Session) – Schreiben unter `templates/.claude/**`
(Deny), `templates/factory.config.yml`, `templates/.gitignore.project`, `templates/.github/workflows/ci.yml`,
`.claude/commands/setup-project.md` sowie `git rm scripts/init-factory.sh` brauchen eine Freigabe. Inhalte liegen im
Scratchpad der Session (`patch/`, Generator `make-patch.sh`) – Mensch: Patch erzeugen bzw. Dateien übernehmen, dann
Projekt-Suite (AK92.1–92.3, AK92.9–92.12, AK2.7b) laufen lassen. Testgruppe `factory-lock-92-tests.sh` lokal: 108 grün,
1 rot (AK92.10, nur weil `init-factory.sh` noch existiert).

## Offene Fragen
Keine – Q1–Q4 am 2026-12-05 entschieden (Vorlagen aus aufrufender Kopie, leer = nur `.git`, Wegwerf-Repo privat, `/setup-project` in #92).

## Review-Findings
<!-- Wird durch /review befüllt -->
Runde 1 (`tasks/review-92.md`, NEEDS_REWORK): 0 kritisch, 6 wichtig, 23 Nitpicks. Rework 2026-12-05 (`/implement`):
alle 6 wichtigen behoben – `pre-commit.sh` vergleicht jetzt Index-Blob, Arbeitsbaum-Blob und Lock-Hash aus dem
gestagten `factory.lock` (NUL-sicher, kein `core.quotePath`, kein `assume-unchanged`; Tests mit Umlaut-Pfad und
`assume-unchanged`), E59 im ADR-063-Nachtrag + OPERATING §5.5a, CHANGELOG-Einträge, `#262` qualifiziert, Gruppe über
`factory_lock_setup <builder>` + Wächter `factory_lock_template_unchanged`, AK92.5 mit abweichender Tag-Vorlage. Dabei
gefunden: `mk_manifest_23` (Fixture-Lib) hatte denselben Quoting-Fehler (`ls-tree` ohne `core.quotePath=false`).
Die meisten Nitpicks mit erledigt; offen und begründet: siehe „Rework-Stand" in `tasks/review-92.md`. Mutationsbeleg für
den neuen pre-commit-Vergleich (alte Fassung → Umlaut-/assume-unchanged-Fälle rot) lief mangels Freigabe nicht als
Skript; die Fälle sind gegen die alte Logik konstruiert (`git diff --name-only` quotet Umlaut-Pfade, verdeckt
assume-unchanged). Suiten: ausgeliefert 3305 grün / 0 rot (Container-Gate), Projekt 490 grün / 0 rot.

Runde 2 (`tasks/review-92.md`, NEEDS_REWORK): 0 kritisch, 4 wichtig, 13 Nitpicks. Runde-1-Fixes verifiziert. Offen
(alle klein): E59 in der Spec nachziehen; Test „gestagtes statt Arbeitsbaum-Lock"; zwei Negativtests auf die
Credential-Meldung isolieren; pre-commit-Kommentar zu Check 5a korrigieren. Nächster Review wäre Runde 3 (Circuit
Breaker).
Rework Runde 2 (2026-12-05, `/implement`): alle 4 wichtigen behoben – Spec nennt E59 (Scope, neues AK92.14,
Rückverfolgung, Bereiche E51–E59); Tests „Lock nur im Arbeitsbaum nachgezogen" (+ Gegenprobe gestaged), „Lock nicht
gestaged → voller Scan", „ungültiges Lock → Warnung + voller Scan"; beide Negativtests auf die Credential-Meldung
isoliert; Kommentar nennt den Grund für das Index-Lock statt Gleichsetzung mit 5a. Mitgenommene Nitpicks: Tab-Pfade
verworfen (+ Mutationstest), `hash-object --no-filters`, Rückfall-Warnung, Pfadliste aus `lock.tsv`, Symlink-Kommentar,
`head -2` → `$BEISPIEL_92`, pre-commit-Tests als AK92.14 (E59) statt AK2.7b. Mutationsbeleg: Lock aus dem Arbeitsbaum
bzw. ohne Tab-Filter → genau die 4 neuen Asserts rot, zurückgedreht → 141 grün / 0 rot.

Runde 3 (`tasks/review-92.md`, **APPROVED**, Circuit-Breaker-Runde ohne weiteres Rework): 0 kritisch, 0 wichtig,
2 neue Nitpicks (Spec-Checkbox AK92.14 `[x]` statt `[ ]`, Kopf der Testgruppe „E51–E58" → „E51–E59") plus die aus
Runde 2 bewusst offenen Nitpicks (→ `/refactor`). Alle 4 wichtigen Findings aus Runde 2 am Code verifiziert;
`factory-lock-92-tests.sh` lokal 141 grün / 0 rot.

## Refactoring-Notizen
`/refactor` (2026-12-05), kein neues Verhalten: `worktree_blobs` aus `locked_unchanged_paths` in `pre-commit.sh`
herausgelöst, awk-Eingaben kommentiert; doppelter jq-Filter in `factory-lock-92-tests.sh` als `WITHOUT_TEMPLATES_92`;
unqualifizierte `#262`/`#212` in neuen Kommentaren qualifiziert. Tests identisch grün: `factory-lock-92-tests.sh`
141/0, Projekt-Suite 490/0. Bewusst offen (kein Refactoring, eigene Fachentscheidung): AK92.10/12-Tests in der
Projekt-Suite, Guard für die zwei Config-Vorlagen, `.DS_Store`-Hinweis in NEW-PROJECT §2, `require_version_format`
(vorbestehend).

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/92-neuprojekt-factory-sync-init`
Erstellt: 2026-12-05 08:44
