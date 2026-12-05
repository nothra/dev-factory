# Review: Task 92

**Runde 2** – drei Runden (Logik, Code-Qualität, Architektur) gegen `git diff origin/main...HEAD` (28 Dateien,
+1535/−249), Schwerpunkt Rework-Commit 703a97f. Spec `docs/specs/spec-92-neuprojekt-factory-sync-init.md`,
ADR-063 Nachtrag E51–E59. Rein lesend; Findings aus Code-Lesen, `ownership-check.sh` (326 Dateien eindeutig) und
`import-context-limit-check.sh` (580/750 Zeilen, 30587/38000 Bytes) liefen grün.

Runde 1 (0 kritisch, 6 wichtig, 23 Nitpicks) steht in der Git-Historie dieser Datei (Commit 703a97f). Alle 6 wichtigen
Findings und die als behoben gemeldeten Nitpicks sind in Runde 2 am Code verifiziert. Weiter bewusst offen (Begründung
im Rework-Stand von Runde 1): `stage_templates` teilen und `PROJECT_FRAGMENTS` als Parameter (→ `/refactor`),
SIGINT-Test, `git92`/jq-Manifestbau in der Projekt-Suite, Drift-Guard für die Vorlagen-`PROJECT-CONTEXT.md`,
Platzhalterliste in `/setup-project`, Versions-Warnung (E53).

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)
- [ ] [docs/specs/spec-92-neuprojekt-factory-sync-init.md:7,36-45,135] E59 (pre-commit-Lockerung) fehlt in der Spec: weder im Scope noch an einem AK; Kopf, Scope-Zeile 45 und AK92.13 nennen weiter „E51–E58". ADR-063, OPERATING §5.5a, CHANGELOG und Task nennen E59 – Spec und ADR laufen auseinander (Runde 1 hatte die Spec ausdrücklich mitgenannt). Fix: Scope-Punkt „`pre-commit.sh` lässt unveränderte übernommene Dateien aus (E59)", AK2.7b (oder eigenes AK) um „erster Commit grün trotz Mustern in übernommenen Dateien" ergänzen, Bereichsangaben auf E51–E59.
- [ ] [scripts/checks/pre-commit.sh:38-39 / scripts/checks/tests/factory-lock-92-tests.sh:296-345] Der Rework liest das **gestagte** `factory.lock` statt des Arbeitsbaum-Locks – kein Test hält das fest. Szenario alt grün / neu rot: Credential in `scripts/beispiel.txt` stagen, Arbeitsbaum = Index, Hash im Arbeitsbaum-`factory.lock` nachziehen, Lock **nicht** stagen. Alte Logik ließ die Datei aus (und Check 5a prüft gegen den Arbeitsbaum-Lock, wäre ebenfalls grün); neue scannt. Ohne Test kann ein `/refactor` die Zeile unbemerkt zurückdrehen. Fix: diesen Mutationsfall (Exit 1 + „Mögliche hardkodierte Credentials") und den Zweig „Lock nicht gestaged → voller Scan" ergänzen.
- [ ] [scripts/checks/tests/factory-lock-92-tests.sh:334,345] Die Negativtests „Index ≠ Arbeitsbaum" und „assume-unchanged" prüfen nur Exit 1; jeder andere Check (Lint, 5a, 6, TODO, Debug) liefert denselben Exit. Lesson `lessons/testing.md` verlangt Isolation auf den Zielpfad (die Fälle Z. 326/331/342 tun es schon). Fix: je `assert_contains_286 … 'Mögliche hardkodierte Credentials'`.
- [ ] [scripts/checks/pre-commit.sh:31-35] Kommentar widerspricht seit dem Rework dem Code: „Hash aus dem gestagten factory.lock – genau der Stand, den Check 5a sichert". Check 5a (`factory-integrity-check.sh:25`) prüft gegen den Arbeitsbaum-Lock; beide decken sich gerade nicht (siehe Finding 2). Fix: Warum statt Gleichsetzung – „Index-Lock, weil maßgeblich ist, was committet wird; Check 5a prüft unabhängig davon den Arbeitsbaum".

## Nitpicks (optional)
- [ ] [scripts/checks/pre-commit.sh:59-68] `index_blobs` verwirft nur Pfade mit Zeilenumbruch, nicht mit Tab; `awk -F'\t'` liest dann nur den Teil vor dem Tab. Ein zusätzlich gestagter Pfad `a<TAB>b` mit Lock-Inhalt überschreibt `index_blob["a"]` (sortiert danach) → gestagtes Credential in `a` fällt aus dem Scan. Braucht Absicht (der Hook ist ohnehin per `--no-verify` umgehbar), verletzt aber die Zusage aus E59. Fix: `*$'\t'*` ebenfalls per `continue` verwerfen (Lock-Pfade können wegen `[[:cntrl:]]` keinen Tab tragen) + Mutationstest. Für `/security-review` vorgemerkt.
- [ ] [scripts/checks/pre-commit.sh:48] `git hash-object --stdin-paths` wendet Clean-Filter/EOL-Konvertierung an, der Lock-Hash gilt den Rohbytes. Mit lokalem `filter.<x>.clean` kann Index-Inhalt ≠ Lock-Inhalt ausgenommen werden. Fix: `--no-filters` (strenger bei CRLF-Arbeitsbäumen).
- [ ] [scripts/checks/pre-commit.sh:80-84] Rückfall auf den vollen Scan ist still (alle Fehler nach `2>/dev/null`). Beim ersten Commit nach NEW-PROJECT §4 sieht der Nutzer dann Credential-/Debug-Funde in Factory-Doku ohne Grund. Fix: im `else`-Zweig `⚠ Ausnahme für übernommene Dateien nicht anwendbar – voller Scan`.
- [ ] [scripts/checks/pre-commit.sh:37-56] `locked_unchanged_paths` baut vier Tabellen und verknüpft sie; das Arbeitsbaum-Gegenstück zu `index_blobs` (Z. 46-49: `regular_files`, `hash-object`, `paste`) steht inline. Fix: `worktree_blobs` herauslösen; dem awk einen Einzeiler zu den vier Tabellen geben (`FILENAME == ARGV[n]` bewusst statt `NR==FNR`), `index_blob[$2] != ""` ist redundant.
- [ ] [scripts/checks/pre-commit.sh:46] Pfadliste ein zweites Mal per `jq` aus dem Lock, obwohl sie in `lock.tsv` steht. Fix: `cut -f2 "$LOCK_SCAN_DIR/lock.tsv" | regular_files`.
- [ ] [scripts/checks/pre-commit.sh:71-76] `regular_files`: `-f` lässt Symlinks auf Dateien durch – sicher (Blob passt nicht → Scan), der Name verspricht aber mehr. Kommentar oder `-f && ! -L`.
- [ ] [scripts/checks/tests/factory-lock-92-tests.sh:332,314] `head -2` hängt still an der Zeilenzahl der Fixture (Z. 310); lieber `git -C "$U92" show v1.0.0:scripts/beispiel.txt`. Der jq-Filter `startswith("templates/") | not` steht doppelt (Z. 51, 314) → Helfer.
- [ ] [scripts/factory-sync.sh:466-468] `require_version_format` prüft per `grep -qE` zeilenweise; `$'v1.0.0\nfoo'` passiert und erreicht `curl`/`git clone --branch` (scheitert dort, Ziel bleibt leer – nicht fail-open). Muster vorbestehend, gilt jetzt auch für `--init`. Fix: `[[ "$1" =~ $FL_VERSION_RE ]]`.
- [ ] [scripts/checks/tests/run-tests.sh:4758, scripts/project/tests/run-tests.sh:1575] Neue Kommentare mit unqualifiziertem `#262` bzw. `#212` (gemeint `nothra/tch-gastro-services#…`); die Shell-String-Ausnahme gilt nicht für Kommentare.
- [ ] [scripts/checks/tests/factory-lock-92-tests.sh:296ff / ADR-063 E58] Die pre-commit-Tests der ausgelieferten Gruppe tragen das Label „AK2.7b", E58 ordnet AK2.7b ausschließlich der Projekt-Suite zu. Tests als „E59" benennen oder E58 um einen Satz ergänzen.
- [ ] [scripts/project/tests/run-tests.sh:1568,1575-1582] AK92.10/AK92.12-Prüfungen lesen nur ausgelieferte Dateien (konsumenten-neutral), die übrigen `/setup-project`-Tests stehen in der ausgelieferten Suite (`run-tests.sh:1741ff`). Kein Verstoß gegen ADR-064 D6, aber Tests derselben Datei in zwei Suiten – verschieben oder Grund im Kommentar.
- [ ] [templates/factory.config.yml / factory.config.yml.example] Zwei Vorlagen derselben Config (project vs. factory), `setup-project.md:105-106` nennt beide, kein Guard hält sie deckungsgleich. Im Vorlagen-Kopf auf das Example als kanonische Knopf-Quelle verweisen oder im Nachtrag festhalten.
- [ ] [docs/factory/NEW-PROJECT.md §2] Eine `.DS_Store` in `templates/` der aufrufenden Kopie lässt `--init` fail-closed mit „Vorlage ohne Anpassungsstelle" scheitern; ein Satz Hinweis neben dem bestehenden `.DS_Store`-Hinweis zum Ziel-Repo.

## Positives
- Rework sauber: Vergleich über Blob-IDs (NUL-getrennt, Stufe 0, kein `core.quotePath`, kein `assume-unchanged`), Lock aus dem Index, jeder Fehler → voller Scan; Hash-Formate passen (Blob-ID gegen Blob-ID, SHA-256 gegen SHA-256, auch in SHA-256-Repos).
- Die neuen Mutationstests (Umlaut-Pfad, assume-unchanged) wären gegen die alte Logik aus d84132a rot gewesen; die Gegenprobe bringt den Zustand wieder auf grün – Verhalten, nicht Struktur.
- `factory_lock_setup [<builder>]` mit Default lässt die übrigen Gruppen unverändert; Wächter `factory_lock_template_unchanged` läuft; AK92.5 unterscheidet jetzt Kopie und Tag-Klon.
- `rollback` meldet nicht zurückgebaute Pfade, `cleanup_pull` ist gegen ein zweites Signal geschützt, Erfolgsmeldung erst nach den Hooks (mit `assert_absent` im Fehlerfall), `require_version_format` statt doppelter Prüfung.
- Architektur: `pre-commit.sh → scripts/lib/` folgt der bestehenden Gate-Richtung, das `source` bleibt in der Subshell; `--init` teilt `open_workspace`/`fetch_verify_apply` (E55); `COPY_ROOT` vs. `ROOT` sauber getrennt. Ausgelieferte Gruppe setzt nichts dieses Repos voraus.
- Ownership vollständig, keine Herkunftsbegriffe in neuen Dateien, Verweise auf das alte Init-Skript nur noch in Historie/CHANGELOG/Guard; CHANGELOG nach Neu/Geändert/Entfernt mit Konsumenten-Hinweis.

## Außerhalb des Scopes (vorbestehend, nicht in diesem PR)
- `scripts/checks/pre-commit.sh`: `git diff --cached` ohne `--no-color --no-ext-diff` (aus Runde 1, weiter offen; Kandidat für ein Issue, Sicherheitsrelevanz).
- `scripts/factory-sync.sh`: SIGTERM endet mit 130 statt 143 (kosmetisch, aus Runde 1).
- `templates/README.md:13` zeigt `start-work.sh <issue-id> <kurzbeschreibung>`, NEW-PROJECT §5/§7 die Issue-first-Form – beide funktionieren; beim nächsten Anfassen der Vorlagen angleichen.
- `scripts/project/tests/run-tests.sh:196,207,618`: unqualifizierte `#262`/`#212` in Kommentaren (vor diesem PR).

## Empfehlung
NEEDS_REWORK

## Rework-Stand Runde 2 (`/implement`, 2026-12-05)
- Wichtig 1–4: behoben (Spec E59/AK92.14; Tests Arbeitsbaum-Lock, Lock nicht gestaged, ungültiges Lock; beide
  Negativtests auf die Credential-Meldung isoliert; Kommentar zu Index-Lock vs. Check 5a).
- Nitpicks erledigt: Tab-Pfade (+ Mutationstest), `--no-filters`, Rückfall-Warnung, `cut -f2` statt `jq`,
  Symlink-Kommentar in `regular_files`, `head -2` → `$BEISPIEL_92`, Testlabels AK92.14 (E59) statt AK2.7b.
- Nitpicks offen (→ `/refactor` bzw. bewusst): `worktree_blobs` herauslösen/awk-Kommentar, doppelter jq-Filter in
  den Tests, `require_version_format` (vorbestehend), unqualifizierte `#262`/`#212`-Kommentare, AK92.10/12-Tests in
  der Projekt-Suite, zwei Config-Vorlagen ohne Guard, `.DS_Store`-Hinweis in NEW-PROJECT §2.
- Mutationsbeleg: Lock aus dem Arbeitsbaum bzw. ohne Tab-Filter → genau die 4 neuen Asserts rot; zurückgedreht →
  `factory-lock-92-tests.sh` 141 grün / 0 rot.
