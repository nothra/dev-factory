# Review: Task 91

> Drei Runden (Logik, Code-Qualität, Architektur), 2026-12-05. Belege der Prüfer: `factory-lock-91-tests.sh` 85 grün /
> 0 rot (offline), `ownership-check.sh` grün, `import-context-limit-check.sh` grün (580/750 Zeilen, `FACTORY.md`
> unverändert).

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)
- [ ] [scripts/lib/content-guard.sh:29-47] **Env-Wert-Prüfung erzeugt False Positives bei harmlosen Werten.** Jeder Wert
  ≥ 8 Zeichen aus `.env`/`.env.*` wird ein `grep -F`-Teilstring-Muster: `NODE_ENV=development`, `DB_HOST=localhost`,
  `DB_USER=postgres` lassen jeden Fund mit „development"/„localhost"/„production" mit Exit 3 scheitern. Mitgeprüft werden
  auch `.env.sample`/`.env.template`/`.env.dist` (nur `.env.example` ist ausgenommen). stderr nennt nur `env-wert`, der
  Agent findet den Treffer nicht, und Exit 3 sichert nichts → der Fund geht verloren. Spec-konform (AK2.13b), in der Praxis
  kaum nutzbar. Vorschlag: Mindestlänge/Entropie anheben bzw. auf Schlüssel mit Secret-Charakter beschränken, Platzhalter-
  Dateien ausnehmen – oder bei `env-wert` nach F8 sichern statt verwerfen. Entscheidung Mensch (berührt AK2.13b).
- [ ] [scripts/lib/content-guard.sh:36-43] **False Negatives bei der Env-Erkennung:** `API_TOKEN=s3cr3tvalue # prod` wird
  zu `s3cr3tvalue # prod` (nackter Wert trifft nicht), ebenso Leerzeichen am Zeilenende und `"wert" # c`; `KEY = value`
  wird von der Regex (Z. 38) ganz übersprungen. Schwächt die Schutzfunktion → in `/security-review` vertiefen.
- [ ] [scripts/lib/create-issue.sh:362-366] **Ablehnung des Herkunftsblocks verliert den Fund.** Steht z. B.
  `REPO_URL=https://github.com/acme/app` in `.env`, ist das Teilstring der PR-URL → Exit 3, der Skill soll Titel/Body
  umformulieren, kann den Treffer aber nicht beeinflussen. Widerspricht E45 (Herkunft fail-open). Vorschlag: abgelehntes
  Herkunftsfeld auf `unbekannt` setzen statt abzulehnen.
- [ ] [docs/factory/lessons/{testing,build-tooling,code-style,factory-workflow}.md:6-9, docs/factory/OPERATING.md:524-535]
  **Zuordnungsregel steht weiter als Kopie ohne Konsumenten-Fall (E43 „allein in git-workflow.md").** Lessons-Köpfe und
  OPERATING §5.1 schicken einen Agenten im Konsumenten nach `docs/factory/lessons/` statt zum Issue `lesson-vorschlag`. Der
  ältere Guard #27 AK3 in `run-tests.sh` erzwingt die Kopie in den Lessons-Köpfen sogar; der neue Drift-Guard
  (`factory-lock-91-tests.sh:311-313`) prüft nur Überschriften und die fünf Skills. Vorschlag: Köpfe und §5.1 auf einen
  Verweis „git-workflow.md → Fund-Ablage" kürzen, #27-AK3-Guard auf den Verweis umstellen.
- [ ] [scripts/checks/tests/factory-lock-91-tests.sh:101,132,145,164,175,180,198,259] **Aufruf achtmal kopiert, Kopien
  driften bereits:** nur `cfi_91` entfernt `GITHUB_REPOSITORY`, `cfi_env_91` setzt `BODY_91` nicht zurück. Vorschlag:
  `cfi_91` um durchgereichte Zusatz-Variablen erweitern (`env "$@"`).
- [ ] [scripts/lib/create-issue.sh:337-381] **`create_factory_issue` mischt fünf Ebenen (45 Zeilen),** Ablehnungs-Block
  doppelt (Z. 349-352 / 362-365). Vorschlag: `_cri_guard_or_reject <text> <root> <was>` und `_cri_herkunft <root>`
  herausziehen; Hauptfunktion = prüfen → Eigenbetrieb → Konsument.

## Nitpicks (optional)
- [ ] [scripts/lib/content-guard.sh:16] E-Mail-Regex trifft `git@github.com:owner/repo.git` und
  `noreply@anthropic.com` → Fund über SSH-Remotes oder zitierte Co-Authored-By-Zeilen wird abgelehnt. Allowlist erwägen.
- [ ] [scripts/lib/create-issue.sh:315] `shopt -u nullglob` schaltet bedingungslos ab – in einer gesourcten Lib den
  vorherigen Zustand sichern und wiederherstellen.
- [ ] [scripts/lib/create-issue.sh:355-357 + git-workflow.md „Ergebnis auswerten"] Im Eigenbetrieb bedeutet Exit 1
  „Anlage gescheitert", die Doku sagt zu Exit 1 „F8b … Fund vollständig auf stderr".
- [ ] [scripts/lib/create-issue.sh:370-371] Fehlt `yq`, lautet die Meldung „upstream.repo fehlt oder ist kein Slug" –
  irreführend (F8 greift korrekt).
- [ ] [scripts/checks/tests/factory-lock-91-tests.sh:286-298] Testlücken F8: mehrere passende `tasks/task-<id>-*.md`
  (→ F8b) und Titel mit `%`/`\`/führendem `-` (Kopfzeile + Duplikat-Prüfung). Code ist korrekt → `/test`.
- [ ] [scripts/checks/tests/factory-lock-91-tests.sh:194] Kopfkommentar von `reject_91` nennt vier Parameter, die
  Funktion nimmt fünf (`<secret>` fehlt).
- [ ] [scripts/checks/tests/factory-lock-91-tests.sh:222-224] Tests greppen den Quelltext von `pre-commit.sh`
  (`api_key|apikey`); den Verhaltensbeweis liefern schon Z. 244-252 samt Mutation → entfernen oder als Ergänzung kennzeichnen.
- [ ] [scripts/checks/tests/factory-lock-91-tests.sh:168] `grep -qF 'Label'` auf stderr ist zu schwach – konkreten Text
  der Degradations-Warnung prüfen.
- [ ] [scripts/checks/tests/factory-lock-91-tests.sh:269] Test und Lib rufen `date +%Y-%m-%d` getrennt auf – kann um
  Mitternacht kippen.
- [ ] [scripts/checks/tests/factory-lock-91-tests.sh:309 + run-tests.sh `FUND_RULE_HDR_91`] Überschrift
  „Fund-Ablage: Factory oder Projekt" doppelt gepflegt (beide schlagen bei Umbenennung rot an).
- [ ] [scripts/lib/create-issue.sh:300/314] Duplikat-Schlüssel `### <titel>` an zwei Stellen (printf/grep) – einmal
  definieren.
- [ ] [scripts/lib/content-guard.sh:20-25/50] `_cg_grep` liest `_CG_TEXT` über dynamischen Scope – als Argument
  übergeben macht die Abhängigkeit sichtbar.
- [ ] [docs/factory/lessons/factory-workflow.md:1898-1908, docs/factory/lessons/INDEX.md:173] Lesson „Kleinfunde an
  Factory-Dateien bei Änderungsverbot → Issue über ‚Zentraler Anlage-Weg'" ist durch die Ablage-Tabelle überholt (im
  Konsumenten: `create_factory_issue` mit `kleinfund`) – Satz mit Verweis auf „Fund-Ablage".
- [ ] [docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:1123] Nachtrag steht auf „Proposed"; die
  Nachträge zu #41/#66 setzen mit der Umsetzung „Accepted (Datum, umgesetzt in #…)" – vor dem Merge nachziehen.
- [ ] [docs/factory/adr/043-schwelle-fuer-autonome-issue-anlage.md:45] „alles andere → Sammeldatei" ohne Rückverweis
  auf ADR-063 E43 (Konsument: Issue `kleinfund`).
- [ ] [docs/factory/guidelines/git-workflow.md:155] „nur in `nothra/dev-factory`" – maßgeblich ist `upstream.repo`
  (überschreibbar); besser „nur im Factory-Repo (`upstream.repo`)".

**Out-of-Scope (abgelegt):** Tautologischer Mutationsbeleg `#27 AK4` (`run-tests.sh:8874-8875`, bestand vor dem PR) →
Kleinfund in `docs/factory/kleinfunde.md` („Mutationsbeleg `#27 AK4` ist eine Tautologie").

## Positives
- **Eine Quelle für das Credential-Muster:** `CONTENT_GUARD_CREDENTIAL_RE` speist Gate und Seam; eine echte Mutation
  belegt, dass eine Lib-Änderung beide gleich trifft. pre-commit Check 4 verhält sich unverändert.
- **E44-Delegation ohne Kopie:** `FACTORY_REPO` nur für den einen Aufruf; Idempotenz, Label-Degradation und
  `factory::`-Guard kommen aus `create_issue_idempotent`. Prüfung vor jedem Netz-/Dateizugriff (E47) sauber eingehalten.
- **F8 gegen Injection gehärtet:** `printf '%s'` + `    > `-Präfix je Zeile – keine offenen Checkboxen, keine
  Überschriften, Befehlssyntax nachweislich nicht ausgeführt; kein Doppel-Eintrag; F8b mit vollständigem Fund auf stderr.
- **Env-Werte bleiben unsichtbar:** nur Builtins + Prozess-Substitution, nie Prozessliste oder Ausgabe; Meldungen nennen
  nur die Kategorie.
- **Umgezogene Guards bleiben scharf:** nothra/tch-gastro-services#426 AK-C5/AK-L1 und #27 AK1-AK4 prüfen jetzt den
  Abschnitt in `git-workflow.md`, mit Mutationsbeleg für den umbenannten Abschnitt; Skills tragen nur Verweise.
- Gates: OWNERSHIP vollständig, `@import`-Kontext wächst nicht, Zwei-Suiten-Regel (ADR-064 D6) eingehalten,
  keine Herkunftsbegriffe außerhalb erlaubter Stellen.

## Empfehlung
NEEDS_REWORK

## Umsetzung (/implement, 2026-12-05)

Wichtig:
- W1 Env-Wert False Positives – **offen, Entscheidung Mensch** (berührt AK2.13b).
- W2 False Negatives – behoben: `_cg_env_line_value` erkennt `KEY = value`, ` # Kommentar`, Leerraum am Ende,
  `"wert" # c`; vier Tests + Negativfall „Kommentar ist kein Wert".
- W3 Herkunftsblock – behoben: Prüfung je Feld (`_cri_guarded_field`), abgelehntes Feld → `unbekannt` mit Warnung,
  kein Exit 3; Test mit Env-Wert in der PR-URL. ADR-063 E44/E45/E47 und `git-workflow.md` nachgezogen.
- W4 Regel-Kopien – behoben: Lessons-Köpfe (4) und OPERATING §5.1 verweisen nur noch auf „Fund-Ablage"; #27-Guards
  umgestellt (Kommando nur noch in FACTORY.md/git-workflow.md/kleinfunde.md, Verweis-Pflicht + Kopie-Verbot für die
  übrigen).
- W5 Test-Aufruf kopiert – behoben: `cfi_91 <repo> [NAME=wert … --] <args…>` für alle Aufrufe.
- W6 `create_factory_issue` – behoben: `_cri_content_ok`, `_cri_herkunft`, `_cri_create_upstream`; Hauptfunktion
  prüfen → Eigenbetrieb → Konsument.

Nitpicks behoben: nullglob-Zustand (+ Test mit Mutationsbeleg), Exit-1-Doku Eigenbetrieb, yq-Meldung,
`reject_91`-Kopf, Quelltext-Greps als Ergänzung markiert, Degradations-Text konkret, Datum über Mitternacht,
F8-Überschrift einmal definiert (`_cri_f8_heading`), `_cg_grep` mit Text-Argument, Lesson #427 + INDEX, ADR-043-Verweis,
`git-workflow.md` „nur im Factory-Repo (`upstream.repo`)". Dazu CHANGELOG `## Unreleased`.
Offen: E-Mail-Allowlist (mit W1 entscheiden), F8-Testlücken (→ `/test`), ADR-063-Status (nach W1),
Überschrift doppelt gepflegt (bewusst: zwei Prozesse, beide schlagen bei Umbenennung rot an).
