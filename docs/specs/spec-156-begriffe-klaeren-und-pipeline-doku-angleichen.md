# Spec: Begriffe der Factory klären und Pipeline-Doku angleichen

Gemeinsame Spec für #156 (führend) und #117; derselbe PR schließt beide Issues.

## Kontext

Die Factory verwendet zentrale Begriffe mehrdeutig, und keine Stelle definiert sie:

- **Stage** meint die Betriebsart (Stage 2 manuell, Stage 3 automatisiert), beginnt ohne Erklärung bei 2 und steht daneben
  für die „CI-Stage `verify`".
- **Phase** meint die zwei Phasen der Factory (Anforderung schärfen, Umsetzung) und zugleich Phase 1 bis 7 in
  `scripts/run-pipeline.sh` und `/pipeline`.
- **Schritt, Agent, Gate, Pipeline** und verwandte Begriffe haben je nach Dokument verschiedene Bedeutungen.

Dazu beschreibt `.claude/commands/pipeline.md` Verhalten, das `scripts/run-pipeline.sh` nicht hat (#117), und
`.claude/commands/bug-fix.md` behauptet, `run-pipeline.sh` rufe danach `/review` auf. Eine zusammenhängende Erklärung der
drei Workflows fehlt.

**Zielgruppe:** Entwickler, die die Factory einbinden oder bedienen, und Agenten, die Skills ausführen.

## Entscheidungen

- **D1 · „Stage" als Betriebsart entfällt.** Texte sagen „automatisch" und „manuell" (Entwickler,
  2026-12-28).
- **D1a · `FACTORY_STAGE=3` wird `FACTORY_RUN_MODE=AUTOMATIC`.** `run-pipeline.sh` setzt den Wert für jeden Agenten-Aufruf.
  Ist die Variable nicht gesetzt oder steht sie auf `MANUAL`, gilt der manuelle Weg; die Factory setzt `MANUAL` nirgends
  selbst. Der alte Name entfällt ohne Übergang: Kein Skript wertet ihn aus, und ein Update liefert Skript und Skills
  zusammen. Das weicht bewusst von der Randbedingung in #156 ab, die den Namen beibehält (Entwickler, 2026-12-28).
- **D2 · „Stage" bezeichnet eine Umgebung**, die eine Änderung bis zur Produktion durchläuft (DEV, INT, Produktion)
  (Entwickler, 2026-12-28). Das entspricht gängigem Sprachgebrauch. Verbreitet ist daneben „Stage" als Abschnitt einer
  CI/CD-Pipeline (z. B. in GitLab CI und Jenkins); diese Bedeutung nutzt die Factory nicht, das Glossar grenzt sie ab.
  Welche Umgebungen es gibt, legt das Projekt fest.
- **D3 · „Phase" meint nur die zwei Phasen der Factory.** Die sieben Abschnitte der Pipeline heißen „Schritt 1" bis
  „Schritt 7", auch in den Ausgaben und Kommentaren von `scripts/run-pipeline.sh`. Das weicht bei den Ausgabetexten
  bewusst von „Nur Doku" in #156 ab (Entwickler, 2026-12-28).
- **D4 · Kein neuer Drift-Guard**, der Doku und Skript automatisch vergleicht (Entwickler, 2026-12-28). Bestehende Tests
  werden nur angepasst, soweit sie geänderte Texte prüfen.
- **D5 · Orte.** Das Glossar wird eine eigene Datei `docs/factory/GLOSSAR.md`. Die drei Workflows stehen in
  `OPERATING.md` beim Abschnitt „Die zwei Phasen der Factory", der kanonischen Quelle des Ablaufs.
- **D6 · Historische Texte bleiben.** ADRs, Lessons, Changelog, alte Specs und Task-Dateien werden nicht umgeschrieben. Das
  Glossar ordnet „Stage 2", „Stage 3" und `FACTORY_STAGE=3` als frühere Bezeichnungen zu. Einzige Ergänzung ist ein
  Nachtrag in Factory-ADR-004, die den alten Namen festlegt.

## Scope

**Inbegriffen:**
- `docs/factory/GLOSSAR.md` mit Zeile in `docs/factory/OWNERSHIP.md` (Seite `factory`)
- Begriffe in `README.md`, `QUICKSTART.md`, `FACTORY.md`, `OPERATING.md`, `docs/factory/agents/`, `docs/factory/guidelines/`,
  `.claude/commands/` und `.claude/agents/`
- Erklärung der drei Workflows mit zwei Mermaid-Diagrammen nach dem Entwurf in #156
- `pipeline.md` und `bug-fix.md` an das Skript angleichen
- Ausgabetexte und Kommentare in `scripts/run-pipeline.sh` (D3) und die Tests, die geänderte Texte prüfen
- Umbenennung der Variable (D1a) in `scripts/run-pipeline.sh`, Skills, Sub-Agenten, Doku und Tests, dazu der Nachtrag in
  Factory-ADR-004
- Zeile `tasks/pipeline-stuck-*.md` in `docs/factory/gitignore.factory` und der Eintrag in `docs/factory/kleinfunde.md`

**Nicht inbegriffen:**
- Änderungen an Ablauf, Gates, Exit-Codes, Statuszeilen oder weiteren Umgebungsvariablen der Pipeline
- Umbenennung von Dateien, Skills oder Sub-Agenten
- Anpassung projekteigener Dateien in Konsumenten-Repos
- Historische Texte (D6) und andere Bedeutungen von „Phase" in Skripten außerhalb der Pipeline (z. B. `factory-sync.sh`)
- Umsetzungs-Empfehlung am Ende von Phase 1 (#115)

## Akzeptanzkriterien

### Glossar
- [ ] **AK156.1 · Begriffe** GIVEN `docs/factory/GLOSSAR.md` WHEN jemand einen Begriff nachschlägt THEN sind dort mindestens
  Phase, Stage, Schritt, Pipeline, Skill, Command, Agent, Sub-Agent, Rolle, Persona, Perspektive, Gate, Hook, Check, Guard,
  Task und Lauf definiert, jeder mit einer Bedeutung. Wo zwei Bedeutungen bleiben, sind beide benannt und unterscheidbar.
- [ ] **AK156.2 · Beziehungen** GIVEN das Glossar WHEN jemand die Begriffe einordnen will THEN erklärt es, wie Phase,
  Schritt, Skill, Rolle, Persona und Sub-Agent zusammenhängen und was Betriebsart und Phase unterscheidet.
- [ ] **AK156.3 · Stage** GIVEN der Eintrag „Stage" WHEN jemand auf „Stage 3" in einem alten Text oder auf
  `FACTORY_STAGE=3` stößt THEN findet er dort die Bedeutung nach D2, die Abgrenzung zur CI/CD-Stage und die Zuordnung der
  früheren Bezeichnungen, bei der Variable mit dem neuen Namen `FACTORY_RUN_MODE`.
- [ ] **AK156.4 · Schritt** GIVEN der Eintrag „Schritt" WHEN jemand „Schritt 6" liest THEN ist klar, ob Schritt 6 der
  Pipeline oder ein Schritt innerhalb eines Skills gemeint ist; die Doku nennt im zweiten Fall den Skill dazu.
- [ ] **AK156.5 · Einbindung** GIVEN die ausgelieferte Doku WHEN der PR fertig ist THEN verweisen `FACTORY.md` und
  `OPERATING.md` auf das Glossar, es wird nicht per `@import` geladen, `OWNERSHIP.md` führt es auf der Seite `factory`,
  und `ownership-check.sh` sowie `import-context-limit-check.sh` sind grün.

### Einheitliche Verwendung
- [ ] **AK156.6 · Kein „Stage" als Betriebsart** GIVEN die Dateien im Scope WHEN man nach `Stage 2`, `Stage 3`, `Stage-2`
  und `Stage-3` sucht THEN gibt es außerhalb des Glossars keinen Treffer, und
  „CI-Stage `verify`" ist nach dem Glossar benannt.
- [ ] **AK156.7 · „Phase" eindeutig** GIVEN die Dateien im Scope und `scripts/run-pipeline.sh` WHEN dort „Phase" steht THEN
  meint es Phase 1 oder Phase 2 der Factory. Die Pipeline gibt „Schritt 1" bis „Schritt 7" aus, das Rework nach dem Review
  „Schritt 2b". Keine Nummerierung in der Doku widerspricht dieser Zählung.
- [ ] **AK156.8 · Übrige Begriffe** GIVEN `README.md`, `QUICKSTART.md`, `FACTORY.md`, `OPERATING.md`, Skills, Sub-Agenten und
  Personas WHEN sie einen Glossar-Begriff verwenden THEN widerspricht die Verwendung der Definition nicht.
- [ ] **AK156.9 · Verhalten unverändert** GIVEN `scripts/run-pipeline.sh` WHEN man den Diff liest THEN ändert er nur
  Kommentare, Ausgabetexte und den Namen der Variable (D1a). Statuszeilen, Exit-Codes und Reihenfolge sind gleich, beide
  Test-Suiten sind grün.

- [ ] **AK156.14 · `FACTORY_RUN_MODE`** GIVEN ein Pipeline-Lauf WHEN `run-pipeline.sh` einen Agenten aufruft THEN steht
  `FACTORY_RUN_MODE=AUTOMATIC` in dessen Umgebung, belegt durch einen Test, der die Umgebung des Aufrufs prüft. Die
  Interrupt-Regeln in Skills, Sub-Agenten, Persona, `OPERATING.md` und `git-workflow.md` nennen denselben Namen und Wert.
  `FACTORY_STAGE` kommt außerhalb historischer Texte (D6) und des Glossars nicht mehr vor.
- [ ] **AK156.15 · Nachtrag und Konsumenten-Hinweis** GIVEN die Umbenennung WHEN der PR fertig ist THEN hält ein Nachtrag in
  Factory-ADR-004 alten und neuen Namen, Werte und Verhalten ohne gesetzte Variable fest. Der PR-Text nennt für den
  nächsten Release den Punkt „Für Konsumenten zu tun": projekteigene Dateien auf `FACTORY_STAGE` prüfen und anpassen.

### Workflows
- [ ] **AK156.10 · Drei Workflows** GIVEN `OPERATING.md` WHEN jemand einen Weg wählen will THEN erklärt eine Stelle den
  automatischen, den manuellen und den Bug-Fix-Weg: Start, Eignung, Ablauf und Verhalten beim Anhalten. Für den
  Bug-Fix-Weg steht dort, dass es danach manuell mit `/review` weitergeht.
- [ ] **AK156.11 · Zwei Diagramme** GIVEN diese Stelle WHEN GitHub sie darstellt THEN zeigt sie den Workflow-Überblick und
  die Pipeline mit ihren Haltepunkten; beide liegen als Mermaid-Quelltext im Markdown und werden fehlerfrei gerendert.
- [ ] **AK156.12 · Keine Doppelung** GIVEN die bestehenden Ablaufbeschreibungen in `README.md`, `FACTORY.md` und
  `OPERATING.md` WHEN die neue Stelle steht THEN stimmen sie mit ihr überein oder verweisen darauf; der Ablauf ist nicht
  ein weiteres Mal ausgeschrieben. Die Überschrift „Die zwei Phasen der Factory" bleibt als Verweisziel erhalten.

### Skill-Texte (#117)
- [ ] **AK117.1 · Verhalten bei Stopp** GIVEN `pipeline.md` WHEN ein Lauf anhält THEN beschreibt der Skill dasselbe wie das
  Skript: Lint oder Tests rot, Coverage-Gate rot, Tests nach dem Refactoring rot und Security-Verdict ungleich `PASSED` enden
  mit Exit 1; der Circuit Breaker endet mit Exit 2. Der Mensch behebt die Ursache und startet neu. Rücksprung nach der
  Security-Prüfung, Rollback, `WIP:`-Commit und Stuck-Report kommen nicht mehr vor.
- [ ] **AK117.2 · Verweis statt Kopie** GIVEN `pipeline.md` WHEN der Skill den Ablauf nennt THEN verweist er auf die Stelle in
  `OPERATING.md`, statt die Schrittfolge auszuschreiben. Schritt 7 (`/pr-shepherd` mit `PR_SHEPHERD=true`) ist dort und im
  Skill genannt. Startanweisung und Weitergabe der Statuszeilen (Task 118) bleiben.
- [ ] **AK117.3 · Bestehende Reihenfolge-Prüfung** GIVEN der Test `#118 AK11`, der die Schrittfolge in `pipeline.md` erwartet
  WHEN die Liste dort entfällt THEN prüft er dieselbe feste Reihenfolge an der Stelle in `OPERATING.md`. Ein Vergleich mit
  dem Skript kommt nicht hinzu (D4).
- [ ] **AK117.4 · Reste** GIVEN Stuck-Report und Kleinfund WHEN der PR fertig ist THEN ist `tasks/pipeline-stuck-*.md` aus
  `gitignore.factory`, der zusammengesetzten `.gitignore` und dem zugehörigen Test entfernt, und der Eintrag in
  `kleinfunde.md` ist gestrichen.
- [ ] **AK156.13 · Bug-Fix-Hinweis** GIVEN `bug-fix.md` WHEN der Skill den nächsten Schritt nennt THEN steht dort, dass
  `/review` manuell folgt und `run-pipeline.sh` den Bug-Fix-Weg nicht fortsetzt. Die Interrupt-Regel für nicht
  reproduzierbare Bugs bleibt.

## Fehlerszenarien

- [ ] **FS156.1 · Text-Anker** GIVEN Tests, die umbenannte Überschriften oder Ausgaben als Anker nutzen (z. B. `## Stage 3 –
  Interrupt statt Rückfrage`, `Phase 3`) WHEN der Text sich ändert THEN ziehen sie im selben PR nach. Negativ-Prüfungen
  („`Phase 6` erscheint nicht") suchen den neuen Text, damit sie nicht wirkungslos grün werden.
- [ ] **FS156.2 · Verweise** GIVEN Verweise auf umbenannte Überschriften, auch in offenen Einträgen von `kleinfunde.md`
  WHEN die Überschrift sich ändert THEN zeigen sie auf den neuen Namen.
- [ ] **FS156.3 · Patch-Weg** GIVEN Änderungen unter `.claude/**` WHEN ein Agent sie erstellt THEN liefert er sie als
  `tasks/patch-156.diff`; bis der Mensch den Patch anwendet, können Tests rot sein. Die Patch-Datei kommt nicht auf `main`.

- [ ] **FS156.4 · Halber Stand** GIVEN das Skript setzt schon `FACTORY_RUN_MODE`, die Skills erwarten aber noch
  `FACTORY_STAGE=3` WHEN eine Pipeline liefe THEN bliebe eine Rückfrage unbeantwortet und der Lauf ginge am offenen Punkt
  vorbei. Deshalb wird ein Test rot, wenn der Name in Skript und Pipeline-Skills nicht übereinstimmt, und vor dem Anwenden
  des Patches startet auf diesem Branch kein Pipeline-Lauf.

## Offene Fragen

- Keine. Ein ADR-Trigger liegt nicht vor: keine Technologie-, Architektur- oder Schnittstellen-Entscheidung.
