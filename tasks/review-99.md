# Review: Task 99

Runde 3 (2026-12-27), Stand `99546a0`. Runde 1 und 2 (je 17 Findings, alle erledigt) stehen in der Git-Historie dieser Datei.
Abgehakt heißt: nach der Runde behoben. Das Ergebnis unten beschreibt den geprüften Stand vor den Korrekturen.

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)
- [x] [logik] `QUICKSTART.md:113`, `docs/factory/INSTALL.md:128` – Weg B ohne Git-Hooks im Konfliktfall: Bricht das Abholen an gleichnamigen Dateien ab, wiederholt man laut Anleitung nur den ersten Befehl mit `--adopt`; `install-hooks.sh` läuft dann nie. Nachgeprüft per Test (rot vor der Korrektur). Behoben: Befehle mit `&&` verkettet, der ganze Block wird wiederholt.

## Nitpicks (optional)
- [x] [logik] `scripts/project/tests/run-tests.sh` – Der Konfliktfall war nicht getestet.
- [x] [qualitaet] `scripts/project/tests/run-tests.sh:1893` – Der Negativtest „kein Pull Request ohne Issue" konnte leer laufen.
- [x] [qualitaet] `scripts/project/tests/run-tests.sh:1750` – `dead_refs_99` war zugleich Funktion und Variable.
- [x] [qualitaet] `scripts/project/tests/run-tests.sh:1842` – Der Weg-B-Nachweis steckt im Block von #92; er hat jetzt eine eigene Überschrift, das Fixture bleibt bewusst geteilt.
- [x] [qualitaet] `docs/factory/INSTALL.md:172`, `CHANGELOG.md` – Ungleichmäßiger Zeilenumbruch.
- [x] [architektur] `docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:1301` – Der Zusatz nannte den Mechanismus (`FACTORY_DIR` = Projektwurzel) nicht.
- [x] [architektur] `.github/workflows/factory-ci.yml:9` – Kopfkommentar nennt „Deploy-Gate" und „Promote" aus dem Ursprungs-Projekt (out of scope, als Kleinfund in `docs/factory/kleinfunde.md` abgelegt).

## Positives
- Die Befehlsblöcke von Weg B laufen im Test wörtlich aus `INSTALL.md`; zwei Perspektiven haben die Projekt-Suite im eigenen Klon ausgeführt (598 grün, 0 rot).
- Umnummerierung und Umbenennung vollständig, Guards mit Mutationsbelegen.
- Besitzgrenzen, Suite-Trennung und Dauerkontext-Grenze eingehalten.

## Empfehlung
NEEDS_REWORK
