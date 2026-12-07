# Review: Task 104

> **Runde 1** (2026-12-07): drei Durchgänge (Logik, Code-Qualität, Architektur) auf dem damals noch nicht committeten
> Arbeitsstand, Gruppe 165/0 → NEEDS_REWORK.
> **Runde 2** (2026-12-07): `git diff origin/main...HEAD` bis `6abfc0f`, Schwerpunkt Nacharbeit R1 (`sk-proj-`,
> Bearer-Ziffernpflicht, quotierte Schlüssel). Testgruppe `factory-lock-104-tests.sh` lokal (macOS) **192/0** grün.
> Neue Findings sind mit **R2** markiert. Circuit Breaker: **2/3** – eine dritte Runde ist die letzte vor Eskalation.
> **Runde 3** (2026-12-07): `git diff origin/main...HEAD` bis `ac88bee`, Schwerpunkt Nacharbeit R2
> (`_CG_SEAM_QUOTED_VALUE`). Testgruppe lokal (macOS) **199/0** grün. Neue Findings sind mit **R3** markiert.
> Circuit Breaker: **3/3**, eine weitere Review↔Implement-Runde gibt es nicht. → **APPROVED**.

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)

- [x] **R2** [scripts/lib/content-guard.sh:65] _(behoben über `_CG_SEAM_QUOTED_VALUE`, Tests beider Anführungszeichen,
  Mutationsbeleg mit Vorbedingung; Spec AK104.9, ADR E62, CHANGELOG nachgezogen)_ Der quotierte Zweig der Seam-Regel `['"][^'"]{8,}['"]` schließt `$`
  und `<` am Wertanfang nicht aus, nur der unquotierte tut das. Abgelehnt werden damit Verweise und Platzhalter in
  Anführungszeichen, z. B. `"password": "<hier eintragen>"` und `"token": "$GH_TOKEN"`. Das häufigste Beispiel in
  diesem Repo ist der GitHub-Actions-Ausdruck in Anführungszeichen, `token: "` + `${{ secrets.GITHUB_TOKEN }}` + `"`.
  Mit der R1-Erweiterung auf JSON-/Python-Schlüssel (`_CG_SEAM_KEY_QUOTE`) ist diese quotierte Form der Normalfall
  für Konfig-Auszüge in Fund-Texten.
  - **Bezug Spec:** AK104.9 verlangt „der Wert beginnt mit `$` oder `<` → nicht abgelehnt". Die Begründung in E62
    sagt dasselbe: „`$…`/`<…>` sind Verweise bzw. Platzhalter". Der Wortlaut von E62 lässt den quotierten Wert
    allerdings offen, und die Task-Notiz hat genau diesen Fall als Kandidaten für `/review` markiert.
  - **Wirkung:** Der Fehler blockiert lieber zu viel als zu wenig, es leakt also nichts. `create_factory_issue` lehnt
    aber gültige Fund-Texte ab (Exit 3), und der Skill erfährt nur `credential`.
  - **Fix nur im Seam:** quotierter Zweig `['"][^'"$<][^'"]{7,}['"]`, Mindestlänge unverändert 8. Die quotierte
    Gate-Regel `_CG_QUOTED_KEYWORD_RE` bleibt wegen AK104.7 unverändert, sie trifft `password = "$X"` weiter wie vor #104.
  - **Tests und Doku:** Tests für beide Anführungszeichen, `$` und `<`, mit JSON-Schlüssel. Gegenprobe: ein quotierter
    Literalwert trifft weiterhin. Dazu ein Mutationsbeleg (Stand davor → Test rot). ADR-063 E62 und Spec AK104.9
    (Beispiel mit Anführungszeichen) nachziehen. Eine neue Entscheidung des Menschen ist nicht nötig, AK104.9 deckt den
    Fall ab.
  - Belegt durch Lesen des Musters. Ein Probelauf war in dieser Session nicht freigegeben.

- [x] [CHANGELOG.md:6] `## Unreleased` ist leer, obwohl der PR ausgelieferte Dateien mit spürbarer Wirkung für
  Konsumenten ändert: Check 4 blockiert jetzt präzise Formate (auch in Spalte 1), der Seam schreibt einen neuen
  stderr-Hinweis, `content_guard_env_files` ist neu. Die Lesson „CHANGELOG-Eintrag gehört zur Änderung" in
  `lessons/factory-workflow.md`, `OPERATING.md` und die ADR-063-Konsequenzen (Release-Notes) verlangen den Eintrag;
  die Vorgänger-PRs #91 und #92 haben ihn im Feature-PR gepflegt. Inhalt: neue Blockade-Möglichkeit, bereits getrackte
  Zeilen melden sich erst bei ihrer nächsten Änderung, Abhilfe durch Umformulieren.
- [x] [docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:1375] Der Nachtrag 2026-12-07 widerspricht sich
  selbst und weicht vom Code ab:
  - Die „Konsequenzen" sagen „`pre-commit.sh` bleibt im Code unverändert". E66 ändert die Datei aber (Diff-Kopie per
    `sed`, dritter Parameter von `diff_check`), und sie fehlt in der Liste der geänderten Dateien.
  - E66 (Z. 1357) schränkt eine Aussage „aus den Implementierungs-Hinweisen" ein. Einen solchen Abschnitt hat der
    Nachtrag nicht, die gemeinte Aussage steht unkorrigiert in den Konsequenzen.
  - E63 (Z. 1338) nennt `_cg_env_files`. Im Code heißt die Funktion `_cg_root_env_files`, über die Wurzeln iteriert
    `content_guard_env_files`.
- [x] [scripts/checks/tests/factory-lock-104-tests.sh:219-225] _(behoben; die Gegenprobe war zunächst rot, die Mutante
  war tatsächlich kaputt, jetzt über Variablen)_ Dem E66-Mutationsbeleg fehlt eine Positiv-Gegenprobe.
  `! pc_hit_104 …pc-mut` wird auch grün, wenn die Mutante aus anderem Grund nicht „hardkodierte Credentials" meldet,
  z. B. bei einem kaputten sed-Ausdruck (`check_rc=2`, das Gate meldet dann „Prüfung gescheitert"). `! cmp -s` belegt
  nur, dass sich die Datei geändert hat, nicht dass `s/^+/+/` entstanden ist. In bash-Versionen, die Anführungszeichen
  im Ersatzteil von `${var//"a"/"b"}` wörtlich übernehmen, entstünde genau diese kaputte Mutante (unbelegt). Fix: in
  `pc-mut` zusätzlich `pc_hit_104 … "wert = $gh_val_104"` als Treffer prüfen und als Vorbedingung
  `grep -qF "s/^+/+/'"` in der Mutante (Vorbild: `factory-lock-91-tests.sh:321-323`).
- [x] [scripts/checks/pre-commit.sh:171] _(auf macOS nicht reproduzierbar; `LC_ALL=C` als Absicherung, Latin-1-Test
  als Regressionsschutz)_ **Plausibel, nicht verifiziert** (Experiment fehlte die Freigabe):
  BSD-`sed` (macOS) bricht unter einer UTF-8-Locale bei ungültigen Bytes oft mit „illegal byte sequence" ab. Ein
  Konsumenten-Commit mit einer Latin-1-Datei (`.properties`, `.csv`) liefe dann auf `check_rc=2`, also „commit
  blockiert". Vorher lief hier nur `grep -c`; das wäre eine Regression nur auf macOS. Fix: `LC_ALL=C sed …` oder die
  Aufbereitung ganz in Bash (`${STAGED_DIFF//$'\n+'/$'\n+ '}` plus erste Zeile). Dazu ein Test mit einem
  Nicht-UTF-8-Byte in der gestagten Datei.
- [x] [scripts/lib/content-guard.sh:36] _(Ziffernpflicht umgesetzt, Test + Mutationsbeleg)_ `_CG_FMT_BEARER` trifft reine Wörter mit 20 oder mehr Zeichen. Deutsche Prosa
  wie „Bearer" + „Authentifizierungsschema" oder ein Doku-Platzhalter wie „Bearer" + `YOUR-ACCESS-TOKEN-HERE`
  (hier getrennt, sonst schlüge Check 4 an) werden abgelehnt.
  Weil das Muster in `CONTENT_GUARD_CREDENTIAL_RE` steht, blockiert das auch Check 4 in jedem Konsumenten-Commit mit
  deutscher Doku. Der Wortlaut von AK104.4 ist erfüllt, die Absicht nicht. Vorschlag: im Wert mindestens eine Ziffer
  verlangen. **Entscheidung Mensch nötig**, weil das AK104.4 präzisiert.
- [x] [scripts/lib/content-guard.sh:31] _(optionales Segment umgesetzt, Test + Mutationsbeleg)_ `_CG_FMT_SK` erkennt die aktuellen OpenAI-Key-Formate nicht
  (`sk-proj-…`, `sk-svcacct-…`): nach dem Präfix folgt ein `-`, das `[A-Za-z0-9]{20,}` nicht zulässt. Die
  Task-Beschreibung nennt OpenAI-Token ausdrücklich. AK104.2 ist dem Wortlaut nach erfüllt, die Absicht nicht.
  Vorschlag: optionales Segment `([a-z]+-)?` vor dem Wert. **Entscheidung Mensch nötig** (Präzisierung AK104.2).
- [x] [scripts/lib/content-guard.sh:48] _(in diesem PR umgesetzt über `_CG_SEAM_KEY_QUOTE`, Test + Mutationsbeleg)_
  `CONTENT_GUARD_SEAM_CREDENTIAL_RE` übersieht Schlüssel in Anführungszeichen:
  `{"passwd": "<wert>"}` (JSON) und `'passwd': '<wert>'` (Python) treffen nicht, weil zwischen Schlüsselwort und `:`
  kein Anführungszeichen erlaubt ist. Die quotierte Gate-Regel hilft nicht, sie verlangt `=`. Log- und
  Konfig-Auszüge in Fund-Texten sind genau dieser Fall. AK104.8 verlangt das nicht wörtlich, die Absicht von #104
  zielt aber darauf. Vorschlag: optional `['"]?` nach der Schlüsselwort-Gruppe, mit Test. **Entscheidung Mensch**:
  hier mitnehmen oder Folge-Issue.
- [ ] [scripts/checks/tests/factory-lock-104-tests.sh:159-172, 284-325] Die Test-Helfer sind aus `factory-lock-91-tests.sh`
  nachgebaut statt geteilt: `pc_root_104`/`pc_hit_104` ≈ `pc_root_91`/`pc_hit_91`, der Konsumenten-Aufbau ≈
  `mk_repo_91 … 1`, gh-Stub und `cfi_104` als verkürzte Kopien von `cfi_91`. Die Verträge laufen dabei auseinander
  (`guard_cat_91 <wurzel> <text>` gegen `guard_cat_104 <lib> <text> [wurzel]`). Das ist der Fall aus
  `lessons/testing.md` („keine parallele Scaffold-Funktion"). Fix im `/refactor`-Schritt: gemeinsame Teile nach
  `scripts/checks/tests/lib/` (z. B. `content-guard-fixtures.sh`). Die `git init -b main`-Fallback-Zeilen stehen auch
  in der Datei selbst doppelt (Z. 230-231 und 319-320).

## Nitpicks (optional)

- [ ] **R3** [docs/specs/spec-104-content-guard-token-formate.md:101-105] AK104.9 sagt jetzt allgemein „der Wert beginnt
  mit `$` oder `<`, unquotiert oder in Anführungszeichen → nicht abgelehnt". Das gilt nicht für die Gate-Schlüsselwörter
  (`password`/`secret`/`api_key`/`apikey`/`private_key`) mit `=`: eine quotierte Zuweisung von `$DB_PASSWORD_LANG` an `password` lehnt die gemeinsame
  quotierte Regel weiterhin ab, bewusst wegen AK104.7 und so in ADR-063 E62 (Präzisierung R2) festgehalten. Alle
  Beispiele im AK verwenden `:`, der Wortlaut ist aber breiter als das Verhalten. Fix: in AK104.9 einen Halbsatz
  ergänzen („außer der quotierten Gate-Regel mit `=`, AK104.7"). Kein Verhaltensfehler.
- [ ] **R2** [scripts/checks/pre-commit.sh:120] Der R1-Nitpick zur rund 150 Zeichen langen Kommentarzeile ist als
  erledigt abgehakt, die Zeile ist aber unverändert lang („Ein grep-Fehler … ist kein").
- [ ] **R2** [docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:1319, 1324] Die in R1 nachgezogenen Zeilen
  in E61 überschreiten 120 Zeichen. Dasselbe gilt für AK104.2 in `docs/specs/spec-104-content-guard-token-formate.md`
  (Zeile mit „Wortgrenzen"). Neu umbrechen.
- [x] **R2** [CHANGELOG.md:15-17] _(neu umbrochen)_ Der Umbruch ist zerrissen: „das Gate bleibt" / „dafür still. Der" / „Env-Abgleich …".
  Den Absatz neu umbrechen.
- [ ] **R2** [scripts/lib/content-guard.sh:51] Das Bearer-Muster besteht jetzt aus 20 Alternativen mit begrenzter
  Wiederholung (`K{p}[0-9]K{19-p}`) und steht im Check-4-Muster jedes Konsumenten-Commits. Die Laufzeit auf großen
  Diffs (GNU-grep-DFA, BSD-grep) ist nicht gemessen. Die Testgruppe prüft nur kleine Diffs, ein Messlauf war in dieser
  Session nicht freigegeben. Einmal mit einem großen Diff messen, z. B. `git log -p` über einige hundert Commits, und
  den Wert in der Task-Datei festhalten.
- [ ] **R2** [scripts/checks/tests/factory-lock-104-tests.sh:251-253] Der `_CG_FMT_SK`-Mutationsbeleg prüft nur
  `sk-proj-`. Für `sk-svcacct-` gibt es einen Positivtest, aber keinen Mutationsbeleg. Ein zweiter Assert in derselben
  Mutante kostet eine Zeile.

- [ ] [scripts/lib/content-guard.sh:48] Die Seam-Regel lehnt erwartbare Prosa ab: `Token: abgelaufen`,
  `Auth: authentication failed`, `--auth=disabled-for-tests`, `secret: secrets.MY_DEPLOY_KEY`. Das ist spec-konform
  („unscharf"), aber der Skill erfährt nur `credential` und muss raten, welche Stelle er umformulieren soll. Hinnehmen
  oder in `git-workflow.md` (Exit 3) einen Satz dazu ergänzen.
- [ ] [scripts/lib/content-guard.sh:48] Weitere Lücken der Seam-Regel, selten: `{passwd: <wert>}` ohne Leerzeichen
  (das `{` ist als linke Grenze ausgeschlossen, gedacht für `${…}`) und gemischte Anführungszeichen im Wert.
- [ ] [scripts/lib/content-guard.sh:48] Die Seam-Regex ist ein Monolith, während das Gate-Muster in benannte Teile
  zerlegt ist. Die linke Grenze steht inline statt als Konstante (vgl. `_CG_LEFT_EDGE`); `{8,}`/`{7,}` sind implizit
  gekoppelt (1+7). Benannte Teile (`_CG_SEAM_LEFT_EDGE`, `…_KEY`, `…_VALUE`) und die Mindestlänge an einer Stelle.
- [ ] [scripts/lib/content-guard.sh:99] Bei einem Layout „Bare-Repo plus Worktrees" ist der erste Eintrag von
  `worktree list --porcelain` das Bare-Verzeichnis, dort liegt nie eine `.env`. Spec-konform, und der Hinweis
  erscheint dann. `GIT_COMMON_DIR` wird anders als `GIT_DIR`/`GIT_WORK_TREE` nicht abgeschirmt (theoretisch).
- [ ] [scripts/lib/content-guard.sh:123] Effizienz: je `create_factory_issue` laufen etwa 9× `git worktree list`
  (Hinweis 1×, dazu je `content_guard_check` 2× bei 4 Aufrufen). Funktional egal.
- [ ] [scripts/checks/tests/factory-lock-104-tests.sh:250-253] Der Mutationsbeleg zur Haupt-Worktree-Ermittlung prüft
  `[ -z … ]` statt `passes_104` (wäre auch bei nicht ladbarer Mutante grün). `sed 's/worktree list/…/'` ersetzt
  zusätzlich den Kommentar, die `cmp`-Vorbedingung ist damit schon durch eine Kommentaränderung erfüllt. Fix: auf die
  Codezeile beschränken.
- [ ] [scripts/checks/tests/factory-lock-104-tests.sh:255-262] Der Testname „nur ihre Env-Dateien" verspricht mehr als
  geprüft wird; eine Gegenprobe (z. B. `content_guard_env_files` gibt genau einen Pfad aus) fehlt.
- [ ] [scripts/checks/tests/factory-lock-104-tests.sh:204] Die FS104.3-Quelltext-Heuristik ist fragil (`--perl-regexp`
  wird nicht erkannt). Als ergänzende Schnellprüfung benennen, wie `#91` es tut; der eigentliche Beleg sind die
  Läufe auf BSD- und GNU-grep.
- [ ] [scripts/checks/tests/factory-lock-104-tests.sh:207-211] Die Dedupe-Schleife über einen String (`case " … "`)
  ist schwer zu lesen. Eine eigene Tabelle mit je einem Wert pro `_CG_FMT_*` wäre klarer.
- [ ] [scripts/checks/pre-commit.sh:171-176] Der neue fail-closed-Zweig (sed scheitert → `check_rc=2`) ist ungetestet
  (auslösbar z. B. über einen sed-Stub im PATH).
- [x] [scripts/checks/pre-commit.sh:119] Die umgebrochene Kommentarzeile zu `diff_check` ist rund 150 Zeichen lang,
  die Nachbarzeilen bleiben bei 120 oder weniger.
- [ ] [scripts/lib/create-issue.sh:356-361] `_cri_content_ok` gibt jetzt zusätzlich den Env-Hinweis aus. Ein eigener
  Helfer (z. B. `_cri_warn_no_env_files`) hielte den Namen ehrlich.
- [ ] [docs/factory/guidelines/git-workflow.md:235-250] Die Exit-Code-Doku zu `create_factory_issue` kennt den neuen
  stderr-Hinweis „Env-Abgleich entfällt" (Exit 0, kein Fehler) und den Abgleich mit dem Haupt-Worktree nicht. Skills
  könnten den Hinweis als Fehler deuten; ein Satz reicht.
- [x] [docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:1298] Status „E60–E66 mit der Freigabe von
  Phase 2 angenommen": E66 entstand erst in `/implement`. Besser: „E60–E65 mit Freigabe Phase 2, E66 vom Menschen am
  2026-12-07 entschieden". Außerdem fehlt bei E46 (Z. ~1159) ein Vorwärtsverweis auf den Nachtrag (Muster: Z. 692,
  953), und „(F441.3)" im Anlass steht ohne qualifizierten Verweis `nothra/tch-gastro-services#441`.
- [x] [docs/specs/spec-104-content-guard-token-formate.md:155] Die offene Frage „case-sensitiv?" ist nicht abgehakt,
  obwohl E61 sie entscheidet. Die Task-Datei nennt unter „Technische Notizen" „E60–E65" statt E60–E66.

## Out-of-Scope-Funde

- **Weitere Credential-Formate** (oberhalb der Schwelle: Lücke im Secret-Pfad zum öffentlichen Repo, reproduzierbar):
  PGP-Private-Key-Blöcke (Kopfzeile endet auf `PRIVATE KEY BLOCK`, `_CG_FMT_PEM_KEY` verlangt die Bindestriche direkt
  nach `PRIVATE KEY`) und Stripe-Secret-/Restricted-Keys (`sk_live_`/`rk_live_`, Unterstrich statt Bindestrich) werden
  weder vom Seam noch von Check 4 erkannt. Die Spec schließt „weitere Formate" aus („bei Bedarf eigenes Issue").
  **Issue nicht angelegt:** der Aufruf von `create_issue_idempotent` war in dieser Session nicht freigegeben. Titel
  und Body liegen bereit (Titel: „Inhaltsprüfung um weitere Credential-Formate erweitern (PGP-Private-Key-Block,
  Stripe-Keys)", Labels `enhancement` + `security`); bitte nachholen.

## Positives

- **R3:** Der R2-Fix ist klein, lokal und benannt (`_CG_SEAM_QUOTED_VALUE`). Am Muster nachvollzogen: Der unquotierte
  Zweig kann einen quotierten Verweis nicht auffangen, weil sein erstes Zeichen kein Anführungszeichen sein darf. Ein
  Schlüsselwort im Variablennamen (`$DB_PASSWORD_LANG`, `secrets.GITHUB_TOKEN`) trifft nicht, weil `:`/`=` fehlt.
  Literalwerte in Anführungszeichen treffen weiter (`JSON_KEYS_104`, beide Anführungszeichen). Die Tests decken `"` und
  `'`, `$` und `<` sowie `${{ … }}` ab. Der Mutationsbeleg prüft als Vorbedingung, dass die Konstante tatsächlich ersetzt
  ist. Die Gate-Regel ist unverändert (AK104.7), Spec, ADR E62 und CHANGELOG sind nachgezogen. Einen Probelauf mit
  Einzeleingaben gab es in dieser Session nicht (nicht freigegeben), Beleg ist die Gruppe 199/0.
- **R2:** Die drei Entscheidungen des Menschen sind sauber umgesetzt. Jede Regel hat Tests in beide Richtungen und einen
  Mutationsbeleg, der genau eine Konstante auf den Stand davor zurücksetzt. Spec, ADR E61/E62 und CHANGELOG sind
  nachgezogen.
- **R2:** Die Ziffernpflicht ohne Lookahead (`_cg_digit_run_re`) ist vollständig: Jede Ziffernposition unterhalb von
  n−1 hat eine eigene Alternative, dazu `K{n-1,}[0-9]` für weiter hinten liegende Ziffern. Die Tests decken die Ränder
  ab (Positionen 0, 1, 9, 18, 19, 40 und 19 Zeichen unter der Mindestlänge). Check 4 bleibt bei Prosa hinter `Bearer`
  und bei einem JSON-Schlüssel nachweislich still (AK104.10).
- **R2:** Die E66-Gegenprobe aus R1 hat einen echten Defekt in der Mutante gefunden (wörtlich übernommene
  Anführungszeichen). Dass das behoben und dokumentiert ist, belegt den Wert der Positiv-Gegenprobe.

- Saubere Schichtung: Muster nur in der Bibliothek, der Seam ohne eigene Heuristik, das Gate bezieht nur die gemeinsame
  Konstante, abgesichert durch einen Drift-Guard (E65). Die Bibliothek bleibt ohne stderr, der Hinweis steht einmal im
  Seam (E64).
- Je Format eine `_CG_FMT_*`-Konstante: Mutationsbelege ersetzen gezielt genau eine davon, und `passes_104` (Exit 0 und
  keine Ausgabe) macht eine kaputte Mutante rot statt grün.
- Linke Grenze ohne `\b`, portabel auf BSD- und GNU-grep; die Spalte-1-Lücke (E66) wurde erkannt, gelöst und per
  Mutation abgesichert. `diff_check` ist rückwärtskompatibel erweitert (`${3-$STAGED_DIFF}`).
- Fail-closed durchgängig: grep-Fehler je Konstante (FS104.1 per Mutante), unlesbare `.env` im Haupt-Worktree (FS104.2),
  gescheiterte sed-/Here-String-Aufbereitung → `check_rc=2`.
- Synthetische Testwerte zur Laufzeit (AK104.16); beide Richtungen getestet (Treffer, Mindestlängen, Grenzen,
  Erwähnungen, Originaltexte von #104/#95, Gate still bei Seam-only-Mustern, gelöschte Token-Zeile).
- AK104.13 am realen Fall belegt (mehrere Prüfaufrufe, genau ein Hinweis), mit Gegenproben für Env-Datei und
  Platzhalter. Abweichungen von der ADR (E62-Grenze, `_CG_FMT_PEM_KEY`) sind begründet und in der ADR nachgetragen.

## Empfehlung
APPROVED

> Runde 3: Es gibt kein kritisches und kein offenes wichtiges Finding aus R1–R3. Ausnahme ist „Test-Helfer teilen", das
> bewusst an `/refactor` übergeben ist. Offen bleiben nur Nitpicks, darunter ein neuer R3-Nitpick zum Wortlaut von
> AK104.9. Der Out-of-Scope-Fund „weitere Credential-Formate" bleibt nach Entscheidung des Menschen vorläufig ohne Issue.
>
> Runde 2: Es gibt kein kritisches Finding. Ein neues wichtiges Finding (R2, quotierte Verweise und Platzhalter im Seam)
> muss vor dem Merge behoben werden, es ist klein und lokal. Das offene R1-Finding „Test-Helfer teilen" ist bewusst an
> `/refactor` übergeben und blockiert diese Runde nicht.
