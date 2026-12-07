# Security Review: Task 104

> Gegenstand: `git diff origin/main...HEAD` – Kern `scripts/lib/content-guard.sh`, `scripts/lib/create-issue.sh`,
> `scripts/checks/pre-commit.sh` (Check 4), Tests `scripts/checks/tests/factory-lock-104-tests.sh`.
> Threat Surface: lokales Bash-Werkzeug; die Inhaltsprüfung ist selbst ein Control gegen das **versehentliche**
> Übertragen von Credentials (Issue-Seam ins öffentliche Factory-Repo, Commits). Ein Angreifer, der die Prüfung
> absichtlich umgeht, ist nicht das Bedrohungsmodell – er schreibt den Text ja selbst.
> Verifikation: Testgruppe `factory-lock-104-tests.sh` lokal gelaufen (213 grün, 0 rot, ~15 s).

## Kritische Findings (Blocker)
- keine

## Wichtige Findings
- keine

## Hinweise
- [ ] [Umgehung/Heuristik] `scripts/lib/content-guard.sh:56` (`_CG_LEFT_EDGE`): Die linke Grenze `(^|[^A-Za-z0-9_-])`
  braucht ein *gültiges* Zeichen vor dem Token. Unter GNU-grep in einer UTF-8-Locale trifft eine negierte Klasse kein
  ungültiges Byte. Ein Token direkt hinter einem solchen Byte (Latin-1-Text) könnte deshalb durchrutschen. Das ist nicht
  verifiziert (Probeaufrufe waren in dieser Sitzung nicht freigegeben) und braucht ungewöhnliche Eingaben. Kein Risiko für
  versehentliche Leaks in UTF-8- oder ASCII-Texten. Optionale Härtung: grep in `_cg_grep` und `diff_check` unter
  `LC_ALL=C` laufen lassen. Die Muster sind reine ASCII-Klassen, die Semantik bliebe gleich.
- [ ] [Heuristik-Grenzen, bewusst] Ein Bearer-Wert ohne Ziffer, ein über einen Zeilenumbruch geteiltes Token,
  AWS-Temporärschlüssel (`ASIA…`), Tokens in Binärdateien (`git diff` zeigt nur „Binary files differ") und Secrets in
  Unterverzeichnis-`.env`s werden nicht erkannt. Das ist durch die Spec gedeckt (Entscheidung Mensch 2026-12-07,
  AK104.4/E63) bzw. war schon vorher so. Keine Regression.
- [ ] [Sensitive Data Handling] `scripts/checks/pre-commit.sh:174`: Der zusätzliche Here-String
  (`sed … <<< "$STAGED_DIFF"`) legt unter bash 3.2 wie die bestehenden Here-Strings kurz eine Temp-Datei mit dem Diff
  an. bash erzeugt sie mit Modus 0600 und löscht sie sofort wieder. Das Muster ist dasselbe wie vor der Änderung, es
  kommt kein neues Risiko dazu.
- [ ] [Robustheit] `scripts/lib/content-guard.sh:122–126` (`_cg_env_roots`): Ein Haupt-Worktree-Pfad mit Zeilenumbruch
  wird nicht richtig aus der Porcelain-Ausgabe gelesen. Ein gescheiterter `cd -P` lässt dann nur die Wurzel prüfen,
  wie AK104.14 es vorsieht. Das ist praktisch irrelevant und kein Eingriffspunkt für Injection: der Pfad wird nur
  gequotet an `cd`/`[ -f ]` übergeben, nie ausgeführt.

## Geprüfter Katalog
| # | Punkt | Ergebnis |
|---|-------|----------|
| 1 | Command-/Argument-Injection | ✓ Alle Werte stehen in Anführungszeichen, `_cg_grep` übergibt die Muster hinter `--`. Text mit führendem `-` geht über einen Here-String an grep, nie als argv. Worktree-Pfade sind absolut und gequotet, `unset GIT_DIR GIT_WORK_TREE` steht in einer Subshell. Kein `eval`. |
| 2 | AK104.15 Env-Werte geheim | ✓ Gelesen wird nur mit Builtins (`read`, Parameterexpansion), `_cg_env_line_value` läuft in einer Command-Substitution ohne exec. Die Werte gehen per Prozess-Substitution an `grep -F -f` (argv enthält nur `/dev/fd/N`). Keine Temp-Datei für Werte. An `tr` geht über eine Pipe nur der Schlüsselname. Ein Test belegt, dass stderr den Wert nicht enthält (`:411`). |
| 3 | Fail-closed | ✓ grep-Fehler ergibt `pruefung-fehlgeschlagen` (FS104.1, per Mutation getestet). Eine unlesbare `.env` im Haupt-Worktree wird abgelehnt (FS104.2, getestet). Scheitert `sed` in Check 4, gilt `check_rc=2` und `check_not_runnable`. Kein Git: nur die Wurzel (AK104.14, gewollt fail-open). Ein TOCTOU-Fenster zwischen `_cg_env_readable` und dem Lesen ist praktisch nicht ausnutzbar. Case: `-i`. CRLF: `\r` wird bei Env-Zeilen entfernt. Spalte 1 im Diff: über `sed 's/^+/+ /'` gelöst (E66, getestet). |
| 4 | ReDoS/Performance | ✓ POSIX-ERE ohne Rückwärtsreferenzen. GNU-grep (DFA/regex) und macOS-grep (TRE) arbeiten ohne Backtracking, die Laufzeit wächst linear mit dem Text. Die 20 Bearer-Alternativen vergrößern nur den Automaten, es gibt kein exponentielles Verhalten. Die ganze Testgruppe braucht ~15 s, inklusive Git-Setups. |
| 5 | Meldungen ohne Secret | ✓ `_cri_content_ok` und `_cri_guarded_field` nennen nur Kategorie bzw. Feldname, der Env-Hinweis nennt weder Pfade noch Inhalte. Beides ist getestet (`:411`, `:434–435`). |
| 6 | Fixtures / Secrets im Diff | ✓ Alle Token-Werte werden zur Laufzeit aus `X0`-Wiederholungen bzw. `rep_104`/`pem_104` zusammengesetzt (`factory-lock-104-tests.sh:30–61`). Die PEM-Kopfzeile steht nie wörtlich da, Bearer-Beispiele sind Prosa/Platzhalter ohne Ziffer. `tasks/telemetry-104-*.csv` enthält nur Kosten- und Tokenzähler, keine personen- oder geheimnisbezogenen Daten. |
| 7 | Neue Dependencies | ✓ keine (bash, grep, sed, tr, git – schon vorhanden) |

## Ergebnis
PASSED
