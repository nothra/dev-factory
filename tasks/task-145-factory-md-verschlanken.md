# Task 145: factory-md-verschlanken

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
`docs/factory/FACTORY.md` (v0.12.0: 184 Zeilen, 13.363 Bytes) wird in jeder Session und jedem Pipeline-Schritt geladen und enthält Doppelungen und Details, die anderswo kanonisch stehen. v0.12.0 hat gegenüber v0.11.0 rund 0,9 KB hinzugefügt.

Der Deckel aus Factory-ADR-047 §4 (38.000 Bytes) gilt für den gesamten `@import`-Kontext. In diesem Repo sind 31.320 Bytes belegt, in einem Konsumenten mit größerer `PROJECT-CONTEXT.md` 37.399 Bytes. Dort bleiben rund 600 Bytes: Wächst der ausgelieferte Teil beim nächsten Update stärker, wird der Pre-Push-Check rot.

Nicht Teil:

- Wiederverwendungs-Stufe in `/implement` (#42)
- Deckel als CI-Required-Check (#119)
- `CLAUDE.md` und `PROJECT-CONTEXT.md` bestehender Konsumenten (gehören dem jeweiligen Projekt)

## Akzeptanzkriterien
Volltext (GIVEN/WHEN/THEN): [`spec-145`](../docs/specs/spec-145-factory-md-verschlanken.md)

- [x] **AK1** Regel-Inventar vollständig, jeder neue Ort belegt
- [x] **AK2** Ausgelagerte Regeln sind per Verweis oder „Laden bei"-Trigger auffindbar
- [x] **AK3** Agent-Rollen: Tabelle unverändert, Klassen nur knapp erklärt, Verweis auf ADR-071/072
- [x] **AK4** Guardrails ohne Doppelungen; `install-hooks.sh`, `commit-msg`-Hook und `install-yq.sh` bleiben genannt
- [x] **AK5** „Self-Improvement Loop" entfernt, Prinzip 6 trägt `/codify`
- [x] **AK6** Alle „Laden bei"-Trigger erhalten
- [x] **AK7** `clean-code.md`: TypeScript-Regel auf höchstens zwei Sätze plus Verweis
- [x] **AK8** Volltext in `lessons/code-style.md`, Zeile in `INDEX.md`, Trigger um `/implement` ergänzt
- [x] **AK9** Referenz-, Begriffs- und Ownership-Regel nur in einer der beiden Projektdateien
- [x] **AK10** Container-Lauf in `PROJECT-CONTEXT.md` gekürzt, `colima` und `FACTORY_FORCE_FULL_SUITE=1` bleiben
- [x] **AK11** Vorlagen geprüft, Ergebnis je Vorlage festgehalten
- [x] **AK12** Alle vier Dateien kleiner; Werte vorher/nachher in Task-Datei und PR-Body
- [x] **AK13** Deckel-Grenzen unverändert, im Kommentar begründet, Check grün
- [x] **AK14** Nachtrag Factory-ADR-047 und CHANGELOG-Eintrag
- [x] **AK15** Betroffene Guards angepasst statt abgeschwächt
- [x] **AK16** Lint, beide Suiten und Pre-Push grün

## Technische Notizen
Kürzungskandidaten (Einsparungen geschätzt):

| Stelle | Kürzung | ca. |
|---|---|---|
| Agent-Rollen | Tabelle behalten, Erklärung der Ausführungsklassen auf Factory-ADR-071/072 verweisen | 0,7 KB |
| Guardrails | Doppelungen mit Prinzip 7 und den Kern-Kurzregeln streichen, `yq`-Regel kürzen (muss geladen bleiben) | 0,7 KB |
| Pipeline-Übersicht | Messen/Telemetrie auf einen Verweis nach `OPERATING.md` kürzen | 0,2 KB |
| „Laden bei"-Trigger | Beschreibungen straffen, Trigger erhalten | 0,5 KB |
| Self-Improvement Loop | streichen (steht in Prinzip 6) | 0,3 KB |
| `guidelines/clean-code.md` | TypeScript-Abschnitt zu Fallbacks als Lesson auslagern, Kernsatz bleibt | 1,0 KB |

Zusätzlich zu prüfen (die ersten beiden gehören zum Dauerkontext dieses Repos, zusammen 7.291 Bytes, und entlasten bestehende Konsumenten nicht):

| Datei | Prüfpunkte |
|---|---|
| `CLAUDE.md` (1.159 Bytes) | Referenz- und Begriffsregel stehen auch in `PROJECT-CONTEXT.md` → „Konventionen", Ruleset `protect-main` und `start-work.sh` auch in `FACTORY.md`: je Regel einen Ort festlegen |
| `docs/factory/PROJECT-CONTEXT.md` (6.132 Bytes) | „Build, Test, Lint" (größter Abschnitt, rund 1,8 KB): Details zum Container-Lauf auslagern; „Konventionen" und „Architektur": Doppelungen mit `CLAUDE.md`, `OWNERSHIP.md` und ADRs; Abschnitte ohne Inhalt (Projekt-Labels, Stolpersteine) kürzen |
| `templates/CLAUDE.md`, `templates/docs/factory/PROJECT-CONTEXT.md` | schon schlank (zusammen 3.256 Bytes); nur kleine Überschneidungen: Ruleset/`start-work.sh` mit `FACTORY.md`, Anpassungsstellen mit `customization-points.txt`. Betrifft neue Konsumenten |

- Keine geltende Regel geht verloren: Beleg über ein Regel-Inventar vorher/nachher.
- Mehrere Tests in `scripts/checks/tests/run-tests.sh` prüfen Abschnitte und Formulierungen der `FACTORY.md`; betroffene Guards werden bewusst angepasst, nicht entfernt.
- Tests in `scripts/project/tests/run-tests.sh` setzen Teile von `CLAUDE.md` und `PROJECT-CONTEXT.md` voraus (beide Imports, Liste der Anpassungsstellen, Label-Tabelle, erlaubte Stellen für Herkunftsbegriffe).
- Kriterium für das Auslagern bleibt Factory-ADR-047 §1.

## Regel-Inventar (AK1)
Ergebnis: **B** behalten · **V** verdichtet · **U** verschoben · **D** Doppelung entfernt. Ohne Dateiangabe: `docs/factory/FACTORY.md`.

### FACTORY.md

| Regel / Aussage (alter Ort) | Neuer Ort | Erg. |
|---|---|---|
| Pipeline: Reihenfolge, Zweck je Skill, ADR-Trigger, Rücksprung bei Findings, `PR_SHEPHERD=true` | Pipeline-Übersicht (kürzeres Diagramm) | V |
| Phase 1 interaktiv, Phase 2 automatisierbar | Diagramm; kanonisch `OPERATING.md` → „Die zwei Phasen der Factory" | D |
| `/bug-fix` als Einstieg, Stage 2 und Stage 3 | Pipeline-Übersicht | B |
| Messung je Lauf, `/daily-metrics`, `FACTORY_METRICS_ISSUE`; Telemetrie, `--no-telemetry`, Ablage, personenfrei | Pipeline-Übersicht → „Messen" | V |
| Messung fail-open, ADR-Verweise 006/045/049 | `OPERATING.md` §0.5, §5.2 (verlinkt) | D |
| `/post-merge-verify` nach dem Merge | Pipeline-Übersicht; ADR-007 in `OPERATING.md` §5.3 | V |
| Kriterium, was geladen bleibt und was ausgelagert wird | Factory-ADR-047 §1 (verlinkt) | D |
| „Laden bei"-Trigger je Guideline und Lesson | Bedarfsgesteuert laden; `code-style.md` zusätzlich `/implement` | B |
| `token-efficiency.md` nie automatisch laden | Bedarfsgesteuert laden; Begründung in der Datei selbst (§5) | V |
| Rollen-Tabelle (Persona, Schreibrecht, Klasse) | Agent-Rollen | B |
| isoliert: eigene Definition, ohne `Edit`/`Write`, `Bash` nur per Anweisung begrenzt | Agent-Rollen | V |
| isoliert und unabhängig ohne Sitzungsverlauf; Verhalten ohne Sub-Agent (kein Report, Vermerk, Session arbeitet selbst) | Factory-ADR-071 D1/D5, Factory-ADR-072 E1/E4 (verlinkt), dazu die Skills | D |
| unabhängig, delegiert, in der Session: Bedeutung | Agent-Rollen, je ein Halbsatz | V |
| Kein Commit ohne `pre-commit.sh`, kein Push ohne `pre-push.sh` | Guardrails | B |
| Hook ist lokales Feedback, fail-closed ist das Ruleset | Kern-Kurzregel 1; Factory-ADR-029 über `git-workflow.md` | D |
| Hooks nur aus `install-hooks.sh`, einmal je Clone, drei Hooks | Guardrails | V |
| `commit-msg`-Hook lehnt `--help`/`-h` ab | Kern-Kurzregel 5 | D |
| `yq` in CI nur aus `install-yq.sh`, kein eigener Download, Muster für jedes Fremd-Binary | Guardrails; Version und SHA-256: `OPERATING.md` §5.4 | V |
| Offene Checkbox → kein Done | Work Tracking | D |
| Letzte Checkbox und Notizen vor dem Merge auf dem Feature-Branch, danach nur per PR | Guardrails | B |
| Dauerkontext gedeckelt; verdichten oder als Lesson auslagern | Guardrails | V |
| Deckel misst Zeilen und Bytes, wirkt lokal und in CI nur mittelbar | Factory-ADR-047 §4 (verlinkt) | D |
| Circuit Breaker: max. 3 Iterationen, dann eskalieren | Guardrails | B |
| Neue Session für `/implement` (Empfehlung) | Guardrails | B |
| `start-work.sh` und `/requirements` im Regelfall in derselben Session | `git-workflow.md` → „Eine Task = Eine Session" (verlinkt) | D |
| Nie manuell branchen, eigener Worktree je Task | Guardrails | V |
| Worktree nach dem Merge entfernen | Kern-Kurzregel 8 | D |
| `/codify` nach jedem Feature, Fehler werden Regeln | Prinzip 6; Ablauf: `OPERATING.md` §5.1 | D |

### clean-code.md, CLAUDE.md, PROJECT-CONTEXT.md

| Regel / Aussage (alter Ort) | Neuer Ort | Erg. |
|---|---|---|
| `clean-code.md`: kein Fallback/Guard, wenn der Typ `undefined` ausschließt; bei echter Unsicherheitsquelle behalten | Kernsatz in `clean-code.md` → Strukturregeln | V |
| `clean-code.md`: Begründung, Smell und ausführliche Regel dazu | `lessons/code-style.md` (Text unverändert), Zeile in `lessons/INDEX.md` | U |
| `CLAUDE.md`: Issue → `start-work.sh` → PR, Squash | `CLAUDE.md` | V |
| `CLAUDE.md`: Push auf `main` lehnt das Ruleset ab | Kern-Kurzregel 1 | D |
| `CLAUDE.md`: Ownership-Zeile je neuer Datei | `CLAUDE.md` | B |
| `CLAUDE.md`: Referenzen qualifizieren | `PROJECT-CONTEXT.md` → Konventionen (stand dort schon) | D |
| `CLAUDE.md`: keine projektspezifischen Begriffe in Skripten, Skills, Guidelines, ADRs, Lessons | `PROJECT-CONTEXT.md` → Konventionen (vorher stand dort nur die engere Begriffsliste) | U |
| `PROJECT-CONTEXT.md`: Docker erwartet, ohne Docker Warnung, Host-Lauf erzwingen | Build, Test, Lint | V |
| `PROJECT-CONTEXT.md`: Container-Lauf auf einer Kopie des Arbeitsstands, Laufzeiten, Exit-Verhalten | Kommentar in `factory.config.yml` (verlinkt) | D |
| `PROJECT-CONTEXT.md`: Vorab-Prüfung von Docker | Build, Test, Lint (Skriptpfad) | V |
| `PROJECT-CONTEXT.md`: Anpassungsstellen, Drift-Guard, Releases | Architektur | B |
| `PROJECT-CONTEXT.md`: Bedeutung der Seiten `factory`/`project` | `OWNERSHIP.md` (verlinkt), `CLAUDE.md` | D |
| `PROJECT-CONTEXT.md`: Hinweis auf Factory-ADR-063 | Tabelle „Projekt" und „Releases" | D |
| `PROJECT-CONTEXT.md`: keine Projekt-Labels, Ort neuer Projekt-Lessons | Projekt-Labels, Bekannte Stolpersteine | V |

### Vorlagen (AK11)

- `templates/CLAUDE.md`: **bewusst behalten.** Der Satz zum Ruleset überschneidet sich mit Kern-Kurzregel 1, trägt aber als
  einzige Stelle den Verweis auf die Einrichtung in `NEW-PROJECT.md`; der Rest gilt nur für Konsumenten.
- `templates/docs/factory/PROJECT-CONTEXT.md`: **angepasst.** Die Aufzählung der Anpassungsstellen doppelte
  `scripts/checks/customization-points.txt`; jetzt Verweis mit „soweit vorhanden" (`CHANGELOG.md` und `release.yml` haben
  absichtlich keine Vorlage und fehlen nach `--init` zunächst).
- Alle Platzhalter beider Vorlagen sind unverändert.

## Messung (AK12)

| Datei | vorher (`fd158e2`) | nachher | Differenz | Seite |
|---|---:|---:|---:|---|
| `docs/factory/FACTORY.md` | 13.363 | 11.307 | −2.056 | `factory` |
| `docs/factory/guidelines/clean-code.md` | 4.083 | 3.190 | −893 | `factory` |
| `docs/factory/PROJECT-CONTEXT.md` | 6.132 | 5.527 | −605 | `project` |
| `CLAUDE.md` | 1.159 | 785 | −374 | `project` |
| **Dauerkontext gesamt** | **31.320** | **27.392** | **−3.928** | |

Beim Konsumenten kommen **2.949 Bytes** an (Seite `factory`). Der Konsument mit 37.399 Bytes läge damit bei 34.450 Bytes, also
3.550 statt 601 Bytes unter dem Deckel.

## Umsetzungsnotizen
- Kein ADR-Trigger: nur Ort und Wortlaut von Regeln ändern sich (E5, Nachtrag in Factory-ADR-047).
- „Messen" ist nur leicht gekürzt: fünf Guards (nothra/tch-gastro-services#314, nothra/tch-gastro-services#334) verlangen Messung,
  Telemetrie, Abschalter und Ablage in `FACTORY.md`; ein bloßer Verweis hätte sie abgeschwächt (F3).
- Neue Guards zu #145: Skills und Situationen je „Laden bei"-Trigger (mit Mutation), Pflichtregeln und Doppelungen in den
  Guardrails, Prinzip 6, Kernsatz und Umfang der TypeScript-Lesson, ein Ort je Projektregel. Entfallen ist nur die Prüfung auf
  die Überschrift „Self-Improvement Loop".
- F2: Der Verweis „siehe oben" in `lessons/factory-workflow.md` zeigt jetzt auf `code-style.md`.

## Offene Fragen
Keine. Entscheidungen E1–E5 (2026-12-26) stehen in der Spec: Deckel bleibt bei 38.000 Bytes, kein festes Größenziel,
TypeScript-Kernsatz bleibt geladen, Projektdateien dieses Repos werden gekürzt.

## Testunabhängigkeit
- Tests: Sub-Agent factory-test

## Review-Findings
Runde 1 (2026-12-26): APPROVED, 0 kritisch, 0 wichtig, 7 Nitpicks – alle behoben. Details: [`review-145.md`](review-145.md).

## Refactoring-Notizen
Kein neues Verhalten, gleiche Zahl an Prüfungen; die Doku-Texte und die gemessenen Byte-Werte sind unverändert.

- Doppelte Abschnitts-Extraktion beider Suiten als Helfer `md_section` nach `scripts/checks/tests/lib/assert-helpers.sh` gezogen.
- Guards zu #145 in `scripts/checks/tests/run-tests.sh`: `--help`-Prüfung in die Schleife der Doppelungen aufgenommen, irreführende
  Namen der Mutations-Dateien ersetzt, `word_list` ist jetzt lokal.
- `factory.config.yml`: überlange Kommentarzeile umbrochen.

## Codify-Notizen
Zwei Factory-Lessons, Details: [`codify-145.md`](codify-145.md).

- `lessons/testing.md`: Suchwörter eines Wortlisten-Guards müssen an der geprüften Stelle eindeutig sein; Mutation je Suchwort.
- `lessons/factory-workflow.md`: „Doppelung" gilt beim Kürzen nur bei gleicher Reichweite beider Fassungen.

## PR-Shepherd
PR-Shepherd 2026-12-26: lokale Gates grün, CI ohne roten Check (Selbsttests liefen noch) – Draft wird nach diesem Commit aufgelöst
und der Merge angefordert.

---
Branch: `docs/145-factory-md-verschlanken`
Erstellt: 2026-12-26 10:39
