# Task 147: adr-kollision-projekt-adrs-pruefbar

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Der ADR-Nummern-Check prüft neben `docs/factory/adr/` auch die Projekt-ADRs in `docs/adr/`; dazu ein Nachtrag in
Factory-ADR-063. Spec: `docs/specs/spec-147-adr-kollision-projekt-adrs-pruefbar.md`

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] GIVEN zwei getrackte ADRs mit gleicher Nummer in `docs/adr/` WHEN `adr-number-collision-check.sh` läuft THEN Exit 1; die Meldung nennt Nummer, beide Dateien und das Verzeichnis `docs/adr/`
- [x] GIVEN zwei getrackte ADRs mit gleicher Nummer in `docs/factory/adr/` WHEN der Check läuft THEN Exit 1 wie bisher, mit Nennung von `docs/factory/adr/`
- [x] GIVEN Dubletten in beiden Verzeichnissen WHEN der Check läuft THEN ein Lauf meldet alle Dubletten beider Verzeichnisse und endet mit Exit 1
- [x] GIVEN dieselbe Nummer je einmal in `docs/adr/` und `docs/factory/adr/` WHEN der Check läuft THEN Exit 0 (getrennte Nummernfolgen, Factory-ADR-063 D8)
- [x] GIVEN `docs/adr/` fehlt oder enthält keine getrackte `NNN-*.md` WHEN der Check läuft THEN Exit 0, sofern `docs/factory/adr/` ohne Dublette ist
- [x] GIVEN eine ungetrackte Datei oder `README.md` in `docs/adr/` WHEN der Check läuft THEN sie zählt nicht
- [x] GIVEN eine ADR-Datei in einem Unterordner von `docs/adr/` WHEN der Check läuft THEN sie zählt nicht
- [x] GIVEN ein Projekt ohne eigene Konfiguration WHEN der pre-push-Hook läuft THEN `docs/adr/` wird mitgeprüft
- [x] GIVEN die Factory-Doku zum Check (Skript-Kopf, `docs/factory/adr/README.md`, `OWNERSHIP.md`, Kommentar in `pre-push.sh`) WHEN die Änderung gemergt ist THEN sie nennt beide Verzeichnisse
- [x] GIVEN Factory-ADR-063 Q3 WHEN die Änderung gemergt ist THEN ein datierter Nachtrag hält fest, dass die Deploy-Freeze-ADR im Ursprungs-Repo seit nothra/tch-gastro-services#321 ADR-064 heißt und 032 dort nur noch die Session-Rotation bezeichnet
- [x] GIVEN der Nachtrag in Factory-ADR-063 WHEN er gelesen wird THEN er hält fest, dass der ausgelieferte Check auch `docs/adr/` eines Konsumenten prüft (getrennte Nummernfolgen nach D8 bleiben) und warum das Verzeichnis nicht konfigurierbar ist
- [x] GIVEN `git` kann die ADR-Liste eines der beiden Verzeichnisse nicht liefern (kein Repo, kaputter Index) oder ein Pfad enthält einen Zeilenumbruch WHEN der Check läuft THEN Exit 2 (fail-closed)
- [x] GIVEN Dateinamen mit Nicht-ASCII- oder Sonderzeichen in `docs/adr/` WHEN der Check läuft THEN Dubletten werden trotzdem erkannt

## Technische Notizen
Nicht-ADR 2026-12-26: `docs/adr/` im ausgelieferten Check mitprüfen – bewusst keine eigene ADR (Begründung: leicht
rücknehmbar; die Entscheidung steht im Nachtrag zu Factory-ADR-063).
<!-- Von /architecture befüllt oder eigene Notizen -->

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->

## Review-Findings
<!-- Wird durch /review befüllt -->

## Testunabhängigkeit
- Tests: Sub-Agent factory-test

## Refactoring
Nur Kommentare und Text, kein Verhalten geändert: Kommentar zum zusammengesetzten Fixture-Namen `conflict_147`,
Kommentarzeilen in `pre-push.sh` umbrochen, „zu Q3“ im Nachtrag zu Factory-ADR-063 eindeutig gemacht. Die Struktur
des Gates bleibt; das verschluckte `sort` steht als Kleinfund in `docs/factory/kleinfunde.md`.

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

PR-Shepherd 2026-12-26: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `feature/147-adr-kollision-projekt-adrs-pruefbar`
Erstellt: 2026-12-26 20:13
