# Task 104: content-guard-token-formate

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Inhaltsprüfung (`scripts/lib/content-guard.sh`, Seam `create_factory_issue`) erkennt präzise Credential-Formate
(GitHub-/Anthropic-/OpenAI-/AWS-/Slack-Token, Private-Key-Kopfzeilen, Bearer-Header) in Gate und Seam, unquotierte
Schlüsselwort-Zuweisungen nur im Seam, und gleicht Env-Werte zusätzlich mit dem Haupt-Worktree ab (Meldung, wenn keine
Env-Datei da ist). Erledigt #104 und #95 gemeinsam. Spec: `docs/specs/spec-104-content-guard-token-formate.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] **AK104.1** GitHub-Token (ghp_/gho_/ghu_/ghs_/ghr_/github_pat_ + Mindestlänge) abgelehnt
- [x] **AK104.2** sk-ant-/sk-/AWS-Key-ID/Slack-Token abgelehnt
- [x] **AK104.3** PEM-Kopfzeile privater Schlüssel abgelehnt, PUBLIC KEY/CERTIFICATE nicht
- [x] **AK104.4** Bearer + Literalwert abgelehnt, Variablen/Platzhalter nicht
- [x] **AK104.5** bloße Erwähnung eines Präfixes bleibt erlaubt (Texte #104/#95)
- [x] **AK104.6** pre-commit-Check 4 trifft präzise Formate aus derselben Quelle
- [x] **AK104.7** bisherige Kategorien und #91-Tests unverändert grün
- [x] **AK104.8** Seam: unquotierte/neue Schlüsselwort-Zuweisungen abgelehnt
- [x] **AK104.9** Seam: keine Fehlalarme bei Teilwörtern, $- und <-Werten
- [x] **AK104.10** pre-commit bleibt bei unquotierten Zuweisungen still
- [x] **AK104.11** Herkunftsfelder mitgeprüft, normaler PR-Link erlaubt
- [x] **AK104.12** Env-Abgleich bezieht Haupt-Worktree ein
- [x] **AK104.13** Hinweis auf stderr genau einmal je Aufruf, wenn keine Env-Datei
- [x] **AK104.14** kein Git-Repo → nur übergebene Wurzel, kein Abbruch
- [x] **AK104.15** Env-Werte des Haupt-Worktrees nie in Prozessliste/Ausgabe
- [x] **AK104.16** Fixtures synthetisch, zur Laufzeit zusammengesetzt; Check 4 grün
- [x] **AK104.17** Mutationsbelege je Format, unquotierter Regel und Fallback
- [x] **AK104.18** ADR-063-Nachtrag (E46 präzisiert) und Kopfkommentar content-guard.sh
- [x] **FS104.1** grep-Fehler → pruefung-fehlgeschlagen
- [x] **FS104.2** unlesbare Env-Datei im Haupt-Worktree → pruefung-fehlgeschlagen
- [x] **FS104.3** bash 3.2 / GNU- und BSD-grep, kein PCRE
- [x] **FS104.4** mehrere Treffer → genau eine Kategorie, Reihenfolge wie heute

## Technische Notizen
ADR-063 Nachtrag 2026-12-07, **E60–E66** (Implementierungs-Hinweise dort):
- Zwei Konstanten in `content-guard.sh`: `CONTENT_GUARD_CREDENTIAL_RE` (gemeinsam: alte quotierte Regel + präzise Formate,
  E61) und `CONTENT_GUARD_SEAM_CREDENTIAL_RE` (nur `content_guard_check`, E62). `pre-commit.sh`: Muster-Bezug
  unverändert; Check 4 prüft eine Diff-Kopie mit Leerzeichen hinter dem führenden `+`, damit Token in Spalte 1
  treffen (E66).
- Ganzes Muster weiter `grep -iE` (Präfixe nicht case-sensitiv, E61); linke Grenze `(^|[^A-Za-z0-9_-])` statt `\b`.
- Env-Fallback: `_cg_env_roots` über `git worktree list --porcelain` (E63); Hinweis einmal je Aufruf in
  `create_factory_issue` über `content_guard_env_files` (E64).
- Tests: Werte zur Laufzeit aus Teilen, kein vollständiger Wert als Literal; Drift-Guard Seam-Konstante nicht in
  pre-commit (E65).

**Umsetzung (`/implement`, 2026-12-07):**
- Tests: neue Gruppe `scripts/checks/tests/factory-lock-104-tests.sh` (165 Assertions; der Glob der Suite nimmt sie auf,
  `OWNERSHIP.md` deckt sie über `scripts/checks/tests/**`). Belege: macOS (bash 3.2, BSD-grep) und Linux-Container
  (GNU-grep) grün; Factory-Suite 3496/0, Projekt-Suite 496/0, #91-Gruppe unverändert 109/0.
- Je Format eine Lib-Konstante `_CG_FMT_*`: die Mutationsbelege ersetzen genau eine davon (statt Muster-Textsuche).
- `CONTENT_GUARD_CREDENTIAL_RE` ist als Ganzes geklammert – Check 4 stellt `^\+.*` voran, sonst gälte das nur für die
  erste Alternative (Test: entfernte Token-Zeile blockiert nicht).
- **Abweichung von E62 (in ADR-063 E62 nachgetragen):** linke Grenze der Seam-Regel `(^|[^A-Za-z0-9_.{-])` statt
  `(^|[^A-Za-z0-9])` – sonst wäre `_` selbst Grenze und `Bearer ${OTEL_TOKEN:-REPLACE_ME}` (AK104.4) träfe.
- Bearer-Ziffernpflicht ohne Lookahead: `_cg_digit_run_re` erzeugt je Ziffernposition eine Alternative
  (`K{p}[0-9]K{19-p}`, dazu `K{19,}[0-9]`); die Konstante bleibt eine Zeile, der Mutationsbeleg ersetzt sie wie die übrigen.
- Konstante `_CG_FMT_PEM_KEY` statt `…PRIVATE_KEY`: die Zuweisung `_CG_FMT_PRIVATE_KEY='…'` traf selbst die quotierte
  Schlüsselwort-Regel und blockierte den eigenen Commit (Kandidat für `/codify`).

## Offene Fragen
- [x] Unquotierte Schlüsselwort-Regel auch im pre-commit-Check 4? → nein, nur im Seam (Ralf, 2026-12-07)
- [x] Env-Fallback? → Haupt-Worktree + Meldung, keine Unterverzeichnisse (Ralf, 2026-12-07)
- [x] Präfix-Formate case-sensitiv? → in `/architecture` entschieden (siehe Technische Notizen)
- [x] Token in Spalte 1 übersieht Check 4 (`^\+` verbraucht das `+`, kein Lookbehind)? → Option 1: Check 4 prüft
  eine Diff-Kopie mit `+` → `+ `, Muster bleibt; ADR-063 E66 (Ralf, 2026-12-07)
- [x] Review R1: Bearer-Wert mit Ziffernpflicht (AK104.4)? → **ja**, Wert muss mindestens eine Ziffer enthalten
  (Ralf, 2026-12-07)
- [x] Review R1: `sk-proj-`/`sk-svcacct-` mit erkennen (AK104.2)? → **ja**, optionales Segment vor dem Wert
  (Ralf, 2026-12-07)
- [x] Review R1: quotierte Schlüssel (JSON/Python) in der Seam-Regel (AK104.8)? → **ja, in diesem PR**, mit Test und
  Mutationsbeleg (Ralf, 2026-12-07)
- [x] Review R1: Out-of-Scope-Issue „weitere Credential-Formate"? → **vorläufig nicht anlegen** (Ralf, 2026-12-07)

## Review-Findings
<!-- Wird durch /review befüllt -->
- Runde 1 (2026-12-07): **NEEDS_REWORK**, 0 kritisch, 8 wichtig, 15 Nitpicks – Details `tasks/review-104.md`.
  Entscheidung Mensch offen: Bearer-Wert mit Ziffernpflicht (AK104.4), `sk-proj-`/`sk-svcacct-` (AK104.2),
  JSON-quotierte Schlüssel in der Seam-Regel (AK104.8). Out-of-Scope-Issue „weitere Credential-Formate" nicht
  angelegt (Freigabe fehlte).
  → Entscheidungen Mensch (2026-12-07): alle drei Präzisierungen umsetzen (Tests + Mutationsbelege, Spec/ADR
  nachziehen); Out-of-Scope-Issue vorläufig nicht anlegen. Siehe „Offene Fragen".
- Nacharbeit `/implement` (2026-12-07): CHANGELOG-Eintrag, ADR-063-Nachtrag konsistent (Konsequenzen nennen
  `pre-commit.sh`, E63-Funktionsnamen, Status E66, Vorwärtsverweis E46, qualifiziertes F441.3), E66-Mutationsbeleg mit
  Vorbedingung und Positiv-Gegenprobe. Die neue Gegenprobe fand einen echten Defekt: Die Mutante war kaputt, weil
  bash die Anführungszeichen im Ersatzteil von `${var//…/"…"}` wörtlich übernahm. Behoben über Variablen. sed-Locale:
  Ein Abbruch ist auf macOS nicht reproduzierbar (Test mit Latin-1-Byte auch ohne `LC_ALL=C` grün), `LC_ALL=C`
  bleibt als Absicherung, der Test bleibt als Regressionsschutz. Test-Helfer teilen bleibt für `/refactor`.
- Nacharbeit `/implement` (2026-12-07), Entscheidungen Mensch umgesetzt: `_CG_FMT_SK` mit optionalem Segment
  (`sk-proj-`/`sk-svcacct-`), `_CG_FMT_BEARER` verlangt eine Ziffer im Wert, Seam-Regel erlaubt ein Anführungszeichen
  hinter dem Schlüssel (`_CG_SEAM_KEY_QUOTE`, JSON/Python). Je Regel Tests und ein Mutationsbeleg (Stand davor →
  Test rot). Spec AK104.2/.4/.8, ADR-063 E61/E62 und CHANGELOG nachgezogen. Gruppe jetzt 192/0 (macOS).
  Bewusst nicht geändert: ein quotierter Wert, der mit `$` beginnt (`"token": "$GH_TOKEN"`), trifft weiterhin, wie
  schon vor #104 bei `token = "…"` (quotierte Werte schließen `$` nie aus) – Kandidat für `/review`.
- Runde 2 (2026-12-07): **NEEDS_REWORK**, 0 kritisch, 1 wichtig, 5 Nitpicks (neu, mit R2 markiert in
  `tasks/review-104.md`); Gruppe 192/0. Wichtig: Der quotierte Zweig der Seam-Regel soll `$`/`<` am Wertanfang
  ausschließen, so wie es AK104.9 verlangt (`"password": "<…>"`, `token: "${{ … }}"`). Die quotierte Gate-Regel bleibt
  unverändert (AK104.7), E62 und AK104.9 werden nachgezogen. Circuit Breaker 2/3.
- Nacharbeit `/implement` (2026-12-07, R2): neue Konstante `_CG_SEAM_QUOTED_VALUE` (`['"][^'"$<][^'"]{7,}['"]`), Tests
  für `"…"`/`'…'` mit `$` und `<` sowie `token: "${{ … }}"`, Mutationsbeleg (Stand davor → Test rot) mit Vorbedingung,
  dass die Mutante die Konstante tatsächlich ersetzt (ohne sie wäre der Beleg schon vor der Konstante grün gewesen).
  Spec AK104.9, ADR-063 E62 und CHANGELOG nachgezogen, CHANGELOG-Umbruch (R2-Nitpick) behoben. Gruppe 199/0 (macOS).
- Runde 3 (2026-12-07): **APPROVED**, 0 kritisch, 0 wichtig offen, 1 neuer Nitpick (R3: AK104.9 nennt die Ausnahme
  der quotierten Gate-Regel mit `=` nicht). Gruppe 199/0. Circuit Breaker 3/3 erreicht. „Test-Helfer teilen" bleibt
  für `/refactor`.

## Test-Notizen
- `/test` (2026-12-07): Keine Lücken. Jedes AK104.1–17 und FS104.1–4 ist durch mindestens einen Test belegt (AK104.18 ist
  Doku); Formate tabellengetrieben (Grenzfälle Länge, Bearer-Ziffer, Platzhalter, Teilwörter), je Regel ein Mutationsbeleg.
  Keine Test-Änderung nötig. Gruppe `factory-lock-104-tests` 199/0, Factory-Suite im Container (factory-suite-gate)
  3530/0, `bash -n` über alle `*.sh` grün. Keine Coverage-Schwelle konfiguriert (Bash-Repo).

## Test-Notizen
- `/test` (2026-12-07): Jedes AK104.1–17 und FS104.1–4 hat Tests (AK104.18 ist Doku). Lücke geschlossen: Untergrenzen je
  Format (GitHub, `github_pat_`, `sk-ant-`, `sk-`, `sk-proj-`, Slack; Seam-Wert 8 vs. 7 Zeichen) jeweils „genau Minimum
  trifft, eins weniger nicht". Gruppe 213/0, Factory-Suite 3544/0 (macOS). Coverage-Schwelle entfällt (Bash, keine
  Coverage-Messung). Projekt-Suite nicht neu gelaufen, da kein Projektcode berührt.

## Refactoring-Notizen
- `/refactor` (2026-12-08), kein neues Verhalten, Gruppe vorher und nachher 213/0: überlangen Kommentar an `diff_check`
  (`pre-commit.sh`) umgebrochen; in `factory-lock-104-tests.sh` die dreifach duplizierte Repo-Initialisierung in
  `git_init_104` zusammengeführt und `rep_104` zu den übrigen Helfern gestellt. `content-guard.sh` unverändert
  (Funktionen klein, je Format eine benannte Konstante, keine Duplikate).
- Bewusst nicht gemacht: Test-Helfer (`rejects_104`, `mutant_104` …) in `tests/lib/` auslagern – es gibt nur einen
  Verwender, das wäre Vorrat ohne Duplikat (Kandidat, sobald eine zweite Gruppe sie braucht).

## Security-Notizen
- `/security-review` (2026-12-08): **PASSED**, 0 kritisch, 0 wichtig, 4 Hinweise – Details `tasks/security-104.md`.
  Hinweis `LC_ALL=C` für grep (unverifiziert) als Kleinfund in `docs/factory/kleinfunde.md` abgelegt; die übrigen
  Hinweise sind bewusste Heuristik-Grenzen oder vorbestehend, kein Issue.

## Codify-Notizen
- `/codify` (2026-12-08): eine Lesson in `lessons/testing.md` (Mutationsbeleg-Vorbedingung, Zweig-Negativfälle,
  Bezeichner-Selbsttreffer), Report `tasks/codify-104.md`.

## PR-Shepherd-Notizen
- PR-Shepherd 2026-12-08: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

## PR-Shepherd-Notizen
- PR-Shepherd 2026-12-08: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `feature/104-content-guard-token-formate`
Erstellt: 2026-12-07 00:12
