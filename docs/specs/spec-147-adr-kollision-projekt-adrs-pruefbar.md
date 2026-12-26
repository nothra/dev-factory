# Spec: ADR-Nummern-Kollision auch für Projekt-ADRs prüfen

Issue #147 · Herkunft: Kleinfund aus dem Review von nothra/tch-gastro-services#321

## Kontext
`scripts/checks/adr-number-collision-check.sh` prüft nur `docs/factory/adr/`. Parallele Branches können auch unter
`docs/adr/` dieselbe Nummer vergeben, ohne Git-Konflikt. Ein Konsument braucht dafür heute einen eigenen Check mit
eigenem Parsing.

## Scope
**Inbegriffen:** der Check prüft `docs/factory/adr/` und `docs/adr/` immer und je für sich; Doku zum Check;
Nachtrag in Factory-ADR-063.

**Nicht inbegriffen:** konfigurierbare oder weitere Verzeichnisse; Änderung des Namensmusters `NNN-*.md`;
Ablösen des projekteigenen Checks im Ursprungs-Repo; Umnummerieren vorhandener Dubletten.

## Entscheidungen
- `docs/adr/` wird ohne Konfiguration geprüft – es ist in der Factory der feste Ort für Projekt-ADRs.
- Fehlendes oder leeres ADR-Verzeichnis besteht (neues Projekt ohne ADR). Das weicht vom Check des Ursprungs-Repos ab,
  der „keine ADR gefunden" als Fehler wertet.
- Folge: Ein Konsument mit vorhandenen Dubletten in `docs/adr/` wird nach dem Update beim Push blockiert.

## Akzeptanzkriterien
- [ ] GIVEN zwei getrackte ADRs mit gleicher Nummer in `docs/adr/` WHEN `adr-number-collision-check.sh` läuft THEN Exit 1; die Meldung nennt Nummer, beide Dateien und das Verzeichnis `docs/adr/`
- [ ] GIVEN zwei getrackte ADRs mit gleicher Nummer in `docs/factory/adr/` WHEN der Check läuft THEN Exit 1 wie bisher, mit Nennung von `docs/factory/adr/`
- [ ] GIVEN Dubletten in beiden Verzeichnissen WHEN der Check läuft THEN ein Lauf meldet alle Dubletten beider Verzeichnisse und endet mit Exit 1
- [ ] GIVEN dieselbe Nummer je einmal in `docs/adr/` und `docs/factory/adr/` WHEN der Check läuft THEN Exit 0 (getrennte Nummernfolgen, Factory-ADR-063 D8)
- [ ] GIVEN `docs/adr/` fehlt oder enthält keine getrackte `NNN-*.md` WHEN der Check läuft THEN Exit 0, sofern `docs/factory/adr/` ohne Dublette ist
- [ ] GIVEN eine ungetrackte Datei oder `README.md` in `docs/adr/` WHEN der Check läuft THEN sie zählt nicht
- [ ] GIVEN eine ADR-Datei in einem Unterordner von `docs/adr/` WHEN der Check läuft THEN sie zählt nicht
- [ ] GIVEN ein Projekt ohne eigene Konfiguration WHEN der pre-push-Hook läuft THEN `docs/adr/` wird mitgeprüft
- [ ] GIVEN die Factory-Doku zum Check (Skript-Kopf, `docs/factory/adr/README.md`, `OWNERSHIP.md`, Kommentar in `pre-push.sh`) WHEN die Änderung gemergt ist THEN sie nennt beide Verzeichnisse
- [ ] GIVEN Factory-ADR-063 Q3 WHEN die Änderung gemergt ist THEN ein datierter Nachtrag hält fest, dass die Deploy-Freeze-ADR im Ursprungs-Repo seit nothra/tch-gastro-services#321 ADR-064 heißt und 032 dort nur noch die Session-Rotation bezeichnet
- [ ] GIVEN der Nachtrag in Factory-ADR-063 WHEN er gelesen wird THEN er hält fest, dass der ausgelieferte Check auch `docs/adr/` eines Konsumenten prüft (getrennte Nummernfolgen nach D8 bleiben) und warum das Verzeichnis nicht konfigurierbar ist

## Fehlerszenarien
- [ ] GIVEN `git` kann die ADR-Liste eines der beiden Verzeichnisse nicht liefern (kein Repo, kaputter Index) oder ein Pfad enthält einen Zeilenumbruch WHEN der Check läuft THEN Exit 2 (fail-closed)
- [ ] GIVEN Dateinamen mit Nicht-ASCII- oder Sonderzeichen in `docs/adr/` WHEN der Check läuft THEN Dubletten werden trotzdem erkannt

## Offene Fragen
Keine.
