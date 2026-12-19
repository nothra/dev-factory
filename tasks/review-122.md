# Review: Task 122

> Runde 2 (Diff `origin/main...HEAD`, Stand `5270d93`). Ausgeführt: `factory-sync.sh --compose --check` (keine Drift) und die
> Projekt-Suite (532 grün / 0 rot, enthält #122 AK2/AK3). Die ausgelieferte Suite nicht erneut gelaufen; laut Task-Datei
> 3785 grün / 0 rot (Host-Lauf).
>
> Die Findings aus Runde 1 sind erledigt. Die zusammengesetzte `.gitignore` enthält das Muster, der Blocker in der
> Task-Datei ist als erledigt vermerkt, die AK-Checkboxen sind abgehakt und AK6 ist durch die Suiten belegt.

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)
- [x] `docs/factory/gitignore.factory:32` (und dadurch `.gitignore:32`): Der Kommentar verweist unqualifiziert auf `#122`.
  Das Fragment wird ausgeliefert (Seite `factory`) und landet in der `.gitignore` jedes Konsumenten. Dort zeigt `#122`
  auf ein Issue des **Konsumenten-Repos**, also auf das falsche Ziel. Ausgelieferte Dateien qualifizieren
  Factory-Verweise als `Factory-Issue #<nr>` (so z. B. in `scripts/checks/tests/lib/assert-helpers.sh` und 96-mal in
  `scripts/checks/tests/run-tests.sh`), passend zu `Factory-ADR-004` in derselben Zeile. Beheben: `#122` →
  `Factory-Issue #122`, danach `bash scripts/factory-sync.sh --compose` laufen lassen und die `.gitignore` mitcommitten.
  Der AK4-Test ankert nur auf `transient` und `tasks/interrupt-log.jsonl` und bleibt deshalb grün.
  (Die Einschätzung „kein Handlungsbedarf" aus Runde 1 galt für Nicht-Auslieferungsdateien; für das Fragment trifft sie
  nicht zu.)

## Nitpicks (optional)
- [x] `scripts/checks/tests/run-tests.sh` (Block `#122`, Kommentar): Der Satz „breites Staging trug es in einen Task-PR
  (nothra/tch-gastro-services#351)" ist korrekt qualifiziert. Der Kopf `#122` ist im Kommentar dagegen unqualifiziert,
  anders als die benachbarten `Factory-Issue #23`-Köpfe. Optional angleichen; Testnamen in Shell-Strings bleiben wie
  im Bestand (`#81`, `#55`).
- [ ] `docs/specs/spec-122-interrupt-sentinel-gitignoren.md`: Die AK-Checkboxen in der Spec sind offen, in der Task-Datei
  abgehakt. Das ist bestehende Praxis (die Task-Datei trackt den Status) und nur zur Kenntnis notiert.

## Positives
- Die Lösung ist minimal und nutzt den bestehenden Fragment-Mechanismus (Factory-ADR-063 Q2). Kein ADR nötig, keine neue
  getrackte Datei, deshalb kein `OWNERSHIP.md`-Eintrag. Es werden keine Herkunftsbegriffe eingeführt.
- Keine Verhaltensänderung an der Interrupt-Mechanik. `raise-interrupt.sh`, `interrupt-check.sh`, `metrics.sh` (`find`)
  und der Pre-flight in `run-pipeline.sh` (`rm -f`) arbeiten rein auf dem Dateisystem, `.gitignore` wirkt dort nicht
  (AK6).
- Die Tests prüfen Verhalten statt Text: `check-ignore` gegen das isolierte Fragment und gegen die zusammengesetzte
  `.gitignore`, je mit Positiv- und Negativfällen (`interrupt-log.jsonl`, Task-Datei, kleingeschriebenes
  `interrupt-122.md`). Hinzu kommen echte `git add -A`- und `git add tasks/`-Läufe (AK5). Die Aufteilung auf die
  ausgelieferte Suite (Fragment) und die Projekt-Suite (`.gitignore` dieses Repos) folgt Factory-ADR-064 D6.
- `core.ignorecase false` fängt die macOS-Falle sauber ab und ist im Code und in der Task-Datei begründet.
- Der CHANGELOG-Eintrag nennt Folgen, Konsumenten-Schritt (`git rm --cached`) und Prüfbefehl (AK7).

## Empfehlung
NEEDS_REWORK
