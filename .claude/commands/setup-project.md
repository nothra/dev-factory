# /setup-project – Factory-Initialisierung für neues Projekt

Dieser Skill wird **einmalig nach dem Einbinden der Factory** ausgeführt – im Regelfall als erste Task in einem neuen oder
bestehenden Repo, in das die Factory nach `docs/factory/INSTALL.md` (Weg A oder Weg B) geholt wurde. Er analysiert das
Projekt und ersetzt die `{{…}}`-Platzhalter, die die Vorlagen der Anpassungsstellen mitbringen.

**Ausgangszustand nach dem Einbinden:** Die Anpassungsstellen (`scripts/checks/customization-points.txt`) liegen als Vorlage
vor – `CLAUDE.md`, `README.md`, `docs/factory/PROJECT-CONTEXT.md` mit `{{…}}`-Platzhaltern, `factory.config.yml` und
`.github/workflows/ci.yml` mit Platzhalter-Kommandos (Kommentar „ANPASSEN"). Alles andere sind übernommene
Factory-Dateien (`factory.lock`): **nicht ändern** – das Integritäts-Gate schlägt sonst fehl.

In einem bestehenden Projekt (Weg B) können `CLAUDE.md`, `README.md` oder `ci.yml` schon eigene Inhalte haben: diese behalten
und nur ergänzen, was fehlt.

## Aufgabe

1. **Projekt analysieren** – scanne alle relevanten Konfigurationsdateien:
   - Sprache/Framework: `pom.xml`, `build.gradle`, `package.json`, `go.mod`,
     `requirements.txt`, `pyproject.toml`, `Cargo.toml`, `*.csproj`
   - Tests: Suche nach Test-Verzeichnissen und Test-Framework-Abhängigkeiten
   - Linting/Formatierung: `.eslintrc`, `checkstyle.xml`, `.golangci.yml`, etc.
   - CI/CD: `.github/workflows/`
   - README, vorhandene ADRs

   In einem frisch aufgesetzten Repo gibt es meist noch keinen Anwendungscode – dann den geplanten Stack erfragen
   statt ihn zu raten.

2. **Erkenntnisse zusammenfassen** und dem Entwickler zur Bestätigung vorlegen:
   ```
   Erkannte Konfiguration:
   - Sprache: [erkannt]
   - Framework: [erkannt]
   - Build: [erkannt]
   - Tests: [erkannt]
   - Lint: [erkannt]
   Ist das korrekt? Was fehlt oder ist falsch?
   ```

3. **Offene Fragen stellen** für Punkte, die nicht automatisch erkennbar sind:
   - Projektname und kurze Beschreibung
   - Team-Name
   - Architekturstil (falls nicht aus Code ersichtlich)
   - Mindest-Coverage-Schwelle
   - Projektspezifische Konventionen

4. **Platzhalter befüllen** – alle `{{…}}`-Platzhalter in `docs/factory/PROJECT-CONTEXT.md`, `CLAUDE.md` und
   `README.md` durch echte Werte ersetzen; danach darf in diesen Dateien kein `{{` mehr stehen. Zeilen, für die es
   (noch) keinen Wert gibt, als „–" bzw. „noch offen" kennzeichnen, nicht leer lassen.

5. **Gate-Kommandos eintragen** – in `factory.config.yml` → `commands.*` die Platzhalter-Kommandos durch die des Stacks
   ersetzen (`lint` → pre-commit; `test`, `typecheck`, `format` → pre-push; `coverage` → Pipeline; `install` → neuer
   Worktree) und dieselben Kommandos gleichlautend in `.github/workflows/ci.yml` (Jobs `lint`, `test`, samt nötiger
   Setup-Schritte) eintragen. `scripts/checks/pre-commit.sh` und `scripts/checks/pre-push.sh` sind übernommene
   Factory-Dateien und lesen die Kommandos aus der Config – sie werden **nicht** geändert.
   `commands.test` ist beim Konsumenten seine Produkt-Suite – die Tests des Projekts, **nicht** die Factory-Suite
   (`scripts/checks/tests/run-tests.sh`). Die Factory-Dateien prüft der Required Check `factory-self-test` mit der
   Konsumenten-Teilmenge (Factory-ADR-068, Nachtrag 2026-12-13).

6. **Erste ADR anlegen** (optional) – falls bereits Architekturentscheidungen
   dokumentiert oder erkennbar sind.

7. **Factory-Config-Bootstrap** – `factory.config.yml` *mit Begründung* vervollständigen
   (siehe eigener Abschnitt unten). Nicht nur leere YAML hinstellen.

8. **Abschluss-Zusammenfassung** ausgeben:
   ```
   Factory initialisiert für: [Projektname]
   Tech-Stack: [Stack]
   Nächster Schritt: PR dieser Task mergen, dann Secret und Ruleset einrichten (docs/factory/INSTALL.md)
   ```

## Factory-Config-Bootstrap

> **Stage-2 advisory (ADR-009 #7):** Dieser Schritt schreibt **nur** die Datei
> `factory.config.yml`. Er ändert **kein** Laufzeitverhalten von `run-pipeline.sh`
> direkt — die Wirkung tritt erst beim nächsten Pipeline-Lauf über `load_config()` ein.

Ziel: dem Team einen **begründeten** Config-Vorschlag machen, nicht nur eine leere Datei.

### a) Ausgangs-Config erkennen

- **Vorlage aus `factory-sync.sh --init`** bzw. bei bestehenden Projekten aus `templates/` (Platzhalter-Kommandos mit Kommentar „ANPASSEN"): das ist der erwartete
  Ausgangszustand – die Platzhalter ersetzen und die Datei behalten; keine Rückfrage, ob sie überschrieben werden darf.
- **Bereits angepasste Config** (keine Platzhalter mehr): **nicht** stillschweigend überschreiben. Hinweisen und um
  Bestätigung bitten; ohne Bestätigung die Datei unangetastet lassen.

### b) Knöpfe + Begründung aus der einen Quelle

Alle Begründungs-/Trade-off-Texte leben **nur** in `factory.defaults.yml`
(Annotations-Konvention **ADR-011**: Tags `@reason` / `@tradeoff` am Knopf). Dieser
Skill **zitiert sie zur Laufzeit** aus den Defaults und hält **keine eigene Kopie**
(Anti-Drift, Spec nothra/tch-gastro-services#35 Kriterium C). Extraktion (verbindlich grep, Konvenienz yq):

```bash
yq eval '.skills | keys | .[]' factory.defaults.yml   # justierbare Skill-Knöpfe
grep -nE '#[[:space:]]*@(reason|tradeoff):[[:space:]]*[^[:space:]]' factory.defaults.yml
```

Biete **nur** die annotierten Knöpfe an (correct-by-construction). Die zwei v1-Knöpfe
**Modell-Tier** und **max_turns** sind **stack-unabhängig** — die Stack-Erkennung speist
`PROJECT-CONTEXT.md` und `commands.*`, **nicht** diese Knöpfe. Daher: Default aus den Defaults vorschlagen
und kurz erfragen, nicht aus dem Stack ableiten. Je Knopf **Begründung (@reason)** und,
wo vorhanden, **Trade-off (@tradeoff)** zeigen. Für Non-Negotiables/Gate-Existenz gibt es
**keinen** Knopf. **Coverage ist kein Config-Knopf** (lebt in `PROJECT-CONTEXT.md`,
ADR-009 §D) — nicht anbieten; sonst unbekannter Key → Gate fail-closed.

### c) Correct-by-construction schreiben

Nach Bestätigung `factory.config.yml` schreiben — **nur** in den Defaults bekannte
Knöpfe, keine unbekannten Keys, keine Begründungs-Kopie (höchstens ein **Verweis** auf
`factory.defaults.yml` ohne `@tag:`-Body). Grundlage ist die Vorlage aus a); fehlt sie, dient
`factory.config.yml.example` als Vorlage.

### d) Über das Gate validieren — sonst keine Datei hinterlassen

```bash
bash scripts/checks/config-validation-check.sh
```

- **Exit 0:** Config gültig → behalten.
- **Exit ≠ 0:** **Keine** ungültige Datei hinterlassen — die Änderung an `factory.config.yml` zurücknehmen
  (bzw. den Vorschlag verwerfen) und melden, warum das Gate fehlschlug. Die Task gilt **nicht** als fertig mit
  ungültigem Artefakt.

Spätere Einzelanpassungen laufen über `/configure-factory`.

## Output

- `docs/factory/PROJECT-CONTEXT.md`, `CLAUDE.md` und `README.md` ohne `{{…}}`-Platzhalter
- `factory.config.yml` mit den Gate-Kommandos des Stacks in `commands.*` und begründetem Vorschlag der übrigen Knöpfe
  (Gate-grün) – eine bereits angepasste Config nur nach Bestätigung geändert
- `.github/workflows/ci.yml` mit denselben Kommandos wie `commands.lint` bzw. `commands.test`
- Optional: eine erste ADR unter `docs/adr/` (`NNN-initial-architecture.md`)

## Hinweis

Dieser Skill ist für Stage 2 (manuell) ausgelegt. Er wird nicht durch
`run-pipeline.sh` aufgerufen – nur einmalig vom Entwickler. Laufende
Einzelknopf-Anpassungen danach: `/configure-factory`.
