# Spec: `factory-pipeline` nicht mehr als generisches Aspekt-Label anbieten

> Issue #124 · Herkunft: Entscheidung E4 in T3 (nothra/tch-gastro-services#429), Epic nothra/tch-gastro-services#424 ·
> Architektur: Factory-ADR-063 Q5 (Label-Validierung), Factory-ADR-018 §3 (Label-Degradation im Seam) · Ziel-Release v0.11.0

## Kontext

`factory-pipeline` war ein Projekt-Label des Ursprungs-Repos (Trennung „Werkzeug vs. Produkt“). Generisch sind nur
`labels.aspects` = `security`, `tech-debt`, `test` (`factory.defaults.yml`); projekteigene Aspekte stehen in
`labels.aspects_extra`. Seit T3 führt das Ursprungs-Repo stattdessen `build-pipeline`. `factory-pipeline` ist dort
gelöscht und existiert im Factory-Repo nur noch, damit übertragene Issues es behalten. Factory-Funde aus Konsumenten
laufen über `create_factory_issue` ins Factory-Repo (`git-workflow.md` → „Fund-Ablage: Factory oder Projekt“), nicht
über ein Aspekt-Label.

Trotzdem bieten vier ausgelieferte Texte `factory-pipeline` noch als Aspekt-Label an. Konsumenten dürfen diese Texte
nicht ändern (`factory.lock`), deshalb muss die Factory sie korrigieren. Dazu kommt der Nachtrag im Issue-Kommentar:
`start-work.sh` reicht Aspekt-Labels ungeprüft an `gh` weiter; ein unbekanntes Label fällt still weg (fail-open).
ADR-063 Q5 hat die harte Ablehnung gegen die Vereinigung `labels.aspects ∪ labels.aspects_extra` frühestens für T3
vorgesehen.

**Entscheidung des Maintainers (2026-12-13):** Die harte Ablehnung kommt **nur in `start-work.sh`**. Der Seam
`scripts/lib/create-issue.sh` bleibt fail-open (ADR-018 §3), weil `create_factory_issue` dort auch die Eingangs-Labels
`kleinfund`/`lesson-vorschlag` des Factory-Repos als Aspekt-CSV übergibt; diese stehen bewusst nicht in
`labels.aspects`. Der Nachtrag zu ADR-063 Q5 hält das fest (`/architecture`).

## Scope

**Inbegriffen:**

1. **Texte (über den Patch-Workflow, `.claude/**` ist gesperrt):**
   - `.claude/commands/review.md`, Abschnitt Issue-Anlage A: Aspekt-Aufzählung ohne `factory-pipeline`.
   - `.claude/commands/codify.md`, dito.
   - `.claude/commands/security-review.md`: der Halbsatz „dazu `factory-pipeline`, wenn der Fund den Factory-Harness …
     trifft“ entfällt; stattdessen Verweis, dass ein Factory-Fund im Konsumenten über `create_factory_issue` ins
     Factory-Repo geht (Fund-Ablage).
   - `docs/factory/OPERATING.md` §1.1 Schritt 3: Aspekt-Aufzählung ohne `factory-pipeline`.

   Jede Stelle nennt die generischen Aspekte und verweist auf die Label-Menge des Projekts
   (`labels.aspects` + `labels.aspects_extra`). Wo Factory-Funde gemeint sind, verweist sie auf
   `git-workflow.md` → „Fund-Ablage: Factory oder Projekt“.
2. **`start-work.sh`:** Aspekt-Labels aus `--labels`/`--labels=`/`FACTORY_ASPECT_LABELS` werden gegen
   `labels.aspects ∪ labels.aspects_extra` geprüft (über `factory_cfg_list` aus `scripts/lib/gate-config.sh`). Ein
   unbekanntes Label bricht ab, bevor irgendetwas passiert (kein Fetch, kein Issue, kein Worktree, kein Push).
   Kopfkommentar und `git-workflow.md` (Absatz „`start-work.sh` setzt das Art-Label …“) beschreiben die Prüfung.
3. **Self-Tests** in `scripts/checks/tests/run-tests.sh` für AK124.1–AK124.6, inklusive Mutationsbeleg für die
   Ablehnung. Der veraltete Kommentarblock „nothra/tch-gastro-services#315: Aspekt-Label factory-pipeline“ wird an den
   neuen Stand angepasst.
4. **ADR-063:** Nachtrag zu Q5 (Entscheidung oben, `/architecture`).
5. **CHANGELOG** (Abschnitt Unreleased): Konsumenten-Hinweis, dass `start-work.sh` unbekannte Aspekt-Labels ablehnt.

**Nicht inbegriffen:**

- Validierung im Seam (`create_issue`, `create_issue_idempotent`, `create_factory_issue`): bleibt fail-open.
- Prüfung des Art-Labels (`FACTORY_ISSUE_LABEL`) gegen `labels.kinds`.
- Löschen oder Umbenennen des Labels `factory-pipeline` im Factory-Repo (es bleibt für die übertragenen Issues).
- Historische Erwähnungen in `tasks/`, `docs/specs/`, `docs/factory/adr/`, `docs/factory/lessons/`, `CHANGELOG.md`.
- `user.email="factory-pipeline@localhost"` in `scripts/run-pipeline.sh` (Commit-Identität, kein Label).
- Das Konsumenten-Update und der Endnachweis für AK3.7 des Epics (Update-PR des Konsumenten-Projekts nach v0.11.0).

## Akzeptanzkriterien

- [ ] **AK124.1** GIVEN die ausgelieferten Anweisungstexte (`.claude/commands/*.md`, `docs/factory/OPERATING.md`,
  `docs/factory/guidelines/*.md`, `docs/factory/agents/*.md`) WHEN man sie nach `factory-pipeline` durchsucht
  THEN gibt es keinen Treffer.
- [ ] **AK124.2** GIVEN `review.md`, `codify.md` und `OPERATING.md` WHEN sie Aspekt-Labels aufzählen THEN nennen sie
  `security`/`tech-debt`/`test` und verweisen auf die projekteigenen Labels aus `labels.aspects_extra`.
- [ ] **AK124.3** GIVEN `security-review.md` WHEN ein Security-Fund den Factory-Harness trifft THEN verweist der Text
  auf die Fund-Ablage (`create_factory_issue`, `git-workflow.md` → „Fund-Ablage: Factory oder Projekt“) statt auf ein
  Aspekt-Label.
- [ ] **AK124.4** GIVEN eine Config mit `labels.aspects: [security, tech-debt, test]` und
  `labels.aspects_extra: [build-pipeline]` WHEN `start-work.sh --labels security,build-pipeline …` läuft THEN passiert
  die Prüfung, und die Labels gehen unverändert an den Seam.
- [ ] **AK124.5** GIVEN dieselbe Config WHEN `start-work.sh --labels factory-pipeline …` (oder per
  `FACTORY_ASPECT_LABELS`, oder als `--labels=security,factory-pipeline`) läuft THEN endet das Skript mit Exit ≠ 0, die
  Meldung nennt das unbekannte Label und die erlaubte Menge, und es wurde nichts angelegt (kein `gh`-Aufruf, kein
  Branch, kein Worktree). Ein Mutant ohne die Prüfung lässt den Test rot werden.
- [ ] **AK124.6** GIVEN keine Aspekt-Labels (`--labels` fehlt, `FACTORY_ASPECT_LABELS` leer) WHEN `start-work.sh`
  läuft THEN verhält es sich wie bisher (die Prüfung greift nicht ein).
- [ ] **AK124.7** GIVEN ADR-063 WHEN man Q5 liest THEN steht dort ein datierter Nachtrag: harte Ablehnung in
  `start-work.sh` umgesetzt (#124), Seam bleibt fail-open mit Begründung.
- [ ] **AK124.8** GIVEN `CHANGELOG.md` WHEN man „Unreleased“ liest THEN steht dort, dass `start-work.sh` unbekannte
  Aspekt-Labels ablehnt und die Skill-Texte `factory-pipeline` nicht mehr anbieten.
- [ ] **AK124.9** GIVEN die Gates WHEN `scripts/checks/pre-commit.sh` und `scripts/checks/pre-push.sh` laufen THEN sind
  sie grün.

## Fehlerszenarien

- [ ] **FS124.1** Leere CSV-Felder (`--labels security,,test`, führendes/abschließendes Komma) gelten nicht als
  unbekanntes Label; sie werden wie im Seam übersprungen.
- [ ] **FS124.2** Ist die Label-Menge nicht lesbar (Config-Fehler, `yq` fehlt), lässt die Prüfung ein angegebenes
  Label nicht durch, sondern bricht mit klarer Meldung ab (fail-closed). Ohne angegebene Labels wird die Config dafür
  nicht gelesen.
- [ ] **FS124.3** Die Prüfung gilt in beiden Modi (Issue neu anlegen und bestehendes Issue): ein Tippfehler in
  `--labels` fällt sofort auf, auch wenn das Label im ID-Modus nicht gesetzt würde.
- [ ] **FS124.4** Groß-/Kleinschreibung wird nicht normalisiert: `Security` ist unbekannt (GitHub-Labels in der Config
  sind klein geschrieben).

## Offene Fragen

_Keine._ Die Grenze Seam vs. `start-work.sh` hat der Maintainer am 2026-12-13 entschieden (siehe Kontext).
