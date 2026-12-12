# Review: Task 109

Grundlage: `git diff origin/main...HEAD` (28 Dateien), Spec `docs/specs/spec-109-factory-poll-entfernen.md`,
Task-Datei. Drei Runden: Logik, Code-Qualität, Architektur/Projektregeln.

Nachgeprüft:
- AK109.1-Grep (`git grep -l -e factory-poll -e 'factory::' -e FACTORY_CREATE_ISSUE_TOKEN -- ':!tasks/' ':!docs/specs/' ':!docs/factory/lessons/' ':!docs/factory/adr/'`) trifft nur `CHANGELOG.md`.
- Keine verwaisten Helfer: `poll_yaml_block`, `poll_permission_guard`, `poll_issue_token_guard`, `poll_token_mutant*`,
  `POLL_YML`, `_cri_is_reserved_label`, `_cri_use_issue_token`, `_cri_warn_upstream_failed` und `factory-lock-103`
  kommen in `scripts/`, `.github/` und `OWNERSHIP.md` nicht mehr vor (FS109.1).
- Kein Link zeigt mehr auf die entfernten Anker `#13-…`, `#44-…` oder `#04-async-…`. Einzige Ausnahme ist der
  historische ADR-008-Text (siehe Nitpicks).

## Kritische Findings (müssen behoben werden)
- [ ] [tasks/patch-109.diff:1] Die Patch-Datei ist getrackt (in `302b96c` von `factory-commit.sh` mit eingesammelt,
  592 Zeilen) und landet beim Squash auf `main`. Sie ist ein Wegwerf-Artefakt des Patch-Workflows: Der Patch ist
  angewendet und in `d2d9002` committet. Beheben mit `git rm tasks/patch-109.diff` vor dem Push. Die Task-Datei
  nennt den Punkt selbst als offen.

## Wichtige Findings (sollten behoben werden)
- [ ] [tasks/task-109-factory-poll-entfernen.md] Die Änderung (AK109.8 abgehakt, Notizen zur Syntaxprüfung und
  zu `patch-109.diff`) ist nicht committet. Sie gehört zusammen mit dem `git rm` oben in einen Commit.

## Nitpicks (optional)
- [ ] [docs/factory/adr/018-central-issue-seam.md:8] Zwischen dem neuen Nachtrag und „**Erweitert durch ADR-040**“
  fehlt eine `>`-Leerzeile. Beide Hinweise erscheinen dadurch als ein Absatz. Die übrigen Hinweise im Block sind mit `>`
  getrennt.
- [ ] [docs/factory/OPERATING.md:99-122] §0.4 bleibt als Platzhalter stehen, „damit die Verweise auf die folgenden
  Abschnitte stabil bleiben“. §1.3 und §4.4 entfallen dagegen ohne Platzhalter, sodass auf 1.2 direkt 1.4 folgt.
  Entweder 1.3 analog als „Entfallen“ führen oder die Begründung bei 0.4 allgemeiner fassen.
- [ ] [docs/factory/OPERATING.md:~509] Direkt nach „die Messung entsteht nur noch aus lokalen Pipeline-Läufen“ nennt
  §5.2 weiter `$GITHUB_STEP_SUMMARY (in CI, wenn gesetzt)` als Ziel. Das ist nicht falsch, denn `metrics.sh` kann das
  noch, liest sich aber widersprüchlich. Ein Halbsatz würde reichen („nur relevant, wenn `metrics.sh` in CI läuft“).
- [ ] [docs/factory/adr/008-async-trigger-mechanism.md:35] Der historische Text verlinkt
  `OPERATING.md#04-async-trigger-scharfschalten-…`, und dieser Anker existiert nicht mehr. Laut AK109.1 bleibt
  ADR-Text Historie, daher kein Muss. Der Statusblock oben weist bereits auf die Ablösung hin.

## Positives
- Der Scope ist vollständig abgearbeitet: Skript, Workflow, Token-Tests, Ownership-Zeilen, yq-Abnehmerliste,
  `#431 AK-F4` und die Kommentare in `run-pipeline.sh`/`install-yq.sh`. Der Grep-Nachweis ist sauber.
- Der Seam ist sichtbar einfacher geworden. Die Aspekt-Schleife steht jetzt auf einer Zeile
  (`[ -n "$token" ] && aspects+=("$token")`), und `_cri_create_upstream` braucht keine Subshell-Akrobatik mehr. Die
  F8-Meldung ohne Token-Zweig hält genau den Wortlaut von vor #103.
- AK109.3 ist mutationsfest belegt. Der `gh`-Stub in `factory-lock-91-tests.sh` nimmt die Anlage nur mit dem
  Login-Token an (`FAKE_REQUIRE_TOKEN`). Ein verbliebener Override würde zu `WRONGTOKEN` führen, also zu F8 und leerem
  stdout, und den Test rot machen. Test 13 prüft Art- und Aspekt-Label getrennt und zusätzlich, dass keine
  „reserviert“-Meldung erscheint.
- Variablenname und Label-Präfix werden in den Tests zur Laufzeit zusammengesetzt. So erfüllen die Tests die
  Grep-Regel, ohne sie aufzuweichen.
- Die ADR-Pflege ist konsistent. ADR-008 ist superseded (auch im Index), ADR-013, -018, -045 und -063 haben je einen
  datierten Nachtrag mit #109, die Vorab-Hinweise „bis die Entfernung gemergt ist“ sind ersetzt, und ADR-068
  dokumentiert E-A1 bis E-A3 mit Begründung.
- Der CHANGELOG-Eintrag erfüllt AK109.7 vollständig: was entfällt, Löschung über `factory-sync.sh`, Aufräumen von
  Environment, Secret und Labels sowie F8 als Fallback. Ältere, bereits releaste Abschnitte sind unberührt.
- Die Projektregeln sind eingehalten. Die Ownership ist ohne Waisen gepflegt, Herkunftsverweise sind qualifiziert,
  und es gibt keine projektspezifischen Begriffe in Skripten oder Skills.

## Out-of-Scope
Keine Funde oberhalb der Schwelle. Weder Issue noch Kleinfund angelegt.

## Empfehlung
NEEDS_REWORK

Einziger Grund ist das kritische Finding: `tasks/patch-109.diff` muss aus dem Branch entfernt und die Task-Datei
committet werden. Fachlich und an den Tests gibt es keinen Nacharbeitsbedarf. Nach dem `git rm` ist der Stand aus
Review-Sicht freigabefähig, und die Nitpicks können in derselben Runde mit erledigt werden.
