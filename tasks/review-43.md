# Review: Task 43

> Drei Runden (Logik, Code-Qualität, Architektur), Stand 2026-12-01, Diff `origin/main...HEAD` (Commits `f4002bc`..`a160f2d`).
> Projekt-Suite lokal: 255 grün / 0 rot. AK3 ist bewusst offen bis zur PR-CI und kein Finding.

## Kritische Findings (müssen behoben werden)

_Keine._

## Wichtige Findings (sollten behoben werden)
- [x] [docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:740] E21 nennt weiter „`upload-artifact`/`download-artifact` und `checkout` mit Tag `@v4` wie bisher (E10)", während E10 (Z. 567) jetzt `@v7` sagt – der ADR widerspricht sich und verweist für `@v4` ausgerechnet auf E10. AK7 sucht wörtlich nach `actions/checkout@v4`; E21 schreibt die Version getrennt und fiel durch. Nachziehen nach dem Muster von Z. 567: „`checkout@v7`, `upload-artifact@v7`, `download-artifact@v8` (seit #43, vorher `@v4`)", Satz zum SHA-Pin bleibt.
- [x] [tasks/task-43-actions-checkout-v7.md, Technische Notizen AK4; gleicher Satz in docs/specs/spec-43-actions-checkout-v7.md:29–31] Die Begründung nennt den falschen Push-Pfad: `factory-poll.sh` legt keinen Worktree an und ruft `start-work.sh` nicht auf (Z. 173: direkt `run-pipeline.sh`); gepusht wird aus dem Checkout-Workspace (`run-pipeline.sh:227`, `git -C "$FACTORY_DIR" push`). Es greift also `includeIf.gitdir:<workspace>/.git`, nicht der Worktree-Eintrag. Ergebnis (Push funktioniert) bleibt richtig, AK4 verlangt aber genau diese Begründung – Hauptpfad Workspace nennen, Worktree-Eintrag als Zusatzabdeckung.
- [x] [scripts/checks/tests/lib/assert-helpers.sh:8–10] Der Dateikopf „Stellt bereit:" listet alle Helfer (auch `pipe_grep_q_lines`, `lessons_index_guard_44`), `node20_action_refs_43` fehlt. Die Liste ist der Einstieg für Wiederverwendung; ein fehlender Eintrag führt zu Doppel-Implementierungen.

## Nitpicks (optional)
- [x] [scripts/checks/tests/lib/assert-helpers.sh:265–269] `hits="$(awk …)"` ignoriert den Exit-Code von awk: scheitert awk (Regex-Dialekt, Verzeichnis statt Datei), bleibt `hits` leer und der Guard meldet grün – entgegen dem „fail-closed" im Kopfkommentar. In der Suite fangen die Mutanten das mittelbar ab; der Helfer allein nicht.
- [x] [scripts/checks/tests/run-tests.sh:9949] Mutant `checkout-v4-gequotet` deckt nur doppelte Anführungszeichen ab; der `\047`-Zweig (`uses: 'actions/checkout@v4'`) ist ungetestet – ein zweiter Mutant belegt ihn auch unter mawk (Ubuntu-Runner).
- [x] [scripts/checks/tests/lib/assert-helpers.sh:255–259] Bekannte blinde Flecken nicht dokumentiert: Großschreibung (`Actions/Checkout@v4`), mehrere `uses:` je Zeile (Flow-Stil), weitere node20-Actions (`setup-node`, `cache`) – der Name verspricht mehr als die drei geprüften Actions. Ein Satz im Kopfkommentar genügt.
- [x] [scripts/checks/tests/lib/assert-helpers.sh:268] Grenze `5` als Literal im awk-Programm; `awk -v first_node24_major=5` benennt sie am Wert.
- [x] [scripts/project/tests/run-tests.sh:928–932 ↔ scripts/checks/tests/run-tests.sh:9940–9944] Mutations-Muster (sed → cmp → Guard rot) doppelt; in der Projekt-Suite leistet die Schleife faktisch nur die Anwesenheits-Vorbedingung – dort lieber explizit wie in der ausgelieferten Suite (Z. 9934f.) und Mutation streichen, oder `mut_43` als Helfer teilen.
- [x] [scripts/checks/tests/run-tests.sh:9941–9942] Pfad `factory-update.yml` zweimal als Literal in `mut_43`; Variable wie `$WF_24` bei `mut_wf_41`.
- [x] [scripts/checks/tests/lib/assert-helpers.sh:262] Fehler-Token `KEINE-EINGABE` weicht im Stil von den Nachbar-Helfern ab (`keine-lessons:<dir>`, `pipe_grep_q_lines: keine Eingabedatei`).
- [x] [CHANGELOG.md:33–34] #41/#66 markieren Runner-Folgen einheitlich als „**Breaking für selbst gehostete Runner …:**"; der #43-Eintrag (Runner ≥ 2.327.1, trifft jeden ausgelieferten Workflow) sollte dieselbe Formulierung nutzen.
- [ ] _(bewusst nicht umgesetzt: Spec beschränkt die Doku auf das CHANGELOG)_ [docs/factory/OPERATING.md §0.6] Runner-Voraussetzungen aus #41/#66 stehen dort zusätzlich zum CHANGELOG, die Mindestversion 2.327.1 nur im CHANGELOG. Die Spec (Z. 62) beschränkt das bewusst – optional ein Satz in §0.6.

## Positives
- Guard vergleicht den Major als Zahl statt Text `@v7`, mit Gegenkontrolle `@v10`/`@v8.1.0` → grün; spätere Hebungen brechen ihn nicht. Jeder Mutant hat eine `! cmp -s`-Vorbedingung, beide fail-closed-Pfade (unlesbar, keine Eingabe) sind eigene Assertions.
- Saubere Suite-Trennung nach Factory-ADR-064 D6: die ausgelieferte Suite prüft nur `factory-*.yml` und mutiert einen ausgelieferten Workflow, die Projekt-Suite nutzt denselben Helfer für `ci.yml`/`release.yml`.
- Minimaler Workflow-Diff (nur `uses:`-Zeilen, AK1/AK2 per `git grep` bestätigt: 15× `checkout@v7`, kein `@v4`); die Spec belegt die Verhaltensänderungen v5–v8 am Quelltext und ordnet den strengeren Digest-Default von `download-artifact@v8` als Sicherheitsgewinn ein. Die Lesson ist jetzt versionsneutral.

## Empfehlung
NEEDS_REWORK
