# Review: Task 147

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

Dritte Runde. Circuit Breaker erreicht: nicht selbsttätig weiter iterieren, der Mensch entscheidet.
Die Findings der Runden 1 und 2 wurden behoben bzw. als Kleinfund abgelegt (Symlink/Submodul).

## Bearbeitung
Alle Findings dieser Runde sind behoben; eine vierte Runde ist vom Menschen freigegeben.

## Kritische Findings (müssen behoben werden)
- [x] [logik] `scripts/checks/adr-number-collision-check.sh:46` – `sort -u` vergleicht nach Kollation der Locale: unter `de_DE.UTF-8` und `en_US.UTF-8` (macOS) gelten `040-α.md` und `040-β.md` als gleich, die Dublette wird verschluckt, Exit 0 (nachgestellt; unter `C` Exit 1). Entstanden mit dem Fix aus Runde 2. Verletzt das Fehlerszenario „Nicht-ASCII-Namen“. Abhilfe: `export LC_ALL=C` und ein Test mit gesetzter UTF-8-Locale (unter Linux vermutlich auch ohne Fix grün).

## Wichtige Findings (sollten behoben werden)
- [x] [qualitaet] `scripts/checks/tests/run-tests.sh` (#147-Block, Fixture `040-app/anhang.md`) – Kehrt die Ableitung des Namens auf den reinen Dateinamen zurück, bleibt der Test grün, obwohl `archiv/040-alt.md` wieder als Dublette zählte. Es braucht beide Fixtures: diese für den Filter und `archiv/040-alt.md` gegen den Rückfall.

## Nitpicks (optional)
- [x] [logik] `scripts/checks/adr-number-collision-check.sh:42` – Ein Name mit ungültigem UTF-8 wird in einer UTF-8-Locale still übergangen (bestand vorher; mit `LC_ALL=C` erledigt).
- [x] [architektur] ADR-063 Nachtrag und `scripts/checks/pre-push.sh:221-222` – „In CI prüft die Suite nur `docs/factory/adr/`“ gilt nur im Factory-Repo; im Konsumenten fährt CI nur die Teilmenge ohne Test des Gates.

## Positives
- Nur direkte Kinder zählen; Lesefehler bleiben je Verzeichnis fail-closed.
- Der Test am echten Baum hängt nicht an den ADRs eines Konsumenten.
- Die Doku ist vollständig nachgezogen.

## Empfehlung
NEEDS_REWORK
