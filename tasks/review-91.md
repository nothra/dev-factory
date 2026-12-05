# Review: Task 91

> **Runde 2** (Logik, Code-Qualität, Architektur), 2026-12-05, nach dem Rework `b2a539c`. Belege der Prüfer:
> `factory-lock-91-tests.sh` 95 grün / 0 rot (offline), `ownership-check.sh` grün (311 Dateien),
> `import-context-limit-check.sh` grün (580/750 Zeilen, 30587/38000 Bytes, `FACTORY.md` unverändert).
> Runde 1 (0 kritisch, 6 wichtig, 16 Nitpicks) samt Umsetzungsnotiz steht in der Git-Historie (`git show b2a539c:tasks/review-91.md`).
> W2–W6 und die gemeldeten Nitpicks sind korrekt umgesetzt. Ausnahme: W4 ist nur teilweise erledigt (siehe unten).

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)
- [x] [scripts/lib/create-issue.sh:319-320] **Das Wiederherstellen von nullglob bricht den `set -e`-Vertrag der Lib (neu
  durch den Rework).** `restore_nullglob="$(shopt -p nullglob)"` liefert Status 1, wenn nullglob aus ist, also im
  Normalfall (bash-Doku: Beim Auflisten ist der Status nur dann 0, wenn die Option an ist). Ein Aufrufer mit
  `set -euo pipefail` ruft `create_factory_issue …` direkt auf, gh scheitert, es geht in den F8-Weg. Dann beendet sich die
  Shell in Z. 320. Der Fund steht weder in der Task-Datei noch (wie bei F8b) auf stderr, er ist verloren. Der Lib-Kopf
  (Z. 35-39) sichert die Verträglichkeit mit `set -e` aber zu. Der Test (`factory-lock-91-tests.sh:306-311`) läuft ohne
  `set -e` und fängt das nicht. Heute latent, weil die Skills ohne `set -e` aufrufen. Vorschlag:
  `if shopt -q nullglob; then …; else shopt -s nullglob; …; shopt -u nullglob; fi`. Das entfernt zugleich das `eval`
  (FS91.2: „kein `eval`“). Den Test um einen Fall mit `bash -ec` ergänzen.
- [x] [docs/factory/kleinfunde.md:36-38 + scripts/checks/tests/run-tests.sh:8948-8950, 8963] **W4 ist nur teilweise
  behoben: Der Kopf von `kleinfunde.md` formuliert Schritt 1 der Zuordnungsregel weiter selbst.** Dort stehen das
  ownership-Kommando, „sonst Seite `project`“ und „bei mehreren die in **Wo** zuerst genannte“. Die Kopie weicht schon
  vom Original ab (`git-workflow.md:210-214`): Es fehlen „Pipeline-/Skill-Verhalten ohne Dateibezug → im Zweifel Factory“
  und die Pfadmenge aus `factory.lock`. Die Guards `#27` verlangen Kommando und Satz in `kleinfunde.md` und schreiben
  die Kopie damit fest. Das widerspricht E43 („allein in `git-workflow.md`“). Vorschlag: Z. 36-38 auf einen Verweis
  kürzen; den Konsumenten-Hinweis (Z. 39-41) behalten. `kleinfunde.md` aus der Kommando-Pflicht (Z. 8948) in die
  Verweis-Schleife (Z. 8953) verschieben. AK3 nur noch gegen `git-workflow.md` prüfen.
- [ ] [scripts/lib/content-guard.sh] **W1 (aus Runde 1) weiter offen: Die Env-Wert-Prüfung erzeugt False Positives.**
  Werte wie `NODE_ENV=development` oder `DB_HOST=localhost` blockieren jeden Fund, der das Wort enthält. Neu dazu, aus
  derselben Klasse: `OPTIONAL_KEY= # leave empty` macht den Kommentar `# leave empty` zum Muster (Z. 41: gieriges
  `[[:space:]]*` nach `=`, danach greift `%%[[:space:]]#*` nicht mehr). Die Entscheidung trifft der Mensch (sie berührt
  AK2.13b). Davon hängen auch die E-Mail-Allowlist und der Status „Accepted“ des Nachtrags in ADR-063 ab.

## Nitpicks (optional)
- [x] [scripts/lib/content-guard.sh:35,39] `export  KEY=…` (zwei Leerzeichen) und `export<Tab>KEY=…` behalten führenden
  Leerraum und werden nicht erkannt. `KEY="ab\"cdefghij"` wird am escapten Anführungszeichen abgeschnitten. Nach
  `export` den ganzen Leerraum entfernen, escapte Anführungszeichen ggf. nur dokumentieren.
- [x] [scripts/lib/content-guard.sh:53-56] Eine unlesbare `.env` wird still übergangen (fail-open), obwohl der Kopf
  (Z. 10) „fail-closed“ verspricht. AK2.13b nimmt nur eine *fehlende* Datei aus. Vorschlag: Ist `[ -r ]` falsch,
  `pruefung-fehlgeschlagen` liefern.
- [x] [scripts/lib/create-issue.sh:342-360] `_cri_guarded_field` setzt voraus, dass `_cri_content_ok` die Lib
  `content-guard.sh` schon geladen hat (versteckte Reihenfolge). Ruft jemand `_cri_herkunft` allein auf, wird jedes Feld
  still zu `unbekannt`, und die Meldung lautet nur „Kategorie: “. Vorschlag: Die Lib beim Laden von `create-issue.sh`
  einbinden oder eine eigene Funktion `_cri_load_guard` schreiben.
- [x] [docs/factory/guidelines/git-workflow.md:237-238] „Exit 0, stdout leer → F8“ nennt als Ursachen nur „kein `gh`,
  kein Recht, kein Netz“. F8 greift aber auch bei ungültigem `upstream.repo` oder fehlendem `yq`
  (`create-issue.sh:380-383`). Vorschlag: „Ziel-Repo nicht ermittelbar oder nicht erreichbar“.
- [x] [git-workflow.md:242-245 + ADR-063 E47] Exit 3 heißt auch „Prüfung nicht ausführbar“ (Lib nicht ladbar,
  `pruefung-fehlgeschlagen`). Dann hilft Umformulieren nicht. Ergänzen, dass der Fund in diesem Fall in den Report gehört.
- [x] [git-workflow.md:180] „im Factory-Repo selbst wie `create_issue_idempotent`“ stimmt nicht ganz, denn die
  Inhaltsprüfung läuft auch im Eigenbetrieb vorher (Exit 3 möglich). Besser: „… nach der Inhaltsprüfung wie …“.
- [x] [git-workflow.md:174-176, 187-188] „die Skills `codify`/`review`/`security-review`“ bzw. „Die drei Skills“: Seit
  #91 klassifizieren auch `/test` und `/refactor` gegen die Schwelle. Besser: „die fünf Skills“ oder ein Verweis auf die
  Liste in „Fund-Ablage“.
- [x] [docs/factory/OPERATING.md:528] „die beiden erstgenannten Ziele“ ist nach dem neuen Satz davor mehrdeutig.
  `CLAUDE.md` und die Guidelines ausdrücklich nennen.
- [x] [docs/specs/spec-91-factory-funde-ins-factory-repo.md:12] „(zuerst nothra/tch-gastro-services)“ steht ohne
  `#<nr>`. Die Konvention in CLAUDE.md und PROJECT-CONTEXT verlangt qualifizierte Verweise. Die Nummer ergänzen oder
  „das Ursprungs-Projekt“ schreiben.
- [x] [scripts/checks/tests/factory-lock-91-tests.sh:236-238] Der Negativtest „Kommentar ist kein Wert“ kann nie rot
  werden: `# prod` und `# c` sind kürzer als `CONTENT_GUARD_MIN_ENV_VALUE=8`. Einen Kommentar mit mindestens 8 Zeichen
  verwenden (z. B. `# production-only`) oder den Test streichen.
- [x] [scripts/checks/tests/factory-lock-91-tests.sh:307-308] Der nullglob-Test baut den `env -u …`-Aufruf wieder von
  Hand nach, `-u GITHUB_REPOSITORY` fehlt schon (Muster aus W5). Die Umgebungs-Präambel einmal als Array definieren und
  in `cfi_91` und hier verwenden.
- [x] [scripts/checks/tests/factory-lock-91-tests.sh:101] `cfi_91` nimmt führende Argumente `NAME=wert` auch ohne
  folgendes `--` als Umgebungsvariable. Zuweisungen nur annehmen, wenn ein `--` folgt.
- [x] [scripts/checks/tests/run-tests.sh:8956] Die Meldung „verweist auf die Zuordnungsregel mit dem Kommando“ passt
  nicht mehr zu den Lessons-Köpfen und zu OPERATING, denn dort ist das Kommando inzwischen verboten. Besser: „… verweist
  auf die Zuordnungsregel“.
- [ ] [docs/factory/FACTORY.md:119] (optional) Kern-Kurzregel 7 „Schwelle ‚Issue oder `kleinfunde.md`‘“ gilt im
  Konsumenten nicht mehr wörtlich. Wenn angepasst wird, nur Wörter tauschen, ohne Zeilenzuwachs (Deckel nach ADR-047).

Weiter offen aus Runde 1 (bewusst): F8-Testlücken (→ `/test`), Überschrift „Fund-Ablage“ doppelt gepflegt (beide
Prozesse schlagen bei Umbenennung rot an).

**Out-of-Scope:** keine neuen Funde.

## Positives
- **W3 ist sauber gelöst:** Jedes Herkunftsfeld wird einzeln geprüft, Titel und Body vorher eigenständig. Ein
  abgelehntes Feld kann über die Konkatenation nicht durchrutschen. Der Test belegt alle drei Punkte: Das Feld wird
  `unbekannt`, die übrigen bleiben, und der Treffer steht weder im Body noch auf stderr.
- **W6:** `create_factory_issue` liest sich als prüfen → Eigenbetrieb → Konsument (15 Zeilen), Exit 3 wird nur an einer
  Stelle vergeben. ADR-063 E44/E45/E47 und `git-workflow.md` stimmen mit dem Code überein.
- **Die neuen Tests sind echte Belege:** Die vier Env-Schreibweisen wären mit dem alten Parser rot, ebenso der
  nullglob-Test ohne das Wiederherstellen. Der Mitternachts-Fix verwendet einen Datumswert von vor und nach dem Aufruf,
  statt das Datum zu mocken.
- **W4 bis auf `kleinfunde.md`:** Skills, Lessons-Köpfe, OPERATING §5.1, Personas und ADR-043 tragen nur noch Verweise,
  auch für den Konsumenten-Fall (`lesson-vorschlag`). OWNERSHIP ist vollständig, die Zwei-Suiten-Regel eingehalten, der
  `@import`-Kontext wächst nicht.

## Empfehlung
NEEDS_REWORK

> Zwei kleine, klar umrissene Korrekturen (nullglob-Restore, Kopf von `kleinfunde.md` samt Guard) plus die Entscheidung
> des Menschen zu W1. Das war Runde 2 von maximal 3: Lässt die nächste Runde einen Punkt offen, wird eskaliert statt
> weiter iteriert (Circuit Breaker).

## Umsetzung (Rework nach Runde 2, 2026-12-05)

- **nullglob:** `shopt -q` statt `shopt -p` + `eval`; Test läuft jetzt unter `bash -euo pipefail` und prüft zusätzlich,
  dass der Fund gesichert ist (vorher rot für `shopt -u`).
- **`kleinfunde.md`:** Kopf trägt nur noch den Verweis auf „Fund-Ablage: Factory oder Projekt"; `#27`-Guards: Datei aus
  der Kommando-Pflicht in die Verweis-Schleife und in die „keine Kopie"-Schleife, AK3 nur noch gegen `git-workflow.md`.
- **content-guard.sh:** beliebiger Leerraum nach `export`; Wert, der mit `#` beginnt, ist leer (`OPTIONAL_KEY= # …` –
  Parser-Fehler, unabhängig von W1); escapte Anführungszeichen dokumentiert; unlesbare Env-Datei →
  `pruefung-fehlgeschlagen`; Env-Dateiauswahl in `_cg_env_files` (eine Stelle für Lesbarkeit und Werte).
- **create-issue.sh:** `_cri_load_guard`, von `_cri_content_ok` und `_cri_guarded_field` je selbst aufgerufen; nicht
  ladbar → Kategorie `pruefung-fehlgeschlagen` statt leer.
- **Tests:** Präambel `env_91` für alle Aufrufe; `cfi_91` nimmt Zuweisungen nur vor `--`; Kommentar-Negativtests mit
  ≥ 8 Zeichen; neue Fälle `export` mit zwei Leerzeichen/Tab, leerer Wert mit Kommentar, unlesbare `.env`,
  `_cri_herkunft` allein. Vor dem Fix 7 rot, danach `factory-lock-91-tests.sh` 103 grün / 0 rot.
- **Doku:** git-workflow.md (fünf Skills, „nach der Inhaltsprüfung", F8-Ursachen, Exit 3 bei nicht ausführbarer
  Prüfung), ADR-063 E47, OPERATING §5.1, Spec-Kontext.
- **Bewusst nicht:** FACTORY.md Kern-Kurzregel 7 (optional) – die Schwelle aus ADR-043 heißt weiter „Issue oder
  Sammeldatei"; im Konsumenten verweist die Regel ohnehin auf `git-workflow.md`. Keine Änderung am Dauerkontext.
- **W1 offen:** wartet auf die Entscheidung des Menschen (Optionen in der Task-Datei).
