# Review: Task 43

> **Runde 2** (Logik, Code-Qualität, Architektur), Stand 2026-12-01, Diff `origin/main...HEAD` bis `81acf3a`
> (Rework Runde 1). Ausgelieferte Suite lokal 2894 grün / 0 rot (alle 18 `#43`-Prüfungen grün), Projekt-Suite 253 grün /
> 0 rot, `ownership-check.sh` grün (274 Dateien). AK3 bleibt bewusst offen
> bis zur PR-CI und ist kein Finding. Runde 1 steht unten im Abschnitt „Runde 1 (erledigt)".

## Kritische Findings (müssen behoben werden)

_Keine._

## Wichtige Findings (sollten behoben werden)

_Keine._ Alle drei wichtigen Findings aus Runde 1 sind behoben und geprüft:
- ADR-063 E21 (Z. 740) nennt jetzt `checkout@v7`/`upload-artifact@v7`/`download-artifact@v8` mit „seit #43, vorher `@v4`".
  Das passt zu E10 (Z. 567) und zum Stil `seit #37`/`seit #52` derselben Datei.
- AK4: Der Push-Pfad stimmt jetzt mit dem Code überein. `factory-poll.sh:173` ruft `run-pipeline.sh` direkt auf,
  `run-pipeline.sh:227` pusht per `git -C "$FACTORY_DIR" push`, also greift `<workspace>/.git`. Task und Spec sagen dasselbe.
- `node20_action_refs_43` steht in der Kopfliste von `assert-helpers.sh`.

## Nitpicks (optional)
- [ ] [tasks/task-43-actions-checkout-v7.md, Technische Notizen „AK5/AK6 – Belege"] Die Zählung „Projekt-Suite 255 grün"
  gilt für den Stand vor dem Rework. Seit der gestrichenen Projekt-Mutation und der Vorbedingung je Workflow sind es 253.
  Auch die Zählung der ausgelieferten Suite ist veraltet: 2891, jetzt 2894 durch die Mutanten `einfach-gequotet` und
  `Verzeichnis`. Beim nächsten Belegschritt (`/test`) neu eintragen.
- [ ] [scripts/checks/tests/lib/assert-helpers.sh:270] Der neue Zweig `awk-fehler:$f` hat keinen eigenen Test. Mit dem
  vorgeschalteten `[ -f ] && [ -r ]` kommt er praktisch nur bei einem Regex-Dialekt-Problem zum Tragen, das sich schwer
  provozieren lässt. Akzeptabel, aber der Kopfkommentar verspricht „scheitert awk → Fund", ohne dass ein Test das belegt.
  Optional mit einem Fake-`awk` (`exit 2`) über `PATH` absichern.
- [ ] [docs/specs/spec-43-actions-checkout-v7.md:32] Die beim Rework neu umbrochene Zeile ist deutlich länger als die
  übrigen Zeilen der Spec (~120 Zeichen). Rein kosmetisch.

## Positives
- Die Rework-Punkte sind sauber und ohne Nebenwirkungen umgesetzt. Die fail-closed-Lücke (Verzeichnis statt Datei) wurde
  RED-first belegt, und die Grenze ist am Wert benannt (`first_node24_major=5`). Die blinden Flecken stehen ehrlich im
  Kopfkommentar.
- Die Mutanten decken jetzt beide Quote-Stile ab (`"…"` und `'…'`, letzterer prüft den `\047`-Zweig) sowie Patch-Tags.
  Die Gegenkontrolle `@v10`/`@v8.1.0` schützt vor einem Textvergleich.
- Die Projekt-Suite hat nur noch die Vorbedingung je Workflow plus den Guard und keine doppelte Mutation mehr. Das trennt
  die Suiten im Sinne von Factory-ADR-064 D6 klar.
- Im Repo bleibt kein `actions/checkout@v4` außerhalb von Mutanten, Spec, Task und CHANGELOG. Alle Workflow-`uses:`
  stehen auf `@v7`/`@v8`. Die CHANGELOG-Formulierung „**Breaking für selbst gehostete Runner …:**" ist jetzt einheitlich
  mit #41/#66.

## Runde 1 (erledigt)
- 3 wichtige Findings (ADR-063 E21, AK4-Push-Pfad, Helfer-Kopfliste) und 8 von 9 Nitpicks wurden in `81acf3a` behoben.
- Bewusst nicht umgesetzt: ein Satz in `OPERATING.md` §0.6, weil die Spec die Doku auf das CHANGELOG beschränkt. Das ist
  weiterhin vertretbar.

## Empfehlung
APPROVED
