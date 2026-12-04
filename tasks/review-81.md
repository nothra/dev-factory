# Review: Task 81

> Runde 2 (Logik, Code-Qualität, Architektur) – Stand `f1baa1f`, 2026-12-04. Prüft den Rework von Runde 1
> (`cb06eed`). Beleg: `bash scripts/project/checks/factory-suite-gate.sh` → 3051 grün, 0 rot, alle 27 #81-Assertions grün.

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)

_(keine)_

## Nitpicks (optional)

- [ ] N1 [docs/factory/OPERATING.md:457] „jeder Pipeline-Skill unter `FACTORY_STAGE=3`" zählt sechs Skills auf, `/pr-shepherd` (auch ein Pipeline-Skill, der die Regel trägt) fehlt. Sachlich vertretbar, weil `/pr-shepherd` eigene Typen hat (`REVIEW_CONFLICT`, `CI_FAILURE` …), die Formulierung „jeder" passt aber nicht ganz zur Liste. Vorschlag: „die Pipeline-Skills `/implement` … `/codify`".
- [ ] N2 [scripts/checks/tests/run-tests.sh, `stage3_rule_block_81` / `grep -vxFf`] Aus Runde 1 bewusst offen gelassen (N2/N5): mehrere Anker je Datei werden zu einem Block zusammengefügt, `grep -vxFf` entfernt Zeilen, nicht gezielt den Block. Wie in Runde 1 festgestellt, führen alle Grenzfälle nur zu einem falschen Rot, nie zu einem falschen Grün.
- [ ] N3 [scripts/checks/tests/run-tests.sh, `pipeline_skills_81`] Der Kommentarfilter greift nur bei ganzen Kommentarzeilen. Ein `run_skill "x"` in einem Kommentar am Zeilenende (`foo # run_skill "x"`) würde als Aufruf gezählt. Das ergibt höchstens ein falsches Rot („Command-Datei fehlt"). Heute gibt es keinen solchen Fall.

## Rework Runde 1 – Nachweis

- W1 erledigt: vor jeder Mutation wird eine frische `mut/`-Kopie angelegt (Vorfall-, unqualifiziert-, INCOMPLETE_OUTCOME- und ADR-004-Test).
- W2 erledigt: `flat_286` und `assert_contains_286` für die Prosa-Prüfungen in `implement.md` und `pr-shepherd.md`.
- W3 erledigt: in der Interrupt-Tabelle von `OPERATING.md` nennt die Zeile `MISSING_INFO` jetzt die Pipeline-Skills als Auslöser.
- W4 erledigt: in den Skill-Texten steht `INCOMPLETE_OUTCOME` nicht mehr, nur noch `MISSING_INFO`. Der Guard verbietet den Typ zusätzlich im Regel-Punkt, ein Mutationstest belegt das.
- W5 erledigt: CHANGELOG-Eintrag unter „Geändert".
- W6 erledigt: `grep -o` über alle Aufrufformen. Der Extraktionstest deckt `if`, `||`, Einrückung, Duplikate, die Definition `run_skill() {` und Kommentarzeilen ab.
- N1, N3 und N4 aus Runde 1 erledigt: sieben Skills einzeln geprüft; die Aktion des Menschen ist als Pflicht gekennzeichnet (Default `/architecture` erklärt); `implement.md` hat beim ADR-Trigger-Check den Hinweis „(unter `FACTORY_STAGE=3`: Interrupt)"; `review.md` hat keine doppelte Stage-3-Überschrift mehr; der Vorfall-Verweis ist nur qualifiziert gültig, ein Test belegt das.

## Positives

- Alle sieben AK sind am Live-Stand belegt: Guard grün auf `.claude/commands/`, Skill-Liste aus `run-pipeline.sh:745–827` (neun Aufrufe, sieben Skills); Funktionsdefinition und Kommentarzeilen werden korrekt ignoriert.
- AK5 ist für jeden Skill einzeln belegt. Die Mutation entfernt nur die Ankerzeile, die eingerückten Folgezeilen bleiben stehen. Der Guard erkennt die Regel also nur über den Anker und wird nicht von verbleibenden Verweisen grün gehalten.
- Der Regel-Text passt zur Signatur von `raise-interrupt.sh` (`<task-id> <typ> <nachricht> [aktion]`). Der Hinweis auf den irreführenden Default `/architecture` steht am Ort.
- Die Aufteilung der Suiten nach ADR-064 D6 ist eingehalten (ausgelieferte Suite, nichts Projektspezifisches). Verweise sind qualifiziert, keine Herkunftsbegriffe außerhalb der erlaubten Stellen, `pr-shepherd.md` ist unverändert (AK3).
- Die Folgefehler nach dem Apply (#264-Drift-Guard, C1-Begriffe) sind am Ort kommentiert und in der Task-Datei festgehalten.

## Empfehlung
APPROVED
