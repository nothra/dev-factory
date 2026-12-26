# Review: Task 147

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)
- [x] [logik, qualitaet, architektur] `scripts/checks/pre-push.sh:218-220`, `docs/factory/adr/README.md:89-92`, `CHANGELOG.md:10-13` – Die Doku sagt nicht, dass `docs/adr/` in CI ungeprüft bleibt: Der pre-push-Kommentar behauptet weiter „In CI prüft dasselbe die Self-Test-Suite am echten Baum“, die Suite wertet dort aber nur noch `docs/factory/adr/` aus; README und CHANGELOG („eigener Check kann entfallen“) lassen dasselbe annehmen. Wer einen eigenen CI-Check entfernt, behält nur den umgehbaren Hook. Zudem nennt der Kommentarblock die beiden Verzeichnisse nicht, das Akzeptanzkriterium zur Doku verlangt es (geändert ist nur die `echo`-Zeile). Wichtig, weil falsche Zusicherung an Konsumenten und offenes AK.
- [x] [logik] `scripts/checks/adr-number-collision-check.sh:31-42` – `git ls-files` listet rekursiv, `${path##*/}` wirft den Unterordner weg: eine `sub/003-a.md` kollidiert mit einer `003-b.md` direkt in `docs/adr/` (nachgestellt: Exit 1). Die Logik ist alt, trifft aber erstmals Konsumenten-Verzeichnisse und kann deren Push grundlos blockieren; die Meldung nennt zudem Dateien ohne ihren Unterordner.
- [x] [logik, qualitaet, architektur] `scripts/checks/tests/run-tests.sh:8461` – Der Test am echten Baum ist fail-open: `[ $? -ne 2 ] && ! grep …` gilt bei jedem anderen Abbruch ohne `✗`-Zeile als grün (nachgestellt mit Exit 127). Außerdem entfällt bei Rot die Ausgabe der `✗`-Zeilen, und ein Exit 2 allein wegen `docs/adr/` färbt die Suite beim Konsumenten weiter rot. Stufe nach der Perspektive qualitaet (die anderen: Nitpick), weil eine bisher strenge Prüfung (Exit 0) aufgeweicht wurde.

## Nitpicks (optional)
- [x] [qualitaet] `scripts/checks/adr-number-collision-check.sh:72` – Kommentar „Die Meldung zählt nur im Erfolgsfall“ steht über dem Fehlerzweig.
- [x] [qualitaet] `scripts/checks/adr-number-collision-check.sh:13` – Der Kopf nennt für Exit 2 nur „kein git-Repo“; kaputter Index und Zeilenumbruch im Pfad fehlen (bestand vorher).
- [x] [architektur] `docs/factory/adr/README.md:91-92` – Der neue Satz zu `docs/adr/` trennt die 040-Anmerkung von ihrem Bezug; ans Absatzende setzen.

## Positives
- Kleine, klar geschnittene Erweiterung; ein Lauf meldet alle Dubletten beider Verzeichnisse.
- Fail-closed bleibt je Verzeichnis erhalten, die Nummernfolgen bleiben nach Factory-ADR-063 D8 getrennt.
- Die neuen Tests decken fehlendes und leeres Verzeichnis, ungetrackte Dateien, Umlaut und Zeilenumbruch ab.
- Die ausgelieferte Suite bewusst von Konsumenten-ADRs zu entkoppeln, ist richtig erkannt.

## Empfehlung
NEEDS_REWORK
