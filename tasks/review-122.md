# Review: Task 122

> Runde 3 (Diff `origin/main...HEAD`, Stand `21d62e5`). Ausgeführt: `factory-sync.sh --compose --check` (keine Drift) und die
> Projekt-Suite (532 grün / 0 rot, enthält #122 AK2/AK3). Die ausgelieferte Suite nicht erneut gelaufen. Seit Runde 2 hat
> sich dort nur ein Kommentar im Testblock geändert. Laut Task-Datei 3785 grün / 0 rot (Container über
> `factory-suite-gate.sh`).
>
> Delta seit Runde 2 (`5270d93..21d62e5`): Fragment-Kommentar `#122` → `Factory-Issue #122` in
> `docs/factory/gitignore.factory`, nachgezogen in `.gitignore` per `--compose`. Kommentarkopf des Testblocks angeglichen.
> Das wichtige Finding und der erste Nitpick aus Runde 2 sind damit erledigt.

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)

_(keine)_

## Nitpicks (optional)
- [ ] `docs/specs/spec-122-interrupt-sentinel-gitignoren.md:46-70`: Die AK- und Fehlerszenario-Checkboxen in der Spec
  sind offen, in der Task-Datei abgehakt. Das ist bestehende Praxis (die Task-Datei trackt den Status) und wird nur
  zur Kenntnis genommen (aus Runde 2 übernommen).

## Positives
- Runde 1 (Logik): Alle AK sind belegt. AK1, AK3, AK4 und AK5 prüft die ausgelieferte Suite am Fragment, AK2 und AK3 die
  Projekt-Suite an der zusammengesetzten `.gitignore`. Die Drift-Freiheit belegen `--compose --check` bzw. `#23 AK-28b`.
  AK6 gilt, weil die Interrupt-Mechanik nur auf dem Dateisystem arbeitet. AK7 steht im CHANGELOG. Das Muster
  `tasks/INTERRUPT-*.md` greift genau auf das Sentinel. Mit `core.ignorecase false` bleibt die Kleinschreibung
  `tasks/interrupt-122.md` frei, und die Audit-Spur `interrupt-log.jsonl` bleibt getrackt.
- Runde 2 (Qualität): Die Tests prüfen Verhalten (`check-ignore`, echte `git add -A`- und `git add tasks/`-Läufe) und
  decken Positiv- und Negativfälle ab. Die Namen folgen dem Bestand (`TMP_122`, `pr_122`). Temp-Repos werden aufgeräumt.
  Die macOS-Falle `core.ignorecase` ist am Code begründet.
- Runde 3 (Architektur): Die Änderung nutzt den Fragment-Mechanismus (Factory-ADR-063 Q2), kein ADR-Trigger. Die
  `.gitignore` wird erzeugt, nicht von Hand gepflegt. Es gibt keine neue getrackte Datei, deshalb ist kein
  `OWNERSHIP.md`-Eintrag nötig. Die Aufteilung auf die Suiten folgt Factory-ADR-064 D6. Factory-Verweise im
  ausgelieferten Fragment sind jetzt qualifiziert (`Factory-ADR-004`, `Factory-Issue #122`), der Herkunftsverweis im
  Test steht als `nothra/tch-gastro-services#351`. Herkunftsbegriffe werden nicht eingeführt.

## Empfehlung
APPROVED
