# Security Review: Task 124

Diff `origin/main...HEAD` (2026-12-13): `scripts/start-work.sh` (neue Funktion `validate_aspect_labels` plus Aufruf
direkt nach dem Argument-Parsing), Tests in `scripts/checks/tests/run-tests.sh`, Textänderungen in
`.claude/commands/{review,codify,security-review}.md`, `OPERATING.md`, `git-workflow.md`, ADR-063-Nachtrag,
CHANGELOG, Spec und Task.

**Threat Surface:** Ein lokales Entwickler-Skript. Die Eingaben (`--labels`, `FACTORY_ASPECT_LABELS`) setzt die
Person, die das Skript startet, also keine Vertrauensgrenze. Die erlaubte Menge stammt aus der eigenen
`factory.config.yml`. Die Prüfung ist eine Hygiene-Regel gegen Label-Wildwuchs, keine Zugriffskontrolle.

## Kritische Findings (Blocker)
_Keine._

## Wichtige Findings
_Keine._

## Hinweise
- [ ] [Input-Validierung] Ein Label-Token mit Zeilenumbruch umgeht die Prüfung: `grep -qxF -- "$token"`
  (`scripts/start-work.sh:180`) wertet einen Zeilenumbruch im Muster als zweites Muster. Beispiel:
  `FACTORY_ASPECT_LABELS=$'foo\nsecurity'` passiert, weil `security` passt. Ein Ausnutzungspfad fehlt: Die Eingabe
  stammt von der startenden Person selbst, über die Kommandozeile entsteht ein solcher Wert praktisch nicht, und
  der Seam bzw. `gh` behandeln das Label danach wie vorher (vor #124 gab es gar keine Prüfung). Hergeleitet aus der
  grep-Semantik, in dieser Session nicht ausgeführt, weil die Sandbox den Testbefehl ablehnte. → als Kleinfund
  abgelegt (`docs/factory/kleinfunde.md`, „Aspekt-Label-Prüfung in start-work.sh: Zeilenumbruch im Token …“).
- [ ] [Ausgabe] `echo -e` in der Fehlermeldung interpretiert Escape-Sequenzen in den abgelehnten Labels
  (`\e[…`). Das betrifft nur das eigene Terminal der startenden Person, ist also ohne Sicherheitsrelevanz und
  bleibt ohne Ablage. Wird die Zeile ohnehin angefasst, die Labels per `printf '%s'` ausgeben.

### Geprüft ohne Befund
- **Command Injection:** Die Labels gehen nur als Fixed-String-Muster an `grep -qxF --` (gequotet, mit `--`) und
  als Array-Elemente in die Meldung. Es gibt kein `eval` und keine unquotierte Expansion. Die yq-Ausdrücke in
  `factory_cfg_list` nutzen feste Schlüssel-Literale (`labels.aspects`, `labels.aspects_extra`), keinen Inhalt der
  Eingabe.
- **Fail-closed:** Ist die Config unlesbar und ein Label angegeben, bricht das Skript vor Fetch, Issue, Branch und
  Worktree ab (FS124.2, getestet). Ohne Labels wird die Config gar nicht gelesen, das Verhalten bleibt wie vorher.
- **Seam unverändert fail-open** (ADR-018 §3, Guard `#431 AK-I3` auf den Seam eingeengt). Das ist so beabsichtigt
  und im ADR-Nachtrag begründet.
- **Skill-Texte:** `security-review.md` leitet Harness-Funde jetzt über `create_factory_issue` (Fund-Ablage) statt
  über ein Label. Die Regel „Labels sind feste Literale“ und die Regel „Secret nie zitieren“ bleiben unverändert.
  Damit ist die Sicherheitsführung nicht geschwächt.
- **Tests:** `env $extra` in `sw_labels_124` wird absichtlich nicht gequotet. Es erhält nur feste Literale aus der
  Testdatei.
- **Secrets / Logs / Dependencies:** Es gibt keine neuen Abhängigkeiten, keine Credentials und keine Ausgabe
  sensibler Daten.

## Ergebnis
PASSED
