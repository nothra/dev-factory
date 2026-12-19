# Security Review: Task 101

> Scope: `git diff origin/main...HEAD`, Schwerpunkt `scripts/checks/pre-push.sh`, `scripts/install-hooks.sh`,
> `scripts/project/checks/pre-push.d/10-project-tests.sh`, `scripts/checks/tests/factory-lock-101-tests.sh`.
> Threat Surface: lokaler, umgehbarer pre-push-Hook (`--no-verify`, zweiter Clone); fail-closed schützt `main` allein das
> serverseitige Ruleset `protect-main` (Factory-ADR-029). Die stdin-Zeilen liefert git selbst; ein Angreifer, der sie
> fälschen könnte, kann den Hook ohnehin überspringen.

## Kritische Findings (Blocker)
Keine.

## Wichtige Findings
Keine.

## Hinweise
- [ ] [Injection / Input-Validierung] Keine Command-, Glob- oder Format-String-Injection über die Ref-Zeilen. Geprüft
  durch Lesen des Codes: Die Ref-Daten laufen nur durch `read -r` mit Word-Splitting nach IFS (`pre-push.sh:51`, `:54`)
  und ein `case` mit quotiertem Subjekt (`:40-45`), das keine Pfadnamen expandiert. Es gibt kein `eval`, kein `printf`
  mit einem Format aus den Daten, keine unquotierte Expansion. Ausgegeben wird nur `PUSH_MAIN_TARGETS` (`:271`), und das
  enthält ausschließlich die Literale `main`/`master` aus dem exakten Muster in `:41`. `$(…)`, Backticks, `*`, `%s%n`
  in einem Ref-Namen bleiben reiner Text. Kein Handlungsbedarf.
- [ ] [Fail-closed] Fehlerhafte Zeilen sind rot: weniger als vier Felder, ein fünftes Feld, eine Leerzeile oder ein
  remote ref ohne `refs/`-Präfix setzen `PUSH_REFS_INVALID` (`pre-push.sh:55-57`, `:63`). Damit sind Check 7 rot und
  der Tag-Skip ausgeschlossen (`:66`). Gemischte Pushes (Tag + `main`) gelten nicht als reiner Tag-Push. Führende
  Leerzeichen und CR am Zeilenende verändern die Einordnung des remote ref nicht (IFS entfernt sie bzw. das CR hängt am
  remote sha). Kein Handlungsbedarf.
- [ ] [Bypass main-Erkennung] Gegenüber dem alten Code gibt es keine Regression, nur einen Gewinn: `HEAD:main` und das
  Löschen von `main` von einem Feature-Branch aus werden jetzt erkannt. Früher war allein der aktuelle Branch maßgeblich.
  Neu erlaubt ist ein Push von einem `main`-Checkout auf ein anderes Ziel (Tag, `main:refs/heads/x`). Das ist so gewollt
  und betrifft `main` nicht. `refs/heads/MAIN` ist auf dem Server ein eigener Branch (Refs unterscheiden Groß- und
  Kleinschreibung), also kein Umgehen von `main`. `refs/heads//main` und `refs/heads/main/../x` sind nach
  `git check-ref-format` ungültig, git überträgt sie nicht. Bekannte, unveränderte Grenze: Nur `main`/`master` gelten als
  Haupt-Branch (`:41`). Ein Konsument mit anderem Default-Branch (`trunk`, `develop`) ist lokal nicht geschützt, war es
  aber auch vorher nicht. Das Ruleset bleibt der Schutz.
- [ ] [Konfiguration / Umgebung] Ein geerbtes `FACTORY_PUSH_TAGS_ONLY` kann keine Suite abschalten. `pre-push.sh:77-81`
  setzt die Variable nur bei reinem Tag-Push und entfernt sie sonst. Die Shell-Variable `PUSH_TAGS_ONLY` wird fest mit 0
  initialisiert und nie aus der Umgebung gelesen. Ruft man `10-project-tests.sh:26` direkt auf (ohne `pre-push.sh`),
  beachtet es die Variable aus der Umgebung. Das ist dieselbe Klasse wie das bestehende `FACTORY_SELF_TEST_RUN` bzw.
  `FACTORY_TEST_COMMAND`: Wer die Umgebung kontrolliert, kann die lokalen Gates ohnehin abschalten. Das ist keine neue
  Angriffsfläche.
- [ ] [Release-Integrität, dokumentierter Trade-off] Ein reiner Tag-Push überspringt lokal die Suiten (`pre-push.sh:91`,
  Check 4 über das Signal). Zeigt der Tag auf einen noch nicht gepushten Commit, kommt dieser Commit ungetestet auf den
  Server. Das ist in ADR-070 → „Konsequenzen / Trade-offs" festgehalten: Im Factory-Repo wartet `release.yml` auf einen
  grünen `factory-self-test` des Tag-Commits, Konsumenten nur bei CI mit Tag-Trigger. Nicht neu gemeldet. Optional
  außerhalb des Scopes: den Skip auf Tags beschränken, deren Commit auf dem Remote erreichbar ist, bzw. der Vorlage
  `templates/.github/workflows/ci.yml` einen Tag-Trigger geben. Einordnung nach ADR-018/ADR-043: kein ausnutzbares
  Sicherheitsrisiko. Wer pushen darf, umgeht den lokalen Hook ohnehin, und der Trade-off ist im ADR entschieden. Deshalb
  wurde kein Issue autonom angelegt. Als Härtung bei Bedarf: Issue (`enhancement`, `security`), niedrige Priorität.
- [ ] [Konfiguration] Bestehende Clones behalten den alten Hook-Rumpf ohne `--hook` (`install-hooks.sh:83`), bis
  `install-hooks.sh` erneut läuft. Sie fallen damit auf das alte Verhalten zurück (aktueller Branch), also ohne
  Sicherheitsverlust. `hooks-installed-check.sh` prüft den Inhalt nicht (ADR-070 dokumentiert das). Der Hook-Rumpf
  reicht `"$@"` quotiert weiter. Remote-Name und URL (die Zugangsdaten enthalten kann) werden in `pre-push.sh` weder
  ausgewertet noch ausgegeben.
- [ ] [Tests / Tempdateien] `factory-lock-101-tests.sh` legt alles unter `mktemp -d` an (`:23`), räumt per
  `trap … EXIT` auf (`:24`), und der FIFO liegt im selben Verzeichnis (`:182`), mit geschlossenem fd 7. Der E2E-Push geht
  nur in ein lokales Bare-Repo im Temp-Verzeichnis, mit `GIT_CONFIG_GLOBAL=/dev/null`. Die Testgruppe läuft als eigener
  Prozess, der Export bleibt also auf sie beschränkt. Keine festen `/tmp`-Pfade, keine Secrets, keine neuen
  Abhängigkeiten.

## Belegart
Alle Hinweise sind durch Lesen des Codes belegt (`pre-push.sh:39-81`, Hook-Rumpf, Projekt-Hook, Testgruppe). Ein
Wegwerf-Harness mit Grenzfall-Zeilen (`$(…)`, Backticks, `*`, `%s%n`, CRLF, Tabs, Leerzeile, Löschen von `main`,
gemischter Push) war vorbereitet, wurde aber nicht ausgeführt, weil die Freigabe fehlte. Die bestehende Testgruppe
`factory-lock-101-tests` deckt fehlerhafte Zeilen, Löschen und gemischte Pushes ab (Mutationsbeleg M1–M10 in der
Task-Datei).

## Ergebnis
PASSED
