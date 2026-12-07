# Spec: Inhaltsprüfung erkennt Token-Formate, unquotierte Werte und fehlende Env-Dateien

> Fasst **#104** (Fund F441.3 aus nothra/tch-gastro-services#441, PR nothra/tch-gastro-services#458) und **#95**
> (Security-Review zu #91, Hinweise H2/H3 in `tasks/security-91.md`) in einer Task zusammen. Grundlage:
> [ADR-063](../factory/adr/063-factory-eigenes-repo-vendored-manifest.md) Nachtrag 2026-12-05, E46 (eine
> Heuristik-Quelle), und [spec-91](spec-91-factory-funde-ins-factory-repo.md) AK2.13a/AK2.13b. Neue Kriterien
> heißen AK104.x.

## Kontext

Seit v0.10.0 legen Konsumenten Factory-Funde über `create_factory_issue` (`scripts/lib/create-issue.sh`) direkt im
**öffentlichen** Repo `nothra/dev-factory` an. Davor steht die Inhaltsprüfung `content_guard_check`
(`scripts/lib/content-guard.sh`); dieselbe Credential-Heuristik (`CONTENT_GUARD_CREDENTIAL_RE`) nutzt der
pre-commit-Check 4.

Die Heuristik trifft heute nur `<password|secret|api_key|apikey|private_key> = "<≥ 8 Zeichen>"` – mit einem dieser
Schlüsselwörter **und** mit Anführungszeichen. Bei der F441.3-Probe hätte ein Fund-Text mit einem unquotierten
GitHub-Token (`token=` + Wert mit Präfix `ghp_`) die Prüfung bestanden und wäre öffentlich geworden; E-Mail und
`password = "…"` wurden korrekt abgelehnt. Außerdem entfällt der Env-Abgleich ohne jede Meldung, wenn im aktuellen
Worktree keine `.env*` liegt (z. B. `FACTORY_WT_SKIP_COPY=1` oder `.env` nicht in `start_work.copy_files`).

## Begriffe

- **Präzise Formate:** Credential-Formate mit festem, kaum verwechselbarem Aufbau (Token-Präfix + Mindestlänge,
  Private-Key-Kopfzeile, Bearer-Header mit Literalwert). Sie gelten **überall**, wo die Heuristik gilt: im Fund-Seam
  und im pre-commit-Check 4.
- **Schlüsselwort-Zuweisung, unquotiert:** `<schlüssel>` + `=` oder `:` + Wert ohne Anführungszeichen. Unscharf
  (trifft Testzeilen wie `password=geheim-24`), deshalb gilt sie **nur im Fund-Seam** (Entscheidung Ralf,
  2026-12-07), wo der Text Prosa ist und vom Skill umformuliert werden kann.
- **Haupt-Worktree:** der ursprüngliche Clone (erster Eintrag von `git worktree list`); bei einem Lauf ohne
  zusätzlichen Worktree ist er identisch mit dem aktuellen.

## Scope

**Inbegriffen:**
- Präzise Formate in der gemeinsamen Credential-Heuristik (Seam **und** pre-commit-Check 4)
- Unquotierte Schlüsselwort-Zuweisungen und erweiterte Schlüsselwörter (`token`, `auth` …) nur im Fund-Seam
- Env-Abgleich zusätzlich gegen die `.env*` des Haupt-Worktrees; sichtbare Meldung, wenn keine Env-Datei da ist
- Self-Tests mit synthetischen, zur Laufzeit zusammengesetzten Werten und Mutationsbelegen
- ADR-063-Nachtrag: E46 präzisiert (zweistufige Heuristik, Env-Fallback)
- Kopfkommentar von `content-guard.sh` passend zum neuen Verhalten

**Nicht inbegriffen:**
- Entropie-basierte Erkennung beliebiger Zufallsstrings
- Env-Dateien in Unterverzeichnissen
- Weitere Formate (JWT, Passwörter in Verbindungs-URLs, Cloud-Keys außer AWS-Key-ID) – bei Bedarf eigenes Issue
- Verschärfung der quotierten Schlüsselwort-Regel im pre-commit-Check 4 (bleibt wie heute)
- Durchsuchen der Git-Historie oder bereits angelegter Issues
- Eigenes Token für die Fund-Anlage (→ #103)

## Akzeptanzkriterien

> Alle Belege offline; `gh` als Stub, der Aufrufe protokolliert. „Abgelehnt" heißt: `content_guard_check` gibt 1
> zurück und schreibt die Kategorie `credential` auf stdout; `create_factory_issue` sendet nichts, speichert nichts und
> endet mit Exit 3 (wie AK2.13a). Meldungen nennen nur die Kategorie, nie den Treffer.

### Präzise Formate (Seam und pre-commit-Check 4)

- [ ] **AK104.1 · GitHub-Token** GIVEN ein Text enthält einen Wert mit Präfix `ghp_`, `gho_`, `ghu_`, `ghs_` oder
  `ghr_` gefolgt von mindestens 30 Zeichen aus `[A-Za-z0-9]`, oder mit Präfix `github_pat_` gefolgt von mindestens
  30 Zeichen aus `[A-Za-z0-9_]` – quotiert, unquotiert, nach `token=`, nach `:` oder frei im Fließtext WHEN
  `content_guard_check` läuft THEN wird er abgelehnt (`credential`). Je Präfix ein Testfall.
- [ ] **AK104.2 · Weitere Token-Präfixe** GIVEN ein Text enthält `sk-ant-` + ≥ 20 Zeichen aus `[A-Za-z0-9_-]`,
  `sk-` + optional ein Segment aus Kleinbuchstaben mit `-` (OpenAI `sk-proj-`, `sk-svcacct-`; Präzisierung Review R1,
  Entscheidung Mensch 2026-12-07) + ≥ 20 Zeichen aus `[A-Za-z0-9]`, eine AWS-Key-ID (`AKIA` + genau 16 Zeichen aus `[A-Z0-9]`, an
  Wortgrenzen) oder ein Slack-Token (`xoxb-`, `xoxp-`, `xoxa-`, `xoxr-`, `xoxs-` + ≥ 10 Zeichen aus `[A-Za-z0-9-]`)
  WHEN `content_guard_check` läuft THEN wird er abgelehnt. Je Format ein Testfall.
- [ ] **AK104.3 · Private Keys** GIVEN ein Text enthält eine PEM-Kopfzeile für einen privaten Schlüssel – fünf
  Bindestriche, `BEGIN`, optional eine Art (z. B. `RSA`, `EC`, `OPENSSH`, `ENCRYPTED`), `PRIVATE KEY`, fünf
  Bindestriche WHEN `content_guard_check` läuft THEN wird er abgelehnt – auch ohne Schlüsselinhalt dahinter.
  PEM-Kopfzeilen für `PUBLIC KEY` und `CERTIFICATE` werden nicht abgelehnt. (Diese Spec nennt die Kopfzeile bewusst
  nicht wörtlich; auch Tests setzen sie zur Laufzeit zusammen, AK104.16.)
- [ ] **AK104.4 · Bearer-Header** GIVEN ein Text enthält `Bearer` (Großschreibung egal, z. B. nach `Authorization:`)
  gefolgt von einem Literalwert aus mindestens 20 Zeichen aus `[A-Za-z0-9._~+/=-]`, darunter mindestens eine Ziffer
  WHEN `content_guard_check` läuft THEN wird er abgelehnt. `Bearer $TOKEN`, `Bearer ${OTEL_TOKEN:-REPLACE_ME}` und
  `Bearer <token>` werden nicht abgelehnt, ebenso wenig ein Wert ohne Ziffer (Prosa wie „Bearer
  Authentifizierungsschema", Doku-Platzhalter aus Großbuchstaben und Bindestrichen; Präzisierung Review R1,
  Entscheidung Mensch 2026-12-07).
- [ ] **AK104.5 · Erwähnung ohne Wert bleibt erlaubt** GIVEN ein Text nennt nur ein Präfix oder Format ohne
  vollständigen Wert (z. B. „Präfix `ghp_`", „`github_pat_…`", „AWS-Key-IDs beginnen mit `AKIA`", „ein
  `sk-ant-`-Schlüssel") – so wie die Texte von #104 und #95 WHEN `content_guard_check` läuft THEN wird nichts
  abgelehnt. Beleg: Titel und Body von #104 und #95 (sinngemäß als Fixture) bestehen die Prüfung.
- [ ] **AK104.6 · Gate und Seam gleich** GIVEN eine gestagte Diff-Zeile mit einem Wert nach AK104.1–AK104.4 WHEN
  `scripts/checks/pre-commit.sh` läuft THEN schlägt Check 4 fehl („Mögliche hardkodierte Credentials"). Die präzisen
  Formate stehen an genau **einer** Stelle in `content-guard.sh`; pre-commit bezieht sie von dort (E46 bleibt für
  diesen Teil unverändert; der bestehende Drift-Guard aus #91 deckt das neue Muster mit ab).
- [ ] **AK104.7 · Bisheriges bleibt** GIVEN `password = "…"` (≥ 8 Zeichen, quotiert) bzw. eine E-Mail-Adresse bzw.
  ein Env-Wert WHEN geprüft wird THEN wird wie bisher mit `credential` bzw. `email` bzw. `env-wert` abgelehnt; alle
  vorhandenen Tests aus #91 bleiben grün, ohne dass ihre Erwartungen geändert werden.

### Unquotierte Schlüsselwort-Zuweisungen (nur Seam)

- [ ] **AK104.8 · Unquotiert und neue Schlüsselwörter** GIVEN der Text an `create_factory_issue` enthält
  `<schlüssel>` + optional Leerraum + `=` oder `:` + optional Leerraum + einen Wert aus mindestens 8 Zeichen ohne
  Anführungszeichen, und der Schlüssel ist (Großschreibung egal) eines der Wörter `password`, `passwd`, `secret`,
  `token`, `auth`, `api_key`, `apikey`, `private_key`, `access_key`, `credential` oder endet auf `_`/`-`/`.` + eines
  dieser Wörter (z. B. `GITHUB_TOKEN`, `db-password`, `client.secret`) WHEN `content_guard_check` läuft THEN wird
  abgelehnt (`credential`). Ebenso dieselben Schlüssel mit quotiertem Wert (≥ 8 Zeichen) und Schlüssel in
  Anführungszeichen wie in JSON oder Python (`"passwd": "…"`, `'token': '…'`; Präzisierung Review R1, Entscheidung
  Mensch 2026-12-07).
- [ ] **AK104.9 · Keine Fehlalarme durch Schlüssel-Teilwörter und Verweise** GIVEN der Schlüssel enthält ein
  Schlüsselwort nur als Teilwort, das nicht am Ende hinter einem Trenner steht (`author: …`, `tokens_used=12345678`,
  `authority=…`), oder der Wert beginnt mit `$` oder `<` – unquotiert oder in Anführungszeichen (`token=$GH_TOKEN`,
  `password: <hier eintragen>`, `"password": "<hier eintragen>"`, `token: "${{ … }}"`; Präzisierung Review R2) WHEN
  `content_guard_check` läuft THEN wird nicht abgelehnt.
- [ ] **AK104.10 · pre-commit bleibt bei unquotiert still** GIVEN eine gestagte Diff-Zeile `password=geheim-24`
  bzw. `GITHUB_TOKEN=actions-token-24` (unquotiert, kein präzises Format) WHEN `scripts/checks/pre-commit.sh` läuft
  THEN schlägt Check 4 **nicht** an.
- [ ] **AK104.11 · Herkunftsfelder mitgeprüft** GIVEN ein Herkunftsfeld (Projekt-Slug, Task-ID, PR-Link) trifft
  AK104.1–AK104.4 oder AK104.8 WHEN der Herkunftsblock gebaut wird THEN steht das Feld als `unbekannt` im Block und
  stderr nennt Feld und Kategorie (E45 unverändert); ein normaler PR-Link `https://github.com/<owner>/<repo>/pull/<n>`
  wird nicht abgelehnt.

### Env-Abgleich (nur Seam)

- [ ] **AK104.12 · Haupt-Worktree einbezogen** GIVEN `create_factory_issue` läuft in einem zusätzlichen Worktree
  ohne `.env*` und im Haupt-Worktree liegt eine `.env` mit einem Secret-Schlüssel-Wert (≥ 8 Zeichen, Regeln aus
  AK2.13b) WHEN der Text diesen Wert enthält THEN wird mit `env-wert` abgelehnt und nichts gesendet. Liegen Env-Dateien
  in beiden Wurzeln, zählen beide.
- [ ] **AK104.13 · Meldung statt stillem Wegfall** GIVEN weder der aktuelle noch der Haupt-Worktree hat eine
  zählende Env-Datei (Platzhalter `.env.example/.sample/.template/.dist` zählen nicht) WHEN `create_factory_issue`
  läuft THEN steht auf stderr **genau einmal je Aufruf** ein Hinweis, dass der Env-Abgleich entfällt (ohne
  Dateiinhalte); die Anlage läuft weiter (Exit wie ohne Hinweis).
- [ ] **AK104.14 · Kein Git-Repo, kein Abbruch** GIVEN die geprüfte Wurzel ist kein Git-Worktree oder `git` ist
  nicht ermittelbar WHEN `content_guard_check` läuft THEN wird nur die übergebene Wurzel abgeglichen, ohne Fehler und
  ohne Ablehnung allein deshalb.
- [ ] **AK104.15 · Werte bleiben geheim** GIVEN Env-Werte aus dem Haupt-Worktree WHEN abgeglichen wird THEN gelangen
  sie weder in die Prozessliste noch in eine Ausgabe (Regel aus E46 gilt unverändert auch für die zweite Wurzel).

### Tests und Doku

- [ ] **AK104.16 · Synthetische Fixtures** GIVEN die neuen Testfälle WHEN sie im Repo stehen THEN enthält keine
  getrackte Datei einen vollständigen Wert nach AK104.1–AK104.4 als Literal: die Testwerte werden zur Laufzeit aus
  Teilen zusammengesetzt und sind erkennbar unecht (z. B. Wiederholungen von `X0`). Beleg: der pre-commit-Check 4
  mit dem neuen Muster ist auf dem Feature-Branch grün; kein Secret-Scanner / keine Push-Protection schlägt an.
- [ ] **AK104.17 · Mutationsbelege** GIVEN die neuen Muster WHEN je präzisem Format (AK104.1–AK104.4), für die
  unquotierte Regel (AK104.8) und für den Haupt-Worktree-Fallback (AK104.12) die zuständige Stelle mutiert wird
  THEN wird der jeweilige Test rot (Muster wie im #91-Test `mut_word_91`).
- [ ] **AK104.18 · ADR-Nachtrag** GIVEN die Entscheidungen dieser Spec WHEN die Task abgeschlossen ist THEN hat
  ADR-063 einen Nachtrag, der E46 präzisiert: präzise Formate gemeinsam für Gate und Seam, unquotierte
  Schlüsselwort-Regel nur im Seam (mit Begründung), Env-Abgleich mit Haupt-Worktree und Meldung. Der Kopfkommentar
  von `content-guard.sh` beschreibt das neue Verhalten.

## Fehlerszenarien

- [ ] **FS104.1** `grep` scheitert bei einem der neuen Muster (z. B. ungültige Regex auf einer Plattform) →
  `pruefung-fehlgeschlagen`, nichts gesendet (fail-closed, wie heute).
- [ ] **FS104.2** Env-Datei im Haupt-Worktree vorhanden, aber nicht lesbar → `pruefung-fehlgeschlagen`, nichts
  gesendet (wie bei einer unlesbaren Datei im aktuellen Worktree).
- [ ] **FS104.3** Muster läuft unter bash 3.2 (macOS) und GNU/BSD-`grep` gleich; kein PCRE (`grep -P`), keine
  Rückwärtsreferenzen.
- [ ] **FS104.4** Text mit mehreren Treffern verschiedener Kategorien → genau eine Kategorie auf stdout, Reihenfolge
  wie heute (`credential` vor `email` vor `env-wert`).

## Offene Fragen

- [x] Gilt die unquotierte Schlüsselwort-Regel auch im pre-commit-Check 4? → **Nein, nur im Fund-Seam**
  (Ralf, 2026-12-07).
- [x] Wie weit geht der Env-Fallback? → **Haupt-Worktree einbeziehen + Meldung auf stderr**, keine Unterverzeichnisse
  (Ralf, 2026-12-07).
- [x] Präfix-Formate case-sensitiv oder wie heute mit `grep -i`? → **wie heute `grep -iE`** für das ganze Muster
  (Factory-ADR-063 E61, `/architecture` 2026-12-07).

## Herkunft der Kriterien

| Quelle | AK |
|--------|----|
| #104 Vorschlag 1 (Präfixe, PEM) | AK104.1–AK104.3, AK104.5 |
| #104 Vorschlag 2 (`token`/`auth`, unquotiert, Abstimmung mit Check 4) | AK104.6, AK104.8–AK104.10 |
| #104 Vorschlag 3 / #95 (Tests, synthetische Fixtures, Mutationsbelege) | AK104.16, AK104.17 |
| #95 H2 (Bearer) | AK104.4 |
| #95 H3 (Env-Fallback) | AK104.12–AK104.15 |
| spec-91 AK2.13a/b, E45, E46 | AK104.7, AK104.11, AK104.18 |
