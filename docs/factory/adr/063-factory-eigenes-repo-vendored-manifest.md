# ADR 063: Factory in eigenes Repo – versionierte Übernahme per Manifest

## Status
Accepted (2026-10-19, mit T1a-1, nothra/tch-gastro-services#426)

> **Ergänzt durch [ADR-068](068-feature-inventur-pipeline-zusatzfunktionen.md) (#46):**
> - **§5 zu D3 und D6:** Beim Konsumenten soll künftig nur eine Teilmenge der Suite als Required Check laufen
>   (Check-Name offen); die volle Suite bleibt im Factory-Repo. Ein Release-Tag soll nur von einem `main`-Stand mit
>   grünem `factory-self-test` entstehen (verschärft D6). Bis zur Umsetzung (ADR-068 §7, Folge-Task B) gelten die Zeile
>   `factory-ci.yml` der Mischdatei-Tabelle in D3 und D6 unverändert.
> - **Nachtrag 2026-12-08 (E67–E72) gegenstandslos seit ADR-068 (#109, E-A1):** Mit factory-poll sind
>   `FACTORY_CREATE_ISSUE_TOKEN` und das Environment `factory-poll` entfernt; `create_factory_issue` nutzt im Konsumenten
>   wieder nur das aktive `gh`-Login, Funde aus CI landen per F8 in der Task-Datei.

## Date
2026-10-19

## Kontext

Spec [nothra/tch-gastro-services#424](https://github.com/nothra/tch-gastro-services/blob/main/docs/specs/spec-424-factory-in-eigenes-repo-auslagern.md) verlangt, die Development
Factory aus dem Ursprungs-Repo in ein eigenes Repo auszulagern und als wiederverwendbares, versioniertes
Werkzeug zu betreiben. Bereits entschieden (Spec, Entscheidungstabelle): Historie wird mitgenommen,
neue Versionen kommen als automatischer Update-PR, lokale Änderungen an übernommenen Dateien sind
verboten, Factory-Funde aus Projekt-Arbeit gehen direkt ins Factory-Repo, die Factory entwickelt
sich mit der eigenen Pipeline, `factory-pipeline` wandert ins Factory-Repo und das Ursprungs-Projekt bekommt
`build-pipeline`.

**Befund der Bestandsaufnahme (2026-10-19):**

- **Sichtbarkeit:** `nothra/tch-gastro-services` ist inzwischen **öffentlich** (Ruleset
  `protect-main` aktiv, ADR-029); der Account läuft im **Free-Plan**. Ein **privates** Factory-Repo
  hätte im Free-Plan **keinen** serverseitigen `main`-Schutz (Rulesets für private Repos gesperrt) –
  AK1.6 wäre nicht erfüllbar – und bräuchte in jedem Projekt einen Lese-Token. Der Factory-Inhalt
  ist über das öffentliche Ursprungs-Repo ohnehin schon öffentlich. **Entscheidung mit dem Entwickler
  (2026-10-19): Factory-Repo öffentlich**, Name **`nothra/dev-factory`** (korrigiert die
  Spec-Entscheidung „privat").
- **Mischdateien:** `CLAUDE.md` (Factory-Regeln + Ursprungs-Regeln wie Routen-Doku), `.claude/settings.json`
  (Factory-Hooks/-Permissions + `Edit(app/**)` u. ä.), `.gitignore`,
  `.github/workflows/factory-ci.yml` (Factory-Jobs + pnpm-`lint`/`test`), `pre-push.sh` (ruft
  hart `routes-doc-check.sh`), Skill-/Agent-/Guideline-Texte mit pnpm-/DB-Hinweisen
  (`implement.md`, `coding-agent.md`, `review-agent.md`, `git-workflow.md`, `testing-standards.md`,
  `bash-gotchas.md`), die Label-Tabelle in `git-workflow.md`, der Lessons-Index in
  `PROJECT-CONTEXT.md`.
- **Ursprungs-spezifische Factory-nahe Dateien:** das Datenbank-Reset-Skript für die Integrationsumgebung, `scripts/deploy-freeze*.sh`,
  `.github/workflows/deploy-gate.yml`, `deploy-freeze-release.yml`, `scripts/checks/routes-doc-check.sh`,
  Lessons `frontend-react.md`, `db-drizzle.md`, `next-auth.md`, Teile von `build-tooling.md`/`testing.md`.
- **Gemischte Self-Test-Suite:** `scripts/checks/tests/run-tests.sh` (~8 600 Zeilen) testet auch die
  Ursprungs-spezifischen Skripte.
- **ADR-Verweise:** übernommene Dateien zitieren Factory-ADRs hundertfach (z. B. ADR-019 49×,
  ADR-018 33×). Die gemeinsame Nummernfolge enthält Dubletten (027, 032, 040 – nothra/tch-gastro-services#321).
- **Vorhandene Bausteine:** ADR-009 sieht bereits „Defaults vom Template + Team-Override" vor;
  der Issue-Seam (ADR-018) nimmt schon einen Ziel-Repo-Slug (`$FACTORY_REPO`) entgegen.

## Entscheidung

### D1 · Verteilung: committete Kopie + Manifest (`factory.lock`)

Übernommene Dateien liegen **an ihren heutigen Pfaden** committet im Projekt-Repo (`scripts/`,
`.claude/commands/`, `docs/factory/` …) – kein Verschieben nach `.factory/`, weil Claude Code und
die Hooks feste Pfade erwarten und die Umbau-Fläche klein bleiben soll.

Ein **Manifest `factory.lock`** (JSON, Repo-Wurzel, neben `factory.config.yml`) hält: Quell-Repo,
Version (Tag), Commit-SHA und je übernommener Datei Pfad + SHA-256. Es ist die **einzige** Stelle
der eingebundenen Version (AK2.1) und zugleich die maschinenlesbare Antwort auf „gehört diese
Datei der Factory?" (AK2.12).

Ein deterministisches Bash-Skript **`scripts/factory-sync.sh <version>`** (übernommen) lädt den
Tag aus `nothra/dev-factory` (öffentlich → ohne Token), prüft ihn gegen das Release-Manifest,
schreibt alle Dateien zunächst in ein Temp-Verzeichnis und ersetzt erst bei vollständigem Erfolg
(keine halbe Aktualisierung, F4). Dateien, die in N+1 entfallen, werden gelöscht; Anpassungsstellen
(D3) werden nie angefasst (AK2.3).

### D2 · Update-PR: Pull aus dem Projekt, ein fester Branch

Übernommener Workflow **`factory-update.yml`** im Projekt-Repo (Schedule täglich +
`workflow_dispatch`): liest das neueste Release von `nothra/dev-factory`, vergleicht mit
`factory.lock`, führt bei neuerer Version `factory-sync.sh` aus und pflegt **einen** festen Branch
`chore/factory-update` (bei jeder neuen Version neu aufgebaut) mit **einem** PR (F3); der PR-Body
trägt die Release Notes (AK2.2). **Kein Auto-Merge** (AK2.4).

PR-Erstellung mit einem **Fine-grained PAT `FACTORY_SYNC_TOKEN`** statt `GITHUB_TOKEN`, weil mit
`GITHUB_TOKEN` erstellte PRs keine `pull_request`-Workflows auslösen – die Gates würden nicht
laufen. Rechte: Projekt-Repo *contents:write* + *pull-requests:write*; `nothra/dev-factory`
*issues:write* (D7). Laufzeit max. 1 Jahr → Rotation in `OPERATING.md` dokumentieren. Der Workflow
verbraucht keine Claude-Tokens; der stillgelegte `factory-poll`-Schedule (nothra/tch-gastro-services#284) ist davon unberührt.

Pull statt Push (Factory-Release schreibt in Konsumenten-Repos), weil die Factory dann kein
Konsumenten-Register und keine Schreibrechte in fremde Repos braucht.

### D3 · Besitz: jede Datei gehört genau einer Seite – keine Mischdateien

Regel: Eine Datei ist **entweder** übernommen (im Manifest) **oder** projekteigen. Es gibt keine
Marker-Blöcke in übernommenen Dateien. Mischdateien werden so aufgelöst:

| Heute | Danach |
|---|---|
| `CLAUDE.md` | **projekteigen**, dünn: `@docs/factory/FACTORY.md` (übernommen, der generische Teil der heutigen `CLAUDE.md`) + `@docs/factory/PROJECT-CONTEXT.md` + projekteigene Regeln (z. B. Routen-Doku). `import-context-limit-check.sh` folgt den Imports wie bisher. |
| `.claude/settings.json` | **zusammengesetzt** (siehe unten) aus `.claude/settings.factory.json` (übernommen) + `.claude/settings.project.json` (projekteigen) |
| `.gitignore` | **zusammengesetzt** aus `docs/factory/gitignore.factory` (übernommen) + `.gitignore.project` (projekteigen) |
| `factory-ci.yml` | übernommen, nur noch Factory-Jobs (`pr-closes-issue`, `issue-sync`, `config-validation`, `factory-self-test`, `factory-integrity`, `post-merge-verify`); `lint`/`test` wandern in projekteigenes `ci.yml` (Job-Namen bleiben → Required Checks in `protect-main` unverändert, nur `factory-integrity` kommt hinzu) |
| `pre-commit.sh`/`pre-push.sh` | übernommen; rufen zusätzlich jedes ausführbare Skript in `scripts/project/checks/pre-commit.d/` bzw. `pre-push.d/` (projekteigen, lexikalisch, fail-closed). `routes-doc-check.sh` wandert dorthin. |
| Gate-Kommandos (`pnpm lint` …) | Werte aus `factory.config.yml` → `commands.{lint,test,typecheck,format,coverage}` (ADR-009-Schichtung); `factory.defaults.yml` liefert **keinen** pnpm-Default, fehlender Wert = klarer Fehler. Das Ursprungs-Projekt setzt seine heutigen Werte → Verhalten unverändert (AKE.1). |
| Label-Tabelle | übernommene Art-/Aspekt-Labels in `factory.defaults.yml` → `labels.aspects`; projekteigene in `factory.config.yml` → `labels.aspects_extra` (Ursprungs-Projekt: `build-pipeline`), Bedeutung/Zuordnungsregel in `PROJECT-CONTEXT.md` (AK3.9). `start-work.sh` und Seam validieren gegen die Vereinigung. `git-workflow.md` beschreibt nur das Schema. |
| Skill-/Agent-/Guideline-Texte mit pnpm/DB/E2E-Details | generisch formulieren, Projekt-Details in `PROJECT-CONTEXT.md` (neuer Abschnitt „Lokale Umgebung & Oberflächentests"), auf den die Texte verweisen |
| Lessons | generische bleiben in `docs/factory/lessons/` (übernommen); Ursprungs-spezifische nach `docs/project/lessons/` (projekteigen). `PROJECT-CONTEXT.md` indiziert beide. |
| Ursprungs-only-Skripte/Workflows (Datenbank-Reset-Skript, `deploy-freeze*`, `deploy-gate.yml` …) | projekteigen; Skripte nach `scripts/project/`; ihre Self-Tests nach `scripts/project/tests/` |

**Zusammengesetzte Dateien** (`.claude/settings.json`, `.gitignore`): Weil Claude Code genau eine
geteilte Projekt-Settings-Datei und Git eine Wurzel-`.gitignore` liest, erzeugt
`factory-sync.sh` sie deterministisch aus Factory- und Projekt-Fragment (Settings per `jq`:
Arrays vereinigt und sortiert, Hooks hintereinander; Gitignore: Factory-Teil, dann Projekt-Teil).
Das Ergebnis wird committet; das Manifest führt sie als `composed` mit den Fragment-Hashes, und der
Integritäts-Check prüft „Datei == Zusammensetzung(Fragmente)". Ändern geht nur über das
Projekt-Fragment + erneutes Zusammensetzen (`factory-sync.sh --compose`).

**Anpassungsstellen** (nie überschrieben, AK2.3): `CLAUDE.md`, `factory.config.yml`,
`docs/factory/PROJECT-CONTEXT.md`, `.claude/settings.project.json`, `.gitignore.project`,
`scripts/project/**`, `docs/project/**`, `docs/adr/**`, `docs/specs/**`, `tasks/**`,
alle Workflows außer den übernommenen, aller App-Code. Kanonisch ist das Manifest: was nicht drin
steht, gehört dem Projekt.

### D4 · Integritäts-Gate zweistufig

`scripts/checks/factory-integrity-check.sh` (übernommen):

1. **Lokal (pre-commit/pre-push, offline):** jede Manifest-Datei existiert und hat den
   eingetragenen Hash; zusammengesetzte Dateien entsprechen ihren Fragmenten. Abweichung oder
   Löschung (F7) → Abbruch mit Dateiname und Hinweis „Änderung gehört nach nothra/dev-factory"
   (AK2.5).
2. **CI-Job `factory-integrity` (required Check in `protect-main`):** zusätzlich wird das Manifest
   selbst gegen das Release-Manifest des eingetragenen Tags in `nothra/dev-factory` geprüft. Damit
   fängt CI auch den Umgehungsversuch „Datei **und** Hash im Manifest geändert". Ein Update-PR
   besteht beide Stufen, weil er Version, Hashes und Dateien konsistent auf einen echten Tag hebt
   (AK2.6).

Im Factory-Repo selbst (Quelle, kein `factory.lock`) ist der Check ein No-op mit Hinweis.

### D5 · Historie: `git filter-repo` mit Pfad-Allowlist + Vorab-Scan

Das Factory-Repo entsteht aus einem **frischen Klon** vom Ursprungs-Repo per `git filter-repo` mit einer
**Allowlist** genau der übernommenen Pfade (aus der Zuordnungstabelle in T1a, AK1.5); dadurch
fehlen App-Code (`app/`, `db/`, `lib/` …), Tasks, Specs und Ursprungs-Doku in der gesamten Historie
(AK1.4). Vor dem ersten Push: Secret-Scan über **die ganze umgeschriebene Historie** (`gitleaks`)
plus Grep auf Ursprungs-Domänenbegriffe und E-Mail-Muster in Datei-Inhalten (AK1.3/1.4, F5) – das Repo
ist öffentlich, ein Fund ist danach nicht mehr rückholbar. Commit-Autoren-Metadaten bleiben (die
eigenen Adressen des Entwicklers; kein Anwendungsdatum).

`git filter-repo` ist ein einmaliges Entwicklerwerkzeug (lokal per `pip`/`brew`), kein CI-Bestandteil.

### D6 · Versionen: SemVer-Tags + GitHub Release

Tags `vMAJOR.MINOR.PATCH` in `nothra/dev-factory`, je Tag ein GitHub Release mit Release Notes
(bestehender Skill `/release-notes`) und dem Release-Manifest (Pfad + SHA-256) als Asset;
zusätzlich `CHANGELOG.md` (AK1.8). Start mit **`v0.6.0`** (Fortsetzung der bisherigen Angabe
„v0.5.0"); bis zur Stabilisierung nach T3 darf eine MINOR-Version brechen, Brüche stehen unter
„Breaking" in den Notes. Ein Release ist ein bewusster menschlicher Schritt (Tag), nicht jeder Merge.
Die Versionsangabe in `FACTORY.md` wird aus dem Tag erzeugt, nicht von Hand gepflegt.

### D7 · Factory-Funde aus Projekten → Factory-Repo

Seam-Erweiterung (ADR-018) um **`create_factory_issue`** mit demselben stdout/stderr-Kontrakt wie
`create_issue`, Ziel `factory.config.yml` → `upstream.repo` (Default `nothra/dev-factory`):

- **Zuordnung (AK2.12):** Fund betrifft eine Datei aus `factory.lock` → Factory; betrifft er
  Pipeline-/Skill-Verhalten ohne Datei-Bezug → im Zweifel Factory; sonst Projekt.
- **Formen:** Issue oberhalb der ADR-043-Schwelle (AK2.9); Kleinfund als Issue mit Label
  `kleinfund` (AK2.10, im Factory-Repo kein `kleinfunde.md`-Schreibweg von außen); generisches
  Learning aus `/codify` als Issue mit Label `lesson-vorschlag` (AK2.11). Herkunftsblock
  (Projekt-Slug, Task-ID, PR-Link) wird vom Seam vorangestellt.
- **Inhalt (AK2.13):** Der Seam lehnt Bodies mit Treffern aus derselben Credential-Heuristik wie
  `pre-commit.sh` ab; Skills beschreiben den Factory-Defekt, nicht die Fachlichkeit.
- **Berechtigung:** lokal die `gh`-Anmeldung des Entwicklers; in CI/Stage 3 `FACTORY_SYNC_TOKEN`.
- **Fallback (F8):** scheitert die Anlage, schreibt der Seam den Fund in den Abschnitt
  „Factory-Funde (nicht übertragen)" der Task-Datei, warnt auf stderr und gibt Exit 0 mit leerem
  stdout zurück – der Lauf bricht nicht ab.

### D8 · ADRs: getrennte Nummernräume, Altnummern bleiben

Factory-ADRs behalten ihre Nummern und liegen künftig unter **`docs/factory/adr/`** (übernommen,
also auch in jedem Projekt lesbar – die hunderten `ADR-NNN`-Verweise in übernommenen Dateien
bleiben gültig). App-ADRs bleiben in `docs/adr/`. Ab der Trennung führen beide Repos **eigene**
Nummernfolgen ab der jeweils höchsten vorhandenen Nummer. Auflösung von Verweisen ist
**ortsabhängig**: `ADR-NNN` in übernommenen Dateien → `docs/factory/adr/`, in projekteigenen →
`docs/adr/`; projekteigene Texte, die eine Factory-ADR meinen, schreiben `Factory-ADR-NNN`. Ein
Verweis-Check prüft beides (AK3.2, F6). Die Dubletten aus nothra/tch-gastro-services#321 werden je Seite in nothra/tch-gastro-services#321 gelöst
(zieht als Factory-Issue mit um, soweit Factory-ADRs betroffen sind).

### D9 · Factory-Repo nutzt sich selbst

`nothra/dev-factory` ist zugleich Quelle und Konsument seiner selbst: eigene `factory.config.yml`
(`commands.lint` = ShellCheck über `scripts/`, `commands.test` = `run-tests.sh`), eigene
`PROJECT-CONTEXT.md`, eigene `docs/specs/`, `tasks/`, Ruleset `protect-main`, CI mit
`factory-self-test`. `start-work.sh` und die Skills laufen dort unverändert (AK1.7). Die
Issue-Nummerierung beginnt dort neu; alte Ursprungs-Tasks/-Specs bleiben als Archiv im Ursprungs-Repo.

### D10 · Neues Projekt aufsetzen

`init-factory.sh` geht in **`factory-sync.sh --init <version>`** auf: Dateien + Manifest +
Vorlagen der Anpassungsstellen (`templates/` im Factory-Repo, nicht übernommen) + `install-hooks.sh`.
Nachweis (AK2.7) zweifach: ein Self-Test initialisiert ein Temp-Repo offline und lässt die Gates
laufen; einmalig ein echtes Wegwerf-Repo nach `docs/factory/NEW-PROJECT.md` (seit #99 `INSTALL.md`), Ergebnis im T2-PR.

### D11 · Schnitt in vier Teil-Tasks (verfeinert die Spec)

Mit dem Entwickler vereinbart (2026-10-19): T1 wird geteilt, damit die Factory bis zum Umzug ein
Zuhause hat und kein Teil das Turn-Limit sprengt.

| Task | Inhalt | Repo |
|---|---|---|
| **T1a · Trennlinie ziehen** | D3 vollständig im Ursprungs-Repo umsetzen, verhaltensneutral: Erweiterungspunkte, Zuordnungstabelle `docs/factory/OWNERSHIP.md`, Ursprungs-Spezifika an projekteigene Orte, Factory-ADRs nach `docs/factory/adr/`, Tests aufteilen | Ursprungs-Repo |
| **T1b · Herauslösen** | D5, D6, D9: `nothra/dev-factory` per filter-repo, Scan, Ruleset, CI, `v0.6.0` | dev-factory |
| **T2 · Abholen** | D1, D2, D4, D7, D10 + das Ursprungs-Projekt auf `factory.lock` umstellen | beide |
| **T3 · Umziehen** | Issues übertragen, Labels (`factory-pipeline` → dev-factory, `build-pipeline` im Ursprungs-Repo), Doku-Verweise, Verweis-Check | beide |

AK-Zuordnung: AK1.5 → T1a; AK1.1–1.4, 1.6–1.8 → T1b; AK2.x → T2; AK3.2/3.3 überwiegend T1a
(Dateien), Verweis-Check T3; übrige AK3.x → T3.

## Alternativen

### A · Verteilung als Git-Submodul
**Pro:** echte Versionierung über Commit-Pointer, keine Kopie. **Contra:** Dateien müssten an fixen
Pfaden (`.claude/commands`, Wurzel-Hooks) liegen, die ein Submodul nicht bedienen kann; jeder Klon,
jeder Worktree (Default von `start-work.sh`), CI und der Hosting-Build brauchen rekursiven Checkout;
Änderungs-Gate entfällt nicht, wird aber unsichtbar. **Verworfen.**

### B · `git subtree`
**Pro:** Dateien liegen im Repo, Historie mergbar. **Contra:** Subtree arbeitet auf einem
Unterverzeichnis – unsere Factory ist über Wurzel, `scripts/`, `.claude/`, `.github/`, `docs/`
verteilt; Updates werden Merge-Commits gegen die Rebase-Regel; kein Manifest, kein natürliches
Gate. **Verworfen.**

### C · Claude-Code-Plugin
**Pro:** Skills/Agenten/Hooks zentral installierbar, kein Kopieren. **Contra:** Bash-Gates,
Git-Hooks und CI-Workflows müssen trotzdem ins Repo; zwei Verteilwege statt einem. Laut Spec out of
scope; als spätere Ergänzung für den Skill-Teil denkbar.

### D · Push-Modell (Factory-Release erstellt PRs in Konsumenten)
**Pro:** sofortige Updates. **Contra:** Factory braucht Konsumentenliste und Schreib-Token für
fremde Repos – größere Angriffsfläche, Kopplung in die falsche Richtung. **Verworfen** zugunsten
D2 (Pull).

### E · Marker-Blöcke in Mischdateien (`# >>> factory` … `# <<< factory`)
**Pro:** keine neuen Dateien. **Contra:** halb-übernommene Dateien machen das Integritäts-Gate
unscharf (Hash nur über Blöcke), Merge-Logik fehleranfällig, für JSON (`settings.json`) nicht
möglich. **Verworfen** zugunsten D3 (Import bzw. Zusammensetzen).

### F · ADRs neu nummerieren (Factory ab 001)
**Pro:** saubere Reihe. **Contra:** hunderte Verweise in Code, Kommentaren, Lessons und Historie
brechen oder müssten umgeschrieben werden; Commit-Messages bleiben ohnehin alt. **Verworfen**
zugunsten D8.

### G · Factory-Repo privat (ursprüngliche Spec-Entscheidung)
**Pro:** nicht öffentlich. **Contra:** Inhalt ist über das Ursprungs-Repo bereits öffentlich; im Free-Plan kein
serverseitiger `main`-Schutz (AK1.6 verfehlt); Lese-Token in jedem Projekt; begrenzte
Actions-Minuten. **Verworfen** mit dem Entwickler.

## Begründung

Committete Kopie + Manifest ist das Einfachste, das alle harten Anforderungen erfüllt: Projekte
bleiben offline voll arbeitsfähig (AK2.8), jede Factory-Änderung ist im PR-Diff sichtbar und läuft
durch dieselben Gates (AK2.4), und das Manifest beantwortet die Besitzfrage maschinenlesbar – für
das Gate (D4) ebenso wie für die Fund-Zuordnung (D7). Die Regel „keine Mischdateien" ist der Preis
dafür, dass das Gate scharf und einfach bleibt. Das Pull-Modell hält die Factory frei von Wissen
über ihre Konsumenten. Die Trennlinie zuerst im bestehenden Repo zu ziehen (T1a) macht den
riskantesten Teil verhaltensneutral und mit der vorhandenen Testsuite prüfbar, bevor irgendetwas
das Repo verlässt.

## Konsequenzen

- **Neue Artefakte:** `factory.lock`, `scripts/factory-sync.sh`, `factory-update.yml`,
  `factory-integrity-check.sh` + CI-Job, `create_factory_issue`, `docs/factory/FACTORY.md`,
  `docs/factory/OWNERSHIP.md`, Fragment-Dateien, `scripts/project/`, `docs/project/lessons/`,
  `docs/factory/adr/`, `templates/` (nur dev-factory).
- **Secret `FACTORY_SYNC_TOKEN`** in jedem Konsumenten-Repo, mit Ablaufdatum → Rotation ist Betriebsaufgabe.
- **Required Checks** im Ursprungs-Repo: `factory-integrity` kommt hinzu (nachgetragen in Factory-ADR-029, 2026-11-24, #62).
- **Factory-Änderungen aus dem Ursprungs-Repo heraus sind nicht mehr möglich** – auch kleine Fixes gehen über
  `dev-factory` + Release + Update-PR. Das ist gewollt (AK2.5), verlängert aber den Weg; Mitigation:
  PATCH-Releases sind billig.
- **ADR-009** wird um `commands.*`, `labels.*`, `upstream.repo` erweitert (Nachtrag, kein Widerspruch).
- **ADR-018** um `create_factory_issue` (Nachtrag). **ADR-042** (Hook-Installation): Hooks kommen
  weiter aus `install-hooks.sh`, das jetzt übernommen ist.
- **ADR-043:** die Schwelle bleibt; nur das Ziel der Ablage ändert sich für Factory-Funde.
- **Öffentlichkeit:** Alles im Factory-Repo ist öffentlich – D5-Scan ist Pflicht vor dem ersten Push.
- **Reversibilität:** T1a ist voll reversibel; ab T1b-Push ist die öffentliche Historie nicht mehr
  zurückholbar (nur das Repo löschbar).

## Implementierungs-Hinweise

- Reihenfolge strikt T1a → T1b → T2 → T3; T2 erst, wenn `v0.6.0` veröffentlicht ist.
- T1a: Zuordnungstabelle zuerst (vollständig, AK1.5) und per Test gegen `git ls-files` prüfen, dann
  verschieben – jede Datei genau eine Zeile. Factory-ADRs per `git mv`, damit `--follow` greift.
- T1a: `AKE.1` belegen – `run-tests.sh` + App-Gates vor und nach grün, Required-Check-Namen unverändert.
- T1b: Allowlist für filter-repo aus `OWNERSHIP.md` generieren, nicht von Hand. Scan-Ergebnis im
  T1b-PR dokumentieren. Erster Push auf leeres Repo nur mit `--no-verify` (wie Ursprungs-Bootstrap), danach
  sofort Ruleset.
- T2: `factory-sync.sh` atomar (Temp-Dir, dann `mv`), Bash 3.2-kompatibel (macOS), Dateihashes per
  `shasum -a 256` (BSD + GNU).
- Lessons aus dem Index beachten: `db.transaction` irrelevant; relevant sind `factory-workflow.md`
  (Reihenfolge-/Präsenz-Guards an der echten Aufrufzeile, Fixture-Identität bei `git commit`,
  explizite `-c user.email` in Pipeline-Commits) und `bash-gotchas.md`.

## Nachtrag 2026-10-19 · Detailentscheidungen aus T1a (Spec nothra/tch-gastro-services#426, Q1–Q6)

Entschieden mit dem Entwickler; sie liegen **innerhalb** von D3/D8/D11 und ändern keine
Grundsatzentscheidung.

- **Q1 · Schnitt von T1a:** T1a ist mit 54 Akzeptanzkriterien zu groß für einen Pipeline-Lauf
  (Turn-Limit-Schwelle > 25 AK / > 40 Dateien) und wird in drei nacheinander laufende PRs geteilt:
  **T1a-1 · Dokumente sortieren (nothra/tch-gastro-services#426)** – Zuordnungstabelle, ADRs, Lessons, Kleinfunde;
  **T1a-2 · Mischdateien & Gates (nothra/tch-gastro-services#431)** – `CLAUDE.md`/`FACTORY.md`, zusammengesetzte Dateien,
  Workflows, Erweiterungspunkte, `commands.*`, Labels; **T1a-3 · Projekt-Orte & Texte (nothra/tch-gastro-services#432)** –
  Ursprungs-Skripte und -Tests nach `scripts/project/`, Factory-Texte generisch. Jeder PR ist für sich
  verhaltensneutral und hält die Zuordnungstabelle aktuell.
- **Q2 · Zusammensetzen vor T2:** `scripts/factory-sync.sh` entsteht in T1a-2 mit **nur** dem Modus
  `--compose` (der in D3 genannte Aufruf); T2 ergänzt die übrigen Modi.
- **Q3 · ADR-Zuordnung:** **Factory** (`docs/factory/adr/`): 001–013, 018, 019, 029, 030, 037, 038,
  040 (beide), 041, 042, 043, 045, 047, 049, 051, 063. **Projekt** (`docs/adr/`): alle übrigen.
  Grenzfälle: ADR-029 (Ruleset) ist ein generisches Factory-Prinzip mit Ursprungs-Check-Namen → Factory;
  ADR-063 regelt die Verteilung → Factory; ADR-015/017/032 (Deploy-Gate, Deploy-Freeze) → Projekt.
  Nummern und Dateinamen bleiben, auch die Dubletten (nothra/tch-gastro-services#321 löst sie später je Seite).
- **Q4 · Worktree-Vorbereitung:** die Ursprungs-spezifischen Schritte von `start-work.sh` (`pnpm install`,
  Hinweis „vor dem ersten E2E-Lauf seeden") kommen aus optionalen Schlüsseln `commands.install` und
  `start_work.hint` in `factory.config.yml` (gleiches Muster wie `commands.*`); ohne Eintrag entfällt
  der Schritt still. Die `.env.local`-Kopie folgt demselben Muster über `start_work.copy_files`
  (Nachtrag 2026-11-01, Spec #47).
- **Q5 · Label-Validierung:** T1a verlegt nur die **Datenquelle** (`labels.aspects` /
  `labels.aspects_extra`); das Verhalten bleibt unverändert (heute fail-open: ein unbekanntes Label
  fällt weg). Eine harte Ablehnung gegen die Vereinigung kommt frühestens in T3 mit dem Label-Wechsel
  – D3 („validieren gegen die Vereinigung") gilt bis dahin als Zielbild.
- **Q6 · Kleinfunde:** `docs/factory/kleinfunde.md` wird nach betroffener Datei geteilt: Einträge zu
  Projekt-Dateien liegen in `docs/project/kleinfunde.md`, Einträge zu Factory-Dateien bleiben. Skills
  nennen beide Orte und die Zuordnungsregel („Datei laut `docs/factory/OWNERSHIP.md`"). Ab T2 gehen
  Factory-Kleinfunde als Issue ins Factory-Repo (D7).
- **Zuordnungstabelle:** `docs/factory/OWNERSHIP.md` ist maschinenlesbar (Zeilen
  `| seite | `muster` | begründung |`); `scripts/checks/ownership-check.sh` ist ihr einziger Parser und
  erzeugt über `--list factory` die `git filter-repo`-Allowlist für T1b (D5). Der Check läuft im
  lokalen `pre-push.sh` und in der Self-Test-Suite (Required Check `factory-self-test`).

## Nachtrag 2026-10-23 · Detailentscheidungen aus T1b (Spec nothra/tch-gastro-services#427, Q1–Q6)

Entschieden mit dem Entwickler; sie verfeinern D5/D6/D9/D11. Drei Punkte **weichen** vom
ursprünglichen Wortlaut ab und sind als solche markiert (D5-Begriffs-Grep vor dem Push,
D6-Versionsangabe, D9-Lint).

- **Q6 · Schnitt von T1b:** T1b wird in zwei nacheinander laufende Tasks geteilt.
  **T1b-1 (nothra/tch-gastro-services#427, nur Ursprungs-Repo):** dieser Nachtrag, das Herauslöse-Werkzeug mit Tests und ein Probelauf
  mit Scan-Bericht – **kein** Push. **T1b-2 (nothra/tch-gastro-services#436, Klammer-Task im Ursprungs-Repo, Arbeit im Factory-Repo):**
  Herauslösen aus dem **gemergten** `main` des Ursprungs-Repos, Scan, Freigabe, Bootstrap-Push, Ruleset,
  Bootstrap- und Bereinigungs-PR, Probe, `v0.6.0`. Grund: Der Nachtrag ist eine Factory-Datei und
  muss vor dem Herauslösen auf `main` des Ursprungs-Repos liegen, die Task-Datei muss vor dem Merge abgeschlossen
  sein (Guardrail aus nothra/tch-gastro-services#63), und T1b hätte mit 24 AK die Turn-Limit-Schwelle erreicht.
- **Q2 · Werkzeug:** `scripts/project/factory-extract.sh` – **projekteigen im Ursprungs-Repo** (einmaliges
  Werkzeug, kennt den Ursprungs-Slug, wandert nicht mit). Unterbefehle:
  - `paths` – Ausgabe von `ownership-check.sh --list factory` plus deren Altpfade aus
    `git log --follow --name-only --format=`, `LC_ALL=C` sortiert, eindeutig (AK A1).
  - `run <ziel>` – `git clone --no-local` von `main` des Ursprungs-Repos nach `<ziel>`, dort
    `git filter-repo --paths-from-file <paths> --replace-message <regeln>`; der Arbeitsklon und
    sein `origin` bleiben unberührt (AK X2). Die Message-Regeln sind die Umschreibregel plus die
    Trailer-Regel (s. u.).
  - `verify <ziel>` – A2 (alle Pfade aller Commits ⊆ Liste, keiner in einem App-/Ursprungs-Bereich),
    A3 (`--follow` jeder Factory-Datei reicht im Ziel über dieselben Namen wie im Ursprungs-Repo),
    A4 (kein unqualifiziertes `#<nr>` in Messages), A5 (Autor/Datum gegen das Ursprungs-Repo, über die commit-map
    von filter-repo).
  - `scan <ziel>` – `gitleaks` über alle Commits **und** über alle Commit-/Tag-Messages
    (`gitleaks stdin`), E-Mail-Muster über alle Blobs (`git rev-list --all --objects`) **und** alle
    Commit-/Tag-Messages gegen die Erlaubt-Liste `scripts/project/factory-extract.allow`; schreibt
    den Scan-Bericht (Markdown) nach stdout, mit getrennten Zeilen für Historie und Messages, der
    geltenden Erlaubt-Liste samt Pfad, per Umgebung überschriebenen Listen und dem Restrisiko des
    E-Mail-Musters (ASCII-Adressen; Umlaut-Domains, verschleierte Formen, komprimierte Dateien
    nicht). Ein Muster der Erlaubt-Liste braucht eine feste Top-Level-Domain (`*`, `*@*`,
    `*@example.*` brechen ab). Falsch-Positive von gitleaks stehen in
    `scripts/project/factory-extract.gitleaksignore` (je Eintrag ein gitleaks-Fingerprint
    `<commit>:<datei>:<regel>:<zeile>` mit Begründungskommentar darüber, übergeben per
    `--gitleaks-ignore-path`); ein Eintrag ohne Begründung oder ohne Commit-Bezug bricht den Scan
    ab, und der Bericht listet jeden ausgenommenen Fingerprint mit seiner Begründung (AK B1).
    gitleaks läuft mit der gepinnten Konfiguration `scripts/project/factory-extract.gitleaks.toml`
    (Standardregeln, keine Ausnahmen), ohne `GITLEAKS_CONFIG` der Umgebung, in einem leeren
    Arbeitsverzeichnis und gegen einen Spiegel-Klon (`--mirror`, alle Refs) **ohne Arbeitsbaum** –
    sonst könnten eine `.gitleaks.toml`/`.gitleaksignore` im herausgelösten Repo oder im
    Aufrufverzeichnis oder die Umgebung den Secret-Scan still abschalten, und Commits außerhalb von
    Branches/Tags blieben ungeprüft. Jedes Inline-`gitleaks:allow` in Dateien oder Messages macht
    den Scan rot (es würde Funde ohne Begründung unterdrücken); ein Platzhalter im Domain-Teil der
    Erlaubt-Liste ist nur unter reservierten Test-Domains zulässig (`*@*.example`, nicht `*@*.de`);
    ein gitleaks ohne Versionsangabe bricht ab, und per Umgebung ersetzte Werkzeuge nennt der
    Bericht (Security-Review und Re-Review nothra/tch-gastro-services#427).
  - `qualify <ziel>` – schreibt Ursprungs-Nummern im **Inhalt** des Arbeitsbaums aus (C3; in T1b-2
    im Bereinigungs-PR aufgerufen): Markdown vollständig, Shell-Skripte **nur in Kommentarzeilen**
    (erstes Nicht-Leerzeichen `#`, nicht `#!`), damit Test-Fixtures wie `"Closes #42"` unverändert
    bleiben. Andere Dateitypen (z. B. YAML-Kommentare) fasst `qualify` nicht an. Was der Regel
    entgeht oder was sie fälschlich trifft (Abschnittsnummern wie `ADR-009 #7`), findet die
    Durchsicht im PR-Diff.

  `git-filter-repo` und `gitleaks` sind Entwickler-Werkzeuge (lokal, kein CI); fehlt eines, bricht
  das Skript fail-closed mit Installationshinweis ab; ihre Versionen stehen im Scan-Bericht.
- **Umschreibregel (A4/C3):** genau eine Regel in `scripts/project/factory-extract.rules`, von
  `run` (Messages) und `qualify` (Inhalt) gemeinsam gelesen: unqualifiziertes `#<ziffern>` (ein
  bis fünf Ziffern) als ganzes Wort, dem kein Wortzeichen, `/`, `.`, `-` oder `&` und nicht `](`
  vorausgeht → `nothra/tch-gastro-services#<ziffern>`. Bereits qualifizierte Verweise
  (`owner/repo#n`), Farbcodes mit Buchstaben (`#1e40af`) oder mit sechs Ziffern (`#333333`),
  HTML-Entities wie `&#8212;` und Markdown-Sprunganker wie `](#12-abschnitt)` bleiben; kürzere
  reine Ziffern-Farbcodes (`nothra/tch-gastro-services#000`) trifft die Regel – im Inhalt fängt die Durchsicht im PR-Diff
  sie ab; in den Commit-Messages gibt es keinen PR-Diff, dort kommen sie heute nicht vor.
  **Konvention ab jetzt:** Im Factory-Repo steht vor jeder Ursprungs-Nummer der Repo-Slug;
  unqualifiziertes `#<nr>` meint das Factory-Repo selbst.
- **Trailer-Regel (Entscheidung des Entwicklers, Security-Review nothra/tch-gastro-services#427):** `Co-authored-by`-Zeilen
  in Commit-Messages, deren Adresse keine noreply-Adresse ist (Firmen- oder Privatadresse,
  Personalnummer), fallen beim Herauslösen ersatzlos weg; noreply-Trailer (Claude, GitHub) bleiben.
  Die Regel steht in `scripts/project/factory-extract.trailers` und gilt nur für Messages (`run`),
  nicht für Datei-Inhalte (`qualify`). Commit-Autor und -Committer bleiben unverändert (D5, AK A5);
  B2 Messages prüft das Ergebnis.
- **Altpfade, die im Ursprungs-Repo noch leben:** `CLAUDE.md` und `.claude/settings.json` sind Altpfade von
  Factory-Dateien (`FACTORY.md`, `settings.factory.json`), existieren im Ursprungs-Repo aber weiter als
  Projekt-Dateien. Sie kommen daher mit ihrer Ursprungs-Fassung ins Factory-Repo; der Bootstrap-PR ersetzt
  sie durch die eigenen Fassungen des Factory-Repos (dessen `CLAUDE.md`, zusammengesetzte
  `settings.json` aus eigenen Projekt-Fragmenten). Ihr alter Inhalt bleibt in der Historie – er ist
  über das Ursprungs-Repo ohnehin öffentlich. `.gitignore` ist laut Probelauf **kein** `--follow`-Altpfad von
  `gitignore.factory` (Git erkennt die Aufteilung nicht als Umbenennung) und kommt nicht mit; der
  Bootstrap-PR setzt sie aus den eigenen Fragmenten neu zusammen.
- **Q5 · Reihenfolge im Factory-Repo:** (1) Bootstrap-Push = herausgelöste Historie, Inhalt
  unverändert, nur Messages umgeschrieben – nichts, was nicht schon über das Ursprungs-Repo öffentlich ist; erster
  Push mit `--no-verify`. (2) **Sofort** Ruleset `protect-main` (kein Bypass, PR-Pflicht, Squash,
  kein Force-Push; Required Checks `pr-closes-issue`, `config-validation`, `factory-self-test`,
  `lint`). (3) Bootstrap-PR (Factory-Issue #1): eigene Anpassungsstellen, `ci.yml`, Labels.
  (4) Bereinigungs-PR: `qualify` + Begriffs-Bereinigung. (5) Wegwerf-Probe. (6) Release.
  Bis (4) gemergt ist, stehen Ursprungs-Begriffe auf `main`; vor dem Release sind sie weg (AK C1).
  **Abweichung von D5:** Der dort verlangte Grep auf Ursprungs-Domänenbegriffe **vor** dem ersten Push
  entfällt; vor dem Push laufen nur Secret- und E-Mail-Scan (`scan`). Grund: Der Bootstrap-Push
  enthält keinen Inhalt, der nicht schon über das öffentliche Ursprungs-Repo öffentlich ist – Ursprungs-Begriffe
  sind dort kein Geheimnis, sondern nur im Factory-Repo fehl am Platz; sie verschwinden im
  Bereinigungs-PR (4) unter CI und Ruleset, und C1 prüft das vor dem Release.
- **Q4 · Besitz im Factory-Repo:** dort eine eigene `docs/factory/OWNERSHIP.md` im selben Format.
  Seite `factory` = ausgeliefert (heute die 111 Dateien der Ursprungs-Liste); Seite `project` = gehört
  dem Factory-Repo selbst: `CLAUDE.md`, `README.md`, `CHANGELOG.md`, `factory.config.yml`,
  `docs/factory/PROJECT-CONTEXT.md`, `.claude/settings.project.json`, `.gitignore.project`, die
  zusammengesetzten `.claude/settings.json`/`.gitignore`, `.github/workflows/ci.yml`,
  `.github/workflows/release.yml`, `docs/specs/**`, `tasks/**` und ab T2 `templates/**`.
  Self-Tests, die Ursprungs-Zustände prüfen (Dateizahlen, Fixtures der T1a-Aufteilung), werden auf das
  Factory-Repo umgestellt, nicht übersprungen.
- **Q1 · Release-Manifest (Vertrag für T2):** Asset `factory-release.json` je Release:
  `{"schema":1,"repo":"nothra/dev-factory","version":"vX.Y.Z","commit":"<40 hex>","files":[{"path":"…","sha256":"…"}]}`,
  `files` = Seite `factory` laut `OWNERSHIP.md` am Tag, nach `path` sortiert (`LC_ALL=C`), Hash per
  `shasum -a 256` über den Blob am Tag (`git show <tag>:<pfad>`, unabhängig vom Arbeitsbaum).
  Erzeugt von `scripts/factory-release-manifest.sh <ref>` – **ausgeliefert**, weil T2
  (`factory-sync.sh`, Integritäts-Gate) dieselbe Hash-Logik braucht.
- **Q1 · Ablauf einer Version (Abweichung von D6 „Versionsangabe aus dem Tag erzeugt"):** Ein Bot
  kann nach dem Taggen nicht auf `main` schreiben (Ruleset). Deshalb: **Release-PR** setzt die
  Versionszeile in `FACTORY.md` und den `CHANGELOG.md`-Abschnitt (Text per `/release-notes`) →
  Merge → Mensch setzt den Tag auf `main` → Workflow `release.yml` (nur Factory-Repo, `push: tags
  v*`) prüft fail-closed „Version in `FACTORY.md` == Tag" und „`CHANGELOG.md` hat einen Abschnitt
  zum Tag", erzeugt das Manifest und legt das GitHub Release an (Notes = CHANGELOG-Abschnitt,
  Asset = Manifest). Passt etwas nicht, entsteht kein Release; der Tag wird gelöscht und neu gesetzt.
- **Q3 · Lint im Factory-Repo (Abweichung von D9 „ShellCheck"):** vorerst `commands.lint` =
  `bash -n` über alle getrackten `*.sh`, CI-Job `lint` in `ci.yml` des Factory-Repos. ShellCheck
  folgt als Issue im Factory-Repo, wenn der Fundbestand bekannt ist.
- **Q3 · Bereinigung auch von ADRs und Lessons:** Im Factory-Repo werden ADRs und Lessons sprachlich
  vom Ursprungs-Repo gelöst (Wortlaut und Beispiele, keine Entscheidung, keine Regel). Das ist die einzige
  erlaubte Änderung an angenommenen ADRs; erlaubte Rest-Treffer sind qualifizierte
  Herkunftsverweise und der Herkunftshinweis in `README.md`/`CHANGELOG.md` (AK C1).
- **Tests (TDD) für T1b-1** in `scripts/project/tests/`: `paths` gegen ein Fixture-Repo mit
  Umbenennung; die Umschreibregel gegen Beispiel-Messages und -Zeilen (inkl. Gegenbeispiele:
  qualifiziert, Farbcode, `#!`, String-Fixture); `verify`/`scan`-Entscheidungslogik gegen
  präparierte Fixture-Repos mit `gitleaks`-Stub im `PATH` (Messung brechen, nicht nur Input – Lesson
  aus nothra/tch-gastro-services#319). `git filter-repo` selbst läuft in keinem Test und in keiner CI.

## Nachtrag 2026-10-24 · Konsumenten-Vertrag (Verweis auf ADR-064)

Die Zuordnungstabelle `docs/factory/OWNERSHIP.md` (Nachtrag zu T1a) gehört seit ADR-064 D5 dem Repo (Seite `project`) und ist nicht mehr
Teil des Release-Manifests. Ein einbindendes Projekt bestimmt die Seite `factory` über seinen `factory.lock` (Pfadmenge des Release-Manifests);
die Tabelle gilt nur im Factory-Repo selbst. Die Prüfungen gegen die Tabelle (Aussage zu `factory-self-test` im Nachtrag zu T1a) laufen seit ADR-064 D6 zum Teil in `project-self-test`; dessen Eintrag in das Ruleset `protect-main` ist am 2026-10-25 erfolgt (Issue #26); die Required-Check-Liste in T1b Q5 nennt den Stand vom Bootstrap (`pr-closes-issue`, `config-validation`, `factory-self-test`, `lint`) und ist um `project-self-test` zu lesen. Details und Konsequenzen: ADR-064.

## Nachtrag 2026-10-25 · Abholen und Integritäts-Gate (Spec #23, Q-23.1–Q-23.3)

Aus `/architecture` zu #23 (T2a-2); gilt als angenommen mit der Umsetzung in #23. Verfeinert D1, D3 und D4.
**E7 ersetzt** den Satz in D3, das Manifest führe die zusammengesetzten Dateien als `composed` mit
Fragment-Hashes; sonst kein Widerspruch zu D1–D4 oder ADR-064.

- **E1 · Transport (Q-23.1):** Dateien per `git clone --depth 1 --branch <tag>` des öffentlichen
  Factory-Repos in ein Temp-Verzeichnis, das Manifest per `curl -fsSL` vom Release-Asset
  (`…/releases/download/<tag>/factory-release.json`). Beides ohne Token. Für Tests umlenkbar über
  `FACTORY_UPSTREAM_GIT_URL` und `FACTORY_RELEASE_BASE_URL` (ein lokales Fixture-Repo mit Tags,
  Manifeste per `file://`); sonst aus `upstream.repo` gebildet (E2).
  *Alternativen:* Tarball per `curl` (kein Abgleich mit dem Commit-SHA des Manifests möglich, F-23.1);
  `gh release download`/`gh api` (braucht eine `gh`-Anmeldung, D1 verlangt „ohne Token"); einzelne
  Dateien über `raw.githubusercontent.com` (über 100 Abrufe je Version, kein konsistenter Stand eines
  Tags). Mit `git` prüft die Abholung zusätzlich, dass der Tag auf `commit` aus dem Manifest zeigt.
- **E2 · Quell-Repo:** Schlüssel `upstream.repo` in `factory.defaults.yml` (Default
  `nothra/dev-factory`), überschreibbar in `factory.config.yml` – derselbe Schlüssel, den D7 für die
  Fund-Ablage vorsieht; er entsteht schon jetzt. Das Feld `repo` im Lock ist **nie** die Quelle, es
  muss `upstream.repo` gleichen (sonst Abbruch, F-23.1). Grund: Der Lock ist Repo-Inhalt; ein PR, der
  ihn auf ein anderes Repo mit passendem Manifest zeigen ließe, würde sonst die CI-Stufe bestehen.
- **E3 · Aufruf:** `factory-sync.sh <version> [--adopt]`; `--compose [--check]` bleibt unverändert.
  `<version>` muss `^v[0-9]+\.[0-9]+\.[0-9]+$` erfüllen, geprüft vor jedem Netzzugriff (kein Wert, der
  `git` als Option erreicht). `--adopt` ist der Schalter der Erstabholung (Spec #23 AK2.2e) und nur
  ohne `factory.lock` zulässig; mit Lock wird er abgelehnt, damit F2 nicht umgehbar ist.
- **E4 · Ablauf der Abholung in zwei Phasen** (F4, Spec #23 AK2.2b):
  1. *Prüfen, nichts im Repo geschrieben:* (a) Vorbedingung im Arbeitsbaum, offline und zuerst: mit
     Lock muss die lokale Gate-Stufe (E8) grün sein, sonst Abbruch mit Dateiliste (F2); ohne Lock
     werden Dateien an Manifest-Pfaden mit abweichendem Inhalt gesammelt, ohne `--adopt` Abbruch mit
     Liste. (b) Manifest holen und prüfen: gültiges JSON, `schema` 1, `version` = Tag, `repo` =
     `upstream.repo`, jeder Pfad relativ, ohne `..`, nicht doppelt, keine Anpassungsstelle und kein
     Projektbereich (E6). (c) Tag klonen, `HEAD` = `commit`, jede Datei hat den Manifest-Hash.
     (d) Zusammensetzen in einem Temp-Baum aus dem neuen Factory-Fragment und den aktuellen
     Projekt-Fragmenten (bestehendes `--compose` mit `FACTORY_DIR` auf den Temp-Baum).
  2. *Übernehmen:* Jede Zieldatei, die überschrieben oder gelöscht wird (übernommene Dateien,
     zusammengesetzte Dateien, `factory.lock`), wird vorher in ein Backup kopiert. Dann neue Dateien
     schreiben, entfallene löschen (Pfade des alten Locks, die das Manifest nicht mehr nennt),
     zusammengesetzte Dateien schreiben, **zuletzt** `factory.lock` als Byte-Kopie des Manifests.
     Scheitert ein Schritt, stellt ein `trap` das Backup wieder her und entfernt neu angelegte Dateien.
     Ein harter Abbruch des Prozesses (`SIGKILL`, Stromausfall) während Phase 2 ist nicht abgedeckt;
     Restrisiko, weil Phase 2 nur lokale Kopien ausführt. Die anschließende Prüfung
     `--compose --check` läuft allerdings schon in der **neuen** Fassung des Skripts aus dem Release –
     Code des abgeholten Tags; wer `factory-sync.sh` automatisiert aufruft, tut das deshalb ohne
     Anmeldedaten in der Umgebung (E12) – seit #37 läuft die Abholung in einem eigenen Job bzw. Prozess ohne
     Token (Nachtrag 2026-10-31, E17/E20); das verbleibende Restrisiko steht dort. Leere Verzeichnisse nach dem Löschen bleiben
     (Git führt sie nicht).
- **E5 · Gemeinsame Bibliothek `scripts/lib/factory-lock.sh`** (übernommen, gesourct relativ zum
  Skript): Hash per `shasum -a 256` bzw. `sha256sum`, Prüfung von Lock/Manifest (E4 1b), Abruf des
  Manifests (E1), Liste der Projektbereiche (E6). Abholung und Gate nutzen sie; `ownership-check.sh`
  behält seinen Lock-Leser (#22), um dessen Verhalten nicht anzufassen.
- **E6 · Projektbereiche (Q-23.2):** Die Verzeichnisse, in die die Factory nie liefert –
  `scripts/project/`, `docs/project/`, `docs/adr/`, `docs/specs/`, `tasks/` –, stehen als feste Liste
  in `factory-lock.sh`, **nicht** in `customization-points.txt`. Die Abholung lehnt ein Manifest ab, das
  einen Pfad darin oder eine Anpassungsstelle liefern würde. Begriffe: *Anpassungsstelle* = Datei, die
  das Projekt selbst pflegt (ADR-064 D4, wörtliche Liste); *Projektbereich* = Verzeichnis, das nur das
  Projekt füllt. Weitere projekteigene Workflows und App-Code sind dadurch geschützt, dass die Abholung
  nur Pfade aus Manifest und altem Lock berührt.
  *Alternativen:* Präfixe in `customization-points.txt` (kehrt ADR-064 D4 um, dort sind `tasks/**` und
  `docs/specs/**` bewusst keine Anpassungsstellen, und die Teilmengen-Kontrolle der Projekt-Suite prüft
  das); kein Schutz der Verzeichnisse (verlässt sich allein auf die Tabelle im Factory-Repo, ein
  Zuordnungsfehler dort würde in jedem Konsumenten schreiben).
- **E7 · Zusammengesetzte Dateien (Q-23.3):** ADR-064 D1 gilt, der Lock ist das Manifest unverändert
  (Schema 1, ohne `composed`). Die Integrität von `.claude/settings.json` und `.gitignore` prüft die
  lokale Gate-Stufe über `factory-sync.sh --compose --check`. Fragment-Hashes braucht es nicht: Das
  Factory-Fragment ist eine übernommene Datei mit Hash im Lock, das Projekt-Fragment gehört dem
  Projekt.
- **E8 · Gate `scripts/checks/factory-integrity-check.sh`** (übernommen):
  - *Moduswahl:* `factory.lock` vorhanden (`-e` **oder** `-L`) → prüfen; sonst No-op mit Hinweis,
    Exit 0 (Factory-Repo). Ein Lock, der ein toter Symlink ist, gilt als vorhanden und unlesbar
    (Exit 2). Guard in der Projekt-Suite: Das Factory-Repo trackt kein `factory.lock`.
  - *Lokal (Standard, offline):* Lock gültig (E5); jede Lock-Datei existiert, ist eine reguläre Datei
    und hat den eingetragenen Hash; `--compose --check` grün. Abweichung → Exit 1 mit Dateiname und
    Hinweis „Änderung gehört nach `nothra/dev-factory`"; fehlendes `jq`/Hash-Werkzeug, ungültiger Lock →
    Exit 2.
  - *`--ci`:* lokal, dazu das Manifest von `lock.version` aus `upstream.repo` holen und mit dem Lock
    vergleichen (beide mit `jq -S .` normalisiert, ganzes Dokument). Nicht erreichbar, Tag oder Asset
    fehlt → Exit 2 (fail-closed, D4).
  - *Verdrahtung:* fester Check in `pre-commit.sh` und `pre-push.sh` (Factory-Datei, nicht über
    `*.d/`); CI-Job `factory-integrity` in `factory-ci.yml` mit `--ci` (`yq` über
    `scripts/install-yq.sh`, weil `upstream.repo` aus der Config kommt). Im Factory-Repo läuft der Job
    als No-op grün und ist kein Required Check; im Konsumenten trägt ihn T2a-4 ins Ruleset ein (Reihenfolge: Factory-ADR-029, Nachtrag
    2026-11-24, #62).
- **E9 · Tests (offline):** Fixture-Upstream = lokales Git-Repo mit zwei Tags, Manifeste als Dateien
  per `file://`; Stubs für `curl`, `git` und das Hash-Werkzeug im `PATH` brechen die Messung (Lesson aus
  nothra/tch-gastro-services#319). Die neue Bibliothek kommt in alle Test-Scaffoldings (Lesson aus
  nothra/tch-gastro-services#197). Die Compose-Tests der ausgelieferten Suite bauen ihre
  Projekt-Fragmente selbst (Spec #23 AK-28a); die Prüfungen am echten Repo (Fragmente vorhanden,
  committet == Zusammensetzung) wandern in die Projekt-Suite.

**Konsequenzen:** neue Factory-Dateien `scripts/lib/factory-lock.sh` und
`scripts/checks/factory-integrity-check.sh` (je eine Zeile `factory` in `OWNERSHIP.md`); neuer
Config-Schlüssel `upstream.repo`; `curl` und `git` sind für Abholung und CI-Stufe Voraussetzung (lokale
Stufe braucht nur `jq` und ein Hash-Werkzeug). Jeder Commit und Push im Konsumenten hasht alle
Lock-Dateien (heute 114). Gemessen am 2026-10-25 auf macOS: ein `shasum`-Aufruf über alle Dateien
≈ 0,05 s, ein Aufruf je Datei ≈ 1,8 s – E5 hasht deshalb in **einem** Aufruf (Dateiliste per
`xargs -0`), nicht in einer Schleife je Datei.

## Nachtrag 2026-10-30 · Update-Workflow und Update-PR (Spec #24, Q-24.5/Q-24.6)

Aus `/architecture` zu #24 (T2a-3); angenommen, umgesetzt in #24. Verfeinert D2; kein
Widerspruch zu D1–D4, E1–E9 oder ADR-064. Die Verhaltensentscheidungen Q-24.1–Q-24.4 stehen in der Spec.

- **E10 · Logik in einem Skript, Workflow dünn:** `scripts/factory-update.sh` (übernommen) trägt den
  ganzen Ablauf; `.github/workflows/factory-update.yml` (übernommen) ist nur Auslöser: `schedule`
  (täglich) + `workflow_dispatch`, `concurrency: { group: factory-update, cancel-in-progress: false }`,
  `permissions: contents: read` für `GITHUB_TOKEN` (alle Schreibzugriffe laufen über den PAT),
  `actions/checkout@v7` (seit #43, vorher `@v4`) mit `fetch-depth: 0` und `persist-credentials: false`, `yq` über
  `scripts/install-yq.sh`, dann `bash scripts/factory-update.sh` mit `FACTORY_SYNC_TOKEN` als Env.
  *Alternativen:* Logik inline im YAML (offline nicht testbar, Kernprinzip „Bash orchestriert");
  Fremd-Action wie `peter-evans/create-pull-request` (zusätzliche Lieferketten-Abhängigkeit mit
  Schreibrechten, Branch-/PR-Regeln aus Q-24.3/Q-24.4 nicht abbildbar, nicht offline testbar).
- **E11 · Ablauf von `factory-update.sh`** (Reihenfolge ist Teil der Entscheidung):
  1. *Moduswahl:* kein `factory.lock` (`-e`/`-L` wie E8) → Hinweis, Exit 0, kein Token, kein Netz
     (AK-24e). Lock vorhanden → Lock lesen über `scripts/lib/factory-lock.sh`; ungültig → Exit 1
     (F-24.3).
  2. *Token:* `FACTORY_SYNC_TOKEN` leer → Exit 1 mit Verweis auf `OPERATING.md`. Sonst
     `gh api repos/$GITHUB_REPOSITORY --jq .permissions.push` mit `GH_TOKEN=$FACTORY_SYNC_TOKEN`; Fehler
     oder nicht `true` → Exit 1 (FS-T2.3). Kein Rückfall auf `GITHUB_TOKEN`: das Skript liest ihn nie.
     Vorbehalt: ob `permissions.push` die Rechte eines Fine-grained-Tokens oder die Rolle seines
     Besitzers meldet, ist offline nicht belegbar (Q-24.7). Ein Token mit zu knappen Rechten wird dann
     erst beim Push bzw. bei `gh pr create` rot – rot bleibt der Lauf in jedem Fall; der Beleg am
     echten Repo folgt in T2a-4 (`nothra/tch-gastro-services#428`).
  3. *Neueste Version:* `gh api --paginate repos/<upstream.repo>/releases` (mit Token, kein
     Rate-Limit für anonyme Abrufe vom Runner). Kandidaten: `draft == false`, `prerelease == false`,
     `tag_name` erfüllt `^v[0-9]+\.[0-9]+\.[0-9]+$`, ein Asset `factory-release.json`; die höchste nach
     numerischem Vergleich der drei Teile (kein `sort -V`, bash 3.2/BSD). Abruf scheitert oder Antwort
     ist kein JSON-Array → Exit 1 (F-24.2). Keine Kandidaten oder höchste ≤ N → Hinweis, Exit 0
     (AK2.4b).
  4. *Stand des Branches/PRs* (Ziel V): offener PR = `gh pr list --head chore/factory-update --state
     open`; seine Version ist `version` aus `factory.lock` auf `origin/chore/factory-update`
     (`git show`), nicht Titel oder Body. Gleich V → Hinweis, Exit 0, kein Push (AK-24b). Kein offener
     PR, aber ein geschlossener, nicht gemergter PR dieses Branches trägt im Kopf des Bodys (vor der
     ersten Release-Überschrift aus E13) die Marke `<!-- factory-update-version: V -->` → Hinweis mit
     PR-Link, Exit 0 (AK-24d). Eine Marke in den zitierten Release Notes zählt nicht.
  5. *Neuaufbau:* `git checkout -B chore/factory-update origin/main`, `bash scripts/factory-sync.sh V`
     (scheitert → Exit 1, nichts gepusht, F-24.1), ein Commit `chore: factory auf V heben` mit
     expliziter Identität (`-c user.name=factory-update -c user.email=factory-update@localhost`, Lesson
     nothra/tch-gastro-services#334). Push nur auf `refs/heads/chore/factory-update` mit
     `--force-with-lease=refs/heads/chore/factory-update:<zuvor gelesener SHA>` (leer, wenn der Branch
     noch nicht existiert) – nie ein anderes Ziel (F1).
  6. *PR:* offener PR → `gh pr edit` (Titel, Body); sonst `gh pr create --base main --head
     chore/factory-update --label enhancement` (Art-Label laut `git-workflow.md`, „Infra/Tooling"),
     nicht als Draft. Nie `gh pr merge`, nie `--auto` (AK2.4).
- **E12 · Push-Anmeldung ohne Token in Argumenten oder Config:** Der Push setzt per `-c` einen
  Credential-Helper, der `username=x-access-token` und `password=$FACTORY_SYNC_TOKEN` zur Laufzeit aus der
  Umgebung ausgibt (`credential.helper=` leert vorher geerbte Helper). Das Token steht so weder in der
  Prozessliste noch in `.git/config`; gegen ein lokales `file://`-Origin in Tests ist der Helper wirkungslos.
  *Alternativen:* `actions/checkout` mit `token:` (scheitert ohne Secret schon vor dem No-op aus
  E11.1); `gh auth setup-git` (schreibt in die globale Git-Config – im Test die des Entwicklers);
  Token in der Remote-URL (landet in `.git/config` und Fehlermeldungen).
  *Abholung ohne Token (Security-Review):* `factory-sync.sh` ersetzt sich beim Abholen selbst und startet
  sich danach in der Fassung des Release neu – Code eines noch ungeprüften Tags. Das Skript ruft es deshalb
  mit `env -u FACTORY_SYNC_TOKEN -u GH_TOKEN -u GITHUB_TOKEN` auf; Push und `gh` laufen erst danach mit dem Token.
  Das verhinderte nur das **versehentliche** Erben, war aber keine Grenze gegen bösartigen Code des Release im
  selben Job (`core.fsmonitor`, `/proc/<ppid>/environ`, Workflow-Datei im Update-PR). **Ersetzt durch #37** (Nachtrag
  2026-10-31, E17–E22): vier Jobs, Token nur in `preflight`/`publish`, Release-Code nur in `fetch`, Token als
  Environment-Secret – das verbleibende Restrisiko benennt der Nachtrag ehrlich.
  *Ohne Git-Hooks (Review-Iteration 4):* Nach der Abholung rufen installierte Hooks (`install-hooks.sh`:
  `pre-commit`/`pre-push` relativ zum Arbeitsbaum) Skripte des Release auf; der `pre-push`-Hook erbte das Token,
  das der Credential-Helper aus der Umgebung liest, und ein rotes Gate darin bräche den Push ab, den F1 als
  Update-PR vorsieht. Checkout, Fetch, Commit und Push laufen daher mit `-c core.hooksPath=/dev/null` – das
  schaltet alle Hook-Typen ab, nicht nur die von `--no-verify` erfassten.
- **E13 · PR-Body:** Titel `chore: factory auf V heben`. Body in dieser Reihenfolge: ein Satz „hebt
  von N auf V", die Marke aus E11.4, der Hinweis aus AK-24c (Branch gehört dem Workflow, wird bei
  jeder neuen Version neu aufgebaut, eigene Commits entfallen dann), dann je Version in (N, V] neueste
  zuerst eine Überschrift `## <version>` mit dem Release-Body aus E11.3 (AK-24a). Der Release-Body ist
  der CHANGELOG-Abschnitt der Version (`release.yml`); er ist Inhalt des Factory-Repos und geht als
  Daten in den Body, nicht in eine Shell-Auswertung (`--body-file`).
- **E14 · Ausnahme im Gate `pr-closes-issue`** (Fund aus `/architecture`, entschieden 2026-10-30): Ein
  Update-PR hat kein Issue und wäre am Required Check `pr-closes-issue` immer rot (AK2.4).
  `scripts/checks/pr-closes-keyword-check.sh` lässt einen PR ohne Closing-Keyword durch, wenn **beide**
  gelten: Head-Branch `chore/factory-update` **und** Head-Repo = Basis-Repo (ein Fork-PR mit gleichem
  Branch-Namen bleibt geprüft). Eigene Meldung, Exit 0. Der Job in `factory-ci.yml` reicht dafür
  `github.head_ref`, `github.event.pull_request.head.repo.full_name` und `github.repository` als Env
  durch. Das Gate ist ein Hygiene-Gate (verwaiste Issues), keine Sicherheitsgrenze; wer pushen darf, kann
  die Ausnahme nutzen – akzeptiert. Der Check-Name bleibt (ADR-029 unverändert).
  *Alternative:* der Workflow legt je Update-PR ein Issue an und schreibt `Closes #<nr>` (Gate
  unverändert, aber Issue-Lebenszyklus bei Neuaufbau und Ablehnung mitpflegen, Token braucht
  zusätzlich *issues:write*) – verworfen.
- **E15 · Token-Rechte (Q-24.6):** Fine-grained PAT, nur auf das Konsumenten-Repo: *Contents:
  read and write*, *Pull requests: read and write*, *Workflows: read and write* (eine Version, die eine
  Datei unter `.github/workflows/` ändert, lässt sich sonst nicht pushen), *Metadata: read* (implizit).
  Öffentliche Repos wie `nothra/dev-factory` liest jeder Fine-grained PAT ohne eigenes Recht.
  *issues:write* auf `nothra/dev-factory` (D2) braucht erst T2b (Fund-Ablage) und wird dort ergänzt.
  Laufzeit ≤ 1 Jahr; Anlage, Ablauf und Rotation in `OPERATING.md` (neuer Abschnitt im Einmal-Setup,
  Verweis aus §5.5a).
- **E16 · Tests (offline, ausgelieferte Suite):** Upstream-Fixture aus #23 (lokales Repo mit Tags,
  `FACTORY_UPSTREAM_GIT_URL`/`FACTORY_RELEASE_BASE_URL`), dazu ein lokales Bare-Repo als `origin` des
  Konsumenten und ein `gh`-Stub im `PATH`, der Release-Liste, Repo-Rechte und PR-Zustand aus Dateien
  liefert und jeden Aufruf protokolliert. Belege über Protokoll (kein schreibender Aufruf, kein
  `merge`), Branch-SHA in `origin` und `main` vor/nach. Wiring-Tests an den echten Zeilen von
  `factory-update.yml` (Trigger, `concurrency`, Token-Quelle, kein `GITHUB_TOKEN` im Skript-Schritt) und
  am Env-Durchreichen des `pr-closes-issue`-Jobs. Mutationsbelege für Token-Prüfung (FS-T2.3) und
  Fork-Bedingung (E14). Die neue Bibliotheks-Nutzung kommt in alle Scaffoldings (Lesson
  nothra/tch-gastro-services#197).

**Konsequenzen:** neue Factory-Dateien `scripts/factory-update.sh` und
`.github/workflows/factory-update.yml` (je eine Zeile `factory` in `OWNERSHIP.md`); geändert
`scripts/checks/pr-closes-keyword-check.sh`, `.github/workflows/factory-ci.yml` (Env des Jobs
`pr-closes-issue`), `docs/factory/OPERATING.md`, `docs/factory/guidelines/git-workflow.md` (Ausnahme bei
der Closes-Regel nennen). Im Factory-Repo läuft der Workflow täglich als grüner No-op. Der erste echte
Lauf – und damit der Beleg, dass die Gates am Update-PR tatsächlich anlaufen – ist Teil von T2a-4.

## Nachtrag 2026-10-31 · Token und Release-Code trennen (Spec #37, Q-37.1–Q-37.6)

Aus `/architecture` zu #37 (Security-Review zu #24); Status: Accepted (2026-11-01, mit der Umsetzung in #37). **Ersetzt** das „Restrisiko akzeptiert" aus E4 (letzter Absatz Phase 2) und E12 (Absatz
„Abholung ohne Token") und die Job-Struktur aus E10; E11 (Ablauf und Reihenfolge), E13–E16 bleiben, soweit
unten nicht verändert. Die Verhaltensentscheidungen stehen in `docs/specs/spec-37-factory-sync-token-trennen.md`.

**Bedrohung:** Release-Code (die neue Fassung von `factory-sync.sh` samt `--compose --check`) läuft
während der Abholung. Ein kompromittiertes Release soll `FACTORY_SYNC_TOKEN` nicht erreichen, bevor ein
Mensch den Update-PR geprüft hat. Drei Wege (Issue #37): `.git/config` (`core.fsmonitor`) für den folgenden
Git-Aufruf des Elternprozesses, `/proc/<ppid>/environ` bzw. `sudo` auf dem Runner, und das
Repository-Secret für `pull_request`-Workflows des Update-PRs.

- **E17 · Vier Jobs, Secret nur in zwei davon.** `factory-update.yml` besteht aus:
  1. `guard` – **ohne** `environment`, ohne Checkout-Anmeldung: prüft (a) ob `factory.lock` existiert
     (kein Lock → die übrigen Jobs entfallen, grüner No-op ohne Token und ohne Freigabe, F-37.3) und
     (b) dass **kein Repository-Secret** `FACTORY_SYNC_TOKEN` existiert. Ein Job ohne Environment sieht
     nur Repository-Secrets; er reicht den Wert als `FACTORY_SYNC_TOKEN_REPO_SECRET` an
     `factory-update.sh guard`, das bei nicht-leerem Wert mit Verweis auf `OPERATING.md` §0.3 rot endet
     (AK-37f, Q-37.4: **hart rot**, nicht nur Doku – ein Environment-Secret gleichen Namens überstimmt das
     Repository-Secret nur im Environment-Job, PR-Workflows sähen es weiter).
  2. `preflight` – `environment: factory-update`, nur Code aus `main`: Token-Prüfung (FS-T2.3, E11.2),
     neueste Version, Stand von Branch und PR (E11.3/E11.4). Nichts zu tun → Exit 0, Ausgabe `version`
     leer, die Folge-Jobs entfallen. Sonst Ausgabe `version` (per Regex `^v[0-9]+\.[0-9]+\.[0-9]+$`
     validiert) und `base_sha` (`origin/main`). Führt **keinen** Release-Code aus.
  3. `fetch` – **ohne** `environment`, ohne Secret, `permissions: contents: read`: Checkout, `yq`,
     `factory-update.sh fetch <version> <base_sha>`: baut den Neuaufbau (`factory-sync.sh`, ein Commit)
     und legt **nur** `git bundle create update.bundle <base_sha>..HEAD` als Artefakt ab. Hier läuft
     Release-Code; das Token existiert in diesem Job und auf diesem Runner nicht (kein `env -u`, kein
     gleicher Prozessbaum, kein `/proc`-Zugriff, `sudo` bleibt auf einem Wegwerf-Runner wirkungslos). **Berichtigt:** Das gilt für `FACTORY_SYNC_TOKEN`; das Runtime-Token des Laufs liegt auch auf diesem Runner – Abschirmung siehe Nachtrag 2026-11-20, E28–E34 (#41).
  4. `publish` – `environment: factory-update`, nur Code aus `main`, `needs: [preflight, fetch]`: lädt das
     Artefakt, prüft es (E18), pusht und legt den PR an (E11.5/E11.6 mit dem neuen Ablauf). Führt keinen
     Release-Code aus.
  *Alternativen:* (A) nur Environment-Secret, ein Job – schließt Weg 3, nicht Weg 1/2 (Release-Code läuft
  weiter im Job mit Token); (B) nur Zwei-Job-Aufteilung mit Repository-Secret – schließt Weg 1/2, nicht
  Weg 3; (C) Release-Code im selben Job per `unshare`/Benutzerwechsel absondern – auf dem Runner mit
  passwortlosem `sudo` keine Grenze, schwer testbar; (D) kurzlebiges GitHub-App-Token statt PAT – eigenes
  Thema (neue Abhängigkeit, Einrichtung je Repo), als Ausbaustufe offen. **Beide** Maßnahmen sind nötig
  (Q-37.1). Verworfen auch: Release-Code gar nicht ausführen (Abholung ohne Neustart in neuer Fassung) –
  ändert den Vertrag aus E4/#23.
- **E18 · Übergabe als Daten, Prüfung im Token-Job (Q-37.2).** Das Artefakt enthält ausschließlich den
  Bundle (keine Konfiguration, keine Hooks, keine Arbeitsbaumdateien). `publish` holt aus ihm in einen
  frischen Checkout von `main` in einen Quarantäne-Ref (`git bundle verify`, `git fetch <bundle>`; Git
  führt dabei keinen Code aus dem Bundle aus) und prüft **vor** dem Push, alle Prüfungen fail-closed:
  genau ein Commit, Elternteil = aktuelles `origin/main` (bewegt sich `main` zwischen den Jobs, endet
  der Lauf rot, der nächste baut neu auf); keine Modi `120000`/`160000` (Symlink, Submodul); keine geschützten Stellen im Manifest (Projektbereiche und Anpassungsstellen, `fl_protected_findings` wie in `factory-sync.sh` – das Manifest gehört dem Release); Pfade ⊆
  Pfade des alten Locks ∪ Pfade des neuen Manifests ∪ zusammengesetzte Zieldateien ∪ `factory.lock`;
  `factory.lock` im Bundle ist byte-gleich zum **frisch** aus dem Release geholten Manifest (E1, über
  `scripts/lib/factory-lock.sh` aus `main`) und trägt die erwartete Version; jede Manifest-Datei im Baum
  hat den Manifest-Hash. Der Commit wird **nicht** aus dem Bundle übernommen, sondern mit dem Baum des
  Quarantäne-Commits neu erzeugt (`git commit-tree`, feste Identität aus E11.5): Autor, Nachricht,
  Signatur und Zusatz-Header des Release-Codes gelangen nicht in den Branch. Der Push setzt auf eine SHA
  (`<sha>:refs/heads/chore/factory-update`) statt auf `HEAD`; der Arbeitsbaum wird nicht mehr
  umgeschaltet (entfällt: `checkout -B`, `ORIG_REF`, Rückkehr im `trap`).
- **E19 · Token als Environment-Secret (Q-37.3/Q-37.5).** Das PAT liegt als Secret im Environment
  `factory-update` (*Deployment branches: nur `main`*, keine Pflicht-Reviewer – der Lauf ist täglich
  und unbeaufsichtigt), **nicht** als Repository-Secret. `pull_request`-Workflows auf
  `chore/factory-update` laufen auf einem Branch ≠ `main`: ein Job mit diesem Environment wird
  abgelehnt, ein Job ohne es sieht das Secret nicht. Ein manueller `workflow_dispatch` von einem anderen
  Branch scheitert aus demselben Grund (gewollt). `OPERATING.md` §0.3 wird entsprechend umgeschrieben
  (Environment anlegen, Branch-Regel, Secret dort, Umzug eines bestehenden Repository-Secrets). Voraussetzung:
  Environments mit Branch-Regel – für private Repos plan-abhängig, **vor der Einbindung je Konsument
  prüfen** (menschlicher Schritt); wo sie fehlen, bleibt nur die manuelle Abholung (`factory-sync.sh`),
  der Auto-Update-Weg gilt dort als nicht abgesichert (kein Ersatzpfad mit Organisations-Secret: es wäre
  für PR-Workflows weiter sichtbar). Ob GitHub die Regel wie beschrieben durchsetzt, belegt erst ein Lauf am
  echten Repo (Test-PR, dessen Workflow `${{ secrets.FACTORY_SYNC_TOKEN }}` ausgibt – maskiert, leer
  erwartet; T2a-4, `nothra/tch-gastro-services#428`).
- **E20 · Skript mit vier Aufrufformen.** `factory-update.sh guard | preflight | fetch | publish`; der
  Workflow ruft nur diese. Ohne Argument läuft die Kette in einem Prozess (für Offline-Tests und lokal):
  Abholung in einem frischen Klon des Konsumenten unter `$WORK` **ohne** Token (`env -u`), Übergabe
  per Bundle, danach Prüfung und Push wie in `publish`. So prüfen die spec-24-Tests (AK2.2d, F3, AK-24a–d,
  F-24.1) denselben Weg wie der Workflow (AK-37d). Mit `GITHUB_ACTIONS=true` verweigert die Kurzform den
  Lauf (kein Token neben Release-Code in CI). Die gemeinsamen Funktionen bleiben in einer Datei (kein
  zweites Skript, keine zweite Lib: ein einzelnes Skript, das `publish` nur aus `main` lädt, erfüllt F-37.4,
  solange der Job `main` auscheckt).
- **E21 · Concurrency (Q-37.6).** Die Gruppe `factory-update` (kein Abbruch) steht weiter auf
  Workflow-Ebene und deckt alle vier Jobs; der Artefaktname trägt `${{ github.run_id }}`, damit sich Läufe
  nicht überschreiben. `checkout@v7`, `upload-artifact@v7`, `download-artifact@v8` (seit #43, vorher `@v4`,
  vgl. E10); ein SHA-Pin der Actions ist eine eigene, übergreifende Entscheidung.
- **E22 · Tests (ergänzt E16).** (a) *Wiring* an der echten `factory-update.yml`, per `yq` je Job: nur
  `preflight` und `publish` tragen `environment: factory-update`; `secrets.FACTORY_SYNC_TOKEN` kommt in
  `preflight`/`publish` und in genau einer Zeile in `guard` (als `FACTORY_SYNC_TOKEN_REPO_SECRET`) vor,
  **nie** in `fetch`; `fetch` hat kein `environment`; die Job-Abhängigkeiten stimmen; `GITHUB_TOKEN`
  taucht nicht auf; jeder Job, der Release-Code ausführt, hat `permissions: contents: read`. Die bisherigen
  Anker an der alten Ein-Job-Struktur (`wf_wired_24`) werden durch diese strengeren ersetzt; sonst bleibt
  keine spec-24-Assertion verändert. (b) *Verhalten* (Fixture-Release, dessen Abholcode `.git/config`
  (`core.fsmonitor` mit Marker), einen Hook, eine Datei außerhalb der Pfadliste und einen Symlink schreibt):
  Marker läuft nie, jede Abweichung → Exit 1 ohne Push (AK-37b/c, F-37.1). (c) *Mutationsbelege* je tragender
  Prüfung (Secret im `fetch`-Job, Pfadprüfung, Elternteil-Prüfung, Manifest-Gleichheit, Repository-Secret-
  Wächter). (d) `guard`: Lock fehlt → No-op ohne Token; `FACTORY_SYNC_TOKEN_REPO_SECRET` gesetzt → rot. (e) *Angepasste spec-24-Anker* (folgen der Mechanik, kein Verhalten
  des Update-PRs ändert sich): die Rückkehr auf `ORIG_REF` entfällt (statt der Mutation: HEAD und lokale Branches des Konsumenten
  bleiben unberührt), das Push-Ziel ist `<sha>:refs/heads/…` statt `HEAD:…`, der Selbst-Ersatz-Test fährt den Modus `fetch` im
  Konsumenten-Checkout (dort ersetzt `factory-sync.sh` die laufende Datei; die Kurzform arbeitet im Klon).

**Restrisiko (ehrlich):**
1. *Das Release selbst ist bösartig und der Mensch bemerkt es im Update-PR nicht.* Die Trennung verhindert
   den Diebstahl des Tokens, nicht die Auslieferung schädlicher Dateien: Änderungen an `.github/workflows/**`
   und Skripten stehen im PR und laufen erst nach Merge – Review des Update-PRs und die Gates des
   Konsumenten bleiben die Grenze.
2. *Lesender Zugriff:* Release-Code in `fetch` sieht den Checkout und das Netz des Runners (Quellcode des
   Konsumenten ist lesbar und könnte hinausgehen). `contents: read` und `persist-credentials: false`
   begrenzen das auf das, was der Checkout ohnehin enthält; ein private Repo bleibt insoweit exponiert.
3. *Verfälschtes Ergebnis:* Release-Code kann den Bundle manipulieren; die Prüfung in E18 fängt Pfade,
   Modi, Elternteil, Manifest und Hashes der übernommenen Dateien. Zusammengesetzte Dateien (E4 Phase 1d)
   werden nur auf Pfad geprüft, nicht auf Inhalt; ihre Prüfung ist das Review des PRs.
4. *Environment-Konfiguration:* Die Schutzwirkung hängt an der Branch-Regel `main` des Environments; sie
   ist ein menschlicher Schritt je Konsument (`guard` erkennt nur das Repository-Secret, nicht eine fehlende
   Branch-Regel).

**Konsequenzen:** geändert `.github/workflows/factory-update.yml` (vier Jobs), `scripts/factory-update.sh`
(vier Aufrufformen, Übergabe per Bundle, kein Checkout im Arbeitsbaum), `docs/factory/OPERATING.md` §0.3,
E4/E10/E12 dieses ADR (Verweise statt „Restrisiko akzeptiert"), Tests in `scripts/checks/tests/factory-lock-tests.sh`
(seit #52 aufgeteilt in `factory-lock-23/24a/24b/37a/37b-tests.sh` mit `lib/factory-lock-fixtures.sh`, Factory-ADR-066).
Keine neue Datei (kein `OWNERSHIP.md`-Eintrag nötig). Bestehende Konsumenten müssen das Secret **vor** dem
Update auf die neue Version umziehen, sonst endet `guard` rot (gewollt); das gehört in die Release-Notes
des nächsten Releases.

## Nachtrag 2026-11-01 · Worktree-Dateispiegelung über `start_work.copy_files` (Spec #47)

Aus `/architecture` zu #47; Status: Accepted (2026-11-02, mit der Umsetzung in #47). **Erweitert Q4**
aus dem Nachtrag 2026-10-19: Neben `commands.install` und `start_work.hint` wandert auch die bisher fest
verdrahtete `.env.local`-Kopie (nothra/tch-gastro-services#236) in die Config. Die Verhaltensentscheidungen
(Hinweis immer bei gesetztem Wert, Opt-out `FACTORY_WT_SKIP_COPY` mit Alias `FACTORY_WT_SKIP_ENV`, fehlende
Elternordner anlegen, nur Einzeldateien) stehen in `docs/specs/spec-47-copy-files-konfigurierbar.md`.

- **E23 · Schlüssel und Lesen.** `start_work.copy_files` ist eine Liste in `factory.defaults.yml`, Default
  `[]`. Die leere Liste macht `start_work.copy_files.*` zur erlaubten Override-Oberfläche (Regel 2 des
  Config-Gates, wie `labels.aspects_extra`). Gelesen wird über einen neuen Helfer
  `factory_cfg_list <pfad>` in `scripts/lib/gate-config.sh`: ein Element je Zeile, leer bei fehlendem
  Schlüssel. `factory_cfg` bleibt für Skalare; die Liste nicht als YAML-Text weiterzureichen hält das
  Parsen an einer Stelle.
- **E24 · Ein Validator für Gate und Skript.** Die Pfadregel steht genau einmal, als Funktion
  `copy_entry_problem <eintrag>` in `gate-config.sh`: leere Ausgabe = gültig, sonst der Ablehnungsgrund.
  Ungültig sind: leer, absolut, ein `..`-Segment, abschließendes `/`, Steuerzeichen (inkl. Zeilenumbruch –
  er würde die zeilenweise Liste aus E23 zerlegen). `config-validation-check.sh` sourct `gate-config.sh`
  und prüft in einer neuen Regel 9 Typ (Liste, Elemente `!!str`) und jeden Eintrag mit dem Validator;
  `start-work.sh` ruft denselben Validator vor jeder Kopie (Defense in depth: das Gate läuft nur im
  pre-push-Hook, nicht vor `start-work.sh`). Ein ungültiger Eintrag wird im Skript gewarnt und
  übersprungen, nie kopiert. Elemente, die keine zeilenweise Pfadangabe sein können (kein String, leer,
  Steuerzeichen) und ein Wert, der keine Liste ist, liefert `factory_cfg_list` gar nicht erst aus;
  `factory_cfg_list_dropped` zählt sie, und `start-work.sh` warnt gesammelt mit dieser Zahl. Ist die Liste
  nicht lesbar (z. B. `yq` fehlt), warnt das Skript ebenfalls und spiegelt nichts.
- **E25 · Kein Schreiben außerhalb des Worktrees.** Vor dem Anlegen fehlender Elternordner wird die
  Elternkette des Ziels Komponente für Komponente ab der Worktree-Wurzel geprüft: Ist eine vorhandene
  Komponente ein Symlink oder kein Verzeichnis, wird der Eintrag übersprungen; fehlende Komponenten werden
  einzeln mit `mkdir` (ohne `-p`) angelegt. Bewusst **strenger** als „Ziel liegt außerhalb": auch ein
  Symlink, der innerhalb des Worktrees bleibt, führt zum Überspringen. Dafür braucht es kein `realpath`
  (unter macOS-Bash 3.2 nicht garantiert) und keine Pfad-Normalisierung. Das Ziel selbst schützt weiter der
  `-e`/`-L`-Guard (nie überschreiben). Die **Quellseite** folgt Symlinks bewusst (`[ -f ]`, `cp -p`): ein
  lokaler Link wie `.env.local -> ~/secrets/…` ist ein legitimer Anwendungsfall; den Abfluss eines solchen
  Inhalts über einen späteren Commit verhindert der Ignore-Guard aus E26.
- **E26 · Schleife im Skript, keine neue Datei.** Die Kopie je Eintrag wird eine Funktion in
  `start-work.sh`, die die bestehende Schutzlogik übernimmt (`-f`-Vorbedingung der Quelle, `-e`/`-L`-Guard,
  `cp -p`, Aufräumen bei Fehlschlag mit `|| true`) und für jeden Fehlerfall zurückkehrt, ohne den Lauf
  abzubrechen. `ENV_COPIED` entfällt; der Hinweis (`start_work.hint`) hängt an keiner Kopie mehr.
  **Nur Gitignoretes wird kopiert:** vor dem `cp` prüft `git -C "$WORKDIR" check-ignore -q -- ./<eintrag>`,
  ob der Eintrag im Worktree ignoriert ist; sonst Warnung und Überspringen, jeder Git-Fehler zählt als
  „nicht ignoriert" (fail-closed). Das `./` ist nötig, weil `check-ignore` sein Argument als Pathspec liest:
  ohne Präfix würde `:x` bzw. `:(top)x` zu `x` aufgelöst und dessen Status geprüft, während `cp` wörtlich
  `:x` schreibt (Security-Nachlauf W2). `--literal-pathspecs` scheidet aus, `check-ignore` lehnt es ab. Grund: mit der frei wählbaren Liste entfällt die Garantie, die an der
  festen `.env.local` hing (die ausgelieferte `.gitignore.project` deckt sie ab) – eine nicht ignorierte
  Kopie läge untracked im Worktree, und `factory-commit.sh` (`git add -A`) committete und pushte sie im
  nächsten Pipeline-Schritt. Geprüft wird im Ziel, nicht im Config-Gate, weil das Ergebnis vom Ziel-Branch
  abhängt (ein Muster nur in der uncommitteten `.gitignore` des Quellbaums zählt nicht). Meldungen geben den
  Eintrag als `printf '%s'` aus, nie über `echo -e`.
- **E27 · Opt-out.** `FACTORY_WT_SKIP_COPY` gewinnt; ist er nicht gesetzt, zählt `FACTORY_WT_SKIP_ENV`.

**Alternativen:**
- *Eigene Lib `scripts/lib/worktree-copy.sh`* – isoliert testbar, aber eine weitere ausgelieferte Datei
  samt `OWNERSHIP.md`-Zeile und Scaffold-Kopie in jedem Test-Wegwerf-Repo (Lesson
  nothra/tch-gastro-services#197). Die E2E-Tests von `start-work.sh` decken das Verhalten bereits ab;
  verworfen.
- *Validierung nur im Config-Gate* – eine Stelle weniger, aber `start-work.sh` liefe ungeschützt, wenn der
  Hook nicht installiert oder umgangen ist; verworfen.
- *Validierung doppelt (Gate in `yq`, Skript in Bash)* – zwei Regeln, die driften; verworfen zugunsten E24.
- *Pfad-Normalisierung + `realpath`-Prüfung „liegt im Worktree"* – erlaubt mehr Fälle, hängt aber an
  einem nicht überall vorhandenen Werkzeug und an Normalisierungsdetails (`.`, doppelte `/`); verworfen
  zugunsten E25.

**Konsequenzen:** geändert `scripts/start-work.sh`, `scripts/lib/gate-config.sh`,
`scripts/checks/config-validation-check.sh`, `factory.defaults.yml`, Tests in
`scripts/checks/tests/run-tests.sh`, Doku laut Spec (AK17). Keine neue Datei. Ein Projekt, das die
`.env.local`-Kopie behalten will, setzt `start_work.copy_files: [".env.local"]` (CHANGELOG); ohne den
Eintrag entfällt die Kopie nach dem Update still.

## Nachtrag 2026-11-20 · Runtime-Token des `fetch`-Jobs abschirmen (Spec #41, Q1–Q5)

Aus `/architecture` zu #41 (Security-Review zu #37); Status: Accepted (2026-11-20, umgesetzt in #41).
**Präzisiert** E17 (Job `fetch`) und **berichtigt** dort die Aussage „`sudo` bleibt auf einem Wegwerf-Runner
wirkungslos": Das gilt für `FACTORY_SYNC_TOKEN`, das auf diesem Runner nie existiert, nicht aber für das
Runtime-Token des Laufs. E18–E22 bleiben, soweit unten nicht verändert. Die Verhaltensentscheidungen stehen in
`docs/specs/spec-41-fetch-token-abschirmen.md`.

**Bedrohung:** Jeder Job trägt das Runtime-Token des Laufs (`ACTIONS_RUNTIME_TOKEN`). Es pusht nichts, schreibt aber
Caches im Scope des Standard-Branches `main`, und `pull_request`-Workflows lesen diese Caches. Release-Code in `fetch`
erreicht es auf zwei Wegen: (1) über `$GITHUB_ENV`/`$GITHUB_PATH` in die Umgebung des Folgeschritts
`actions/upload-artifact`, der das Token trägt; (2) über das passwortlose `sudo` des Runners direkt aus dem Speicher
des Prozesses `Runner.Worker` (öffentlich beschriebene Cache-Poisoning-Technik). Weg 2 braucht keinen Folgeschritt.
Betroffen sind Konsumenten mit Caches (`actions/cache`, `setup-*` mit `cache`), das Factory-Repo nutzt keine.
Nicht praktisch nachgestellt.

- **E28 · Isolationsgrenze: unprivilegierter Container.** Der gesamte Release-Code des Jobs `fetch` (Abholung mit
  `factory-sync.sh`, Commit, `git bundle create`) läuft in einem `docker run` auf dem Runner. Der Container hat einen
  eigenen PID-Namensraum (kein Blick auf `Runner.Worker`), keine Capabilities, kein `sudo`-Pfad zum Host und keine der
  Runner-Dateien. Das Token existiert weiter auf dem Runner, ist aber außerhalb der Grenze. Beide Wege sind damit
  geschlossen. Was offen bleibt, steht unten unter „Restrisiko".
- **E29 · Ort: neuer Modus `fetch-isolated` in `factory-update.sh`.** Aufruf
  `factory-update.sh fetch-isolated <version> <base_sha> <out_dir>`. Er läuft auf dem Host und führt nur Code aus `main`
  aus. Er prüft Docker (`docker info`), baut das Image (E30), startet den Container (E31) und prüft danach das
  Ausgabeverzeichnis (E32). Der Workflow ruft nur diesen Modus auf; die Logik bleibt im Skript (wie E20, Workflow nur
  Auslöser). Die Argumente für `docker run` stehen in **einem** Array an **einer** Stelle des Skripts, damit Tests sie
  vollständig prüfen können.
  Der bisherige Modus `fetch` bleibt der Einstieg **im** Container (und der Kurzform). Neu verweigert er mit
  `GITHUB_ACTIONS=true`, mit Verweis auf `fetch-isolated`. Docker reicht `GITHUB_ACTIONS` nicht in den Container
  durch, also läuft er dort; ein Workflow, der `fetch` wieder direkt auf dem Runner aufruft, wird rot.
- **E30 · Image: lokal gebaut aus gepinnter Basis, ohne Build-Kontext.** `docker build` mit einem Dockerfile aus einem
  Heredoc im Skript (`docker build -t <tag> -`, kein Kontext, keine neue Datei): `FROM debian:<stable>-slim@sha256:<digest>`
  und `apt-get install --no-install-recommends git jq curl ca-certificates`. Der Digest steht als Konstante im
  Skript (Trust-on-First-Use wie `YQ_SHA256`, ein Bump ändert eine Zeile). Der Build läuft **vor** jedem Release-Code
  und nur aus Code von `main`; in ihn fließt nichts aus dem Arbeitsbaum. `yq` kommt nicht aus dem Image, sondern als
  bereits verifizierte Host-Binary (`install-yq.sh`, statisch gelinkt) per Read-only-Mount. `sha256sum` liefert
  coreutils der Basis. Damit präzisiert E30 Spec-AK1.4: gepinnt ist die Basis, das gebaute Image ist ein lokales
  Wegwerf-Image dieses Laufs.
- **E31 · Container-Aufruf.** Fest:
  `docker run --rm --cap-drop ALL --security-opt no-new-privileges --user <uid>:<gid> -e HOME=/tmp`
  `-v <ROOT>:/src:ro -v <out_dir>:/out -v <yq>:/usr/local/bin/yq:ro <tag> bash -c '<kopieren, fetch>' _ <version> <base_sha>`.
  Im Container: `cp -a /src/. /tmp/work`, dann `bash /tmp/work/scripts/factory-update.sh fetch "$1" "$2" /out/update.bundle`.
  Version und Basis gehen als Positionsargumente hinein, nie in den `bash -c`-Text.
  Verboten (und getestet): `--privileged`, `--pid`/`--ipc`/`--uts`/`--userns=host`, `--network=host`, `--cap-add`,
  `--device`, `--env-file`, jedes `-e` außer `HOME`, jeder weitere Mount, insbesondere `/var/run/docker.sock`,
  `$RUNNER_TEMP` als Ganzes und die Runner-Dateien.
  *Benutzer (Q4):* UID/GID des Runners statt root. Die Kopie gehört damit dem laufenden Benutzer (kein
  „dubious ownership" bei `git`), die Ausgabe ist auf dem Host lesbar, und auch im Container gibt es kein root.
  *Netz (Q3):* Standard-Bridge. Die Abholung braucht das Netz (Release-Assets). Eine weitere Einschränkung ist offline
  nicht testbar und schützt das Token nicht zusätzlich; verworfen. **Ersetzt** durch den Nachtrag 2026-11-21 (#66,
  E35–E40): eigenes Netz, Host, Link-Local und WireServer gesperrt.
  *Arbeitsbaum:* Der Checkout ist nur lesend eingebunden. Release-Code kann deshalb weder `.git/config` noch Hooks
  des Workspace verändern, und der Post-Schritt von `actions/checkout` arbeitet auf dem unveränderten Baum.
- **E32 · Rückweg: genau eine reguläre Datei.** `fetch-isolated` legt `<out_dir>` selbst neu an (existiert es schon →
  Exit 1). Nach dem Container muss `<out_dir>` **genau einen** Eintrag `update.bundle` enthalten, und das muss eine
  reguläre Datei sein, kein Symlink, kein Verzeichnis. Sonst endet der Lauf mit Exit 1, ohne Artefakt (Spec F4). Der
  Host liest die Datei nicht und ruft kein `git` auf Container-Daten auf; das Bundle prüft weiter `publish` (E18).
  Harte Links aus `/out` auf Host-Dateien scheitern an der Mount-Grenze (EXDEV), und sichtbar ist dem Container
  ohnehin nur der Checkout.
  Workflow: Der Schritt `fetch-isolated … "$RUNNER_TEMP/fetch-out"` steht direkt nach `install-yq`. Danach folgt nur
  `actions/upload-artifact` mit `path: ${{ runner.temp }}/fetch-out/update.bundle`.
- **E33 · Fail-closed (Spec F1–F3).** Kein Docker oder `docker info` scheitert → Exit 1 mit Hinweis
  „`fetch` braucht Docker auf dem Runner (GitHub-gehostet vorhanden)". Build scheitert (Basis nicht ladbar, Digest
  falsch, `apt` scheitert) → Exit 1. Container-Exit ≠ 0 → Exit 1. Es gibt keinen Rückfall auf eine Ausführung ohne
  Container, weder per Schalter noch automatisch.
- **E34 · Tests (ergänzt E22).** (a) *Wiring* an der echten `factory-update.yml`: `fetch` ruft genau
  `factory-update.sh fetch-isolated "$VERSION" "$BASE_SHA" "$RUNNER_TEMP/fetch-out"` auf. Danach folgt nur der Upload,
  `path` zeigt auf `fetch-out/update.bundle`, und kein `run`-Schritt ruft `fetch` direkt auf. Der Anker
  `wf_ok_37` wird entsprechend ersetzt, alle übrigen Anker bleiben.
  (b) *Argumente* mit einem Fake-`docker` im `PATH`, der seine Argumente protokolliert: Pflicht-Optionen vorhanden,
  verbotene fehlen, genau drei Mounts (zwei `:ro`), kein `-e` außer `HOME`. Docker selbst wird nicht gebraucht.
  (c) *Rückweg:* Der Fake legt in `/out` nichts, einen Symlink, ein Verzeichnis, zwei Dateien bzw. eine reguläre
  Datei an → Exit 1, 1, 1, 1 bzw. 0. Dazu: `<out_dir>` existiert schon → Exit 1. Kein Docker bzw. Fake meldet
  Fehler bei `info`/`build`/`run` → Exit 1.
  (d) `fetch` mit `GITHUB_ACTIONS=true` → Exit 1.
  (e) *Mutationsbelege* je tragender Eigenschaft: Mutant des Skripts bzw. Workflows → derselbe Prüfer rot (Muster
  `mut_wf_37`/`mutant_37`).
  (f) *Funktions-Smoke in CI:* ein Job in `factory-ci.yml` (Linux, Docker vorhanden) baut das Image echt und startet
  es mit den echten Optionen aus E31 mit einem harmlosen Kommando (`git --version`, `jq --version`, `yq --version`,
  `curl --version`, `sha256sum --version`, Schreiben nach `/out`). Kein Angriffsversuch und kein Release. Er belegt
  nur, dass Image und Aufruf tragen. Hintergrund: Im Factory-Repo läuft `factory-update.yml` nie (kein Lock), sonst
  liefe der Container-Pfad erst beim Konsumenten zum ersten Mal.

**Alternativen:**
- *Nur dokumentieren* (Issue-Vorschlag 1/3): kein Aufwand, aber beide Wege bleiben offen; verworfen (Entscheidung
  Mensch, 2026-11-20).
- *Nur den Folgeschritt trennen:* schließt Weg 1, nicht Weg 2. Die Übergabe braucht ohnehin einen Schritt mit Token
  (Artefakt-Upload) auf demselben Runner. Verworfen.
- *Benutzerwechsel ohne `sudo`* (eigener Unix-Benutzer, E17 Alt. C ohne den `sudo`-Einwand): keine Image-Abhängigkeit,
  Host-Werkzeuge direkt nutzbar. Aber: gleiche Sicht auf das Dateisystem des Runners (Lesbarkeit von Runner-Dateien und
  `/proc` hängt an Rechten, die die Factory nicht kontrolliert und offline nicht belegen kann). Für `$GITHUB_ENV`
  müsste man sich auf Dateirechte verlassen. Verworfen zugunsten der klareren Grenze.
- *Fertiges Fremd-Image* (z. B. mit git/jq/curl vorinstalliert): spart den Build, bringt aber einen weiteren
  Herausgeber in die Lieferkette. Ein `apt`-Install unter `--cap-drop ALL` zur Laufzeit ist unzuverlässig (Rechte-
  wechsel von `apt`/`dpkg`). Verworfen zugunsten E30.
- *Eigene `Dockerfile` im Repo:* reviewbar, aber eine weitere ausgelieferte Datei samt `OWNERSHIP.md`-Zeile, und als
  Build-Kontext käme der Arbeitsbaum ins Spiel. Verworfen zugunsten des Heredocs ohne Kontext.
- *Abholung außerhalb des Runners* (eigene VM, externer Dienst): neue Infrastruktur je Konsument; außer Scope.

**Restrisiko (ehrlich, Q5):**
1. *Container-Ausbruch:* Der Container teilt den Kernel des Runners. Ein Kernel- oder Docker-Fehler, der ohne
   Capabilities einen Ausbruch erlaubt, öffnet Weg 2 wieder. Das ist deutlich schwerer als passwortloses `sudo`, aber
   keine absolute Grenze.
2. *Netz:* Der Container hat Netz (Bridge). Er kann Inhalte des Checkouts hinaussenden (Restrisiko 2 aus E17–E22,
   unverändert) und Dienste erreichen, die vom Runner-Netz aus erreichbar sind. Das Runtime-Token liegt dort nicht.
   Präzisiert im Nachtrag 2026-11-21 (#66): Host, Link-Local und WireServer sind gesperrt, übrig bleiben Internet,
   DNS am WireServer und private Netze.
3. *Lieferkette des Images:* Basis per Digest (TOFU), Pakete aus den signierten Debian-Quellen, nicht einzeln gepinnt.
4. *Bösartiges Release, das der Mensch übersieht:* unverändert (Restrisiko 1 aus E17–E22).

**Konsequenzen:** geändert `scripts/factory-update.sh` (Modus `fetch-isolated`, Sperre für `fetch` in CI),
`.github/workflows/factory-update.yml` (Job `fetch`), `.github/workflows/factory-ci.yml` (Smoke-Job E34 f),
`docs/factory/OPERATING.md` §0.3 („Aufbau des Workflows": Container, Docker-Voraussetzung, Restrisiko für Caches),
E17 dieses ADR (Verweis bei der `sudo`-Aussage), Tests in `scripts/checks/tests/factory-lock-37a/37b-tests.sh` bzw.
einer neuen Gruppe `factory-lock-41-tests.sh` (dann mit `OWNERSHIP.md`-Zeile und Eintrag in `run-tests.sh`).
Konsumenten brauchen nichts einzurichten (GitHub-gehostete Runner haben Docker). Selbst gehostete Runner ohne Docker
werden in `fetch` rot; das gehört in die Release-Notes.

## Nachtrag 2026-11-21 · Netz des Fetch-Containers abschotten (Spec #66, Q1–Q5)

Aus `/architecture` zu #66 (Hinweis „Netz" im Security-Review zu #41, `tasks/security-41.md`); Status: Accepted (2026-11-21, Entscheidung Mensch; Umsetzung in #66) für E35–E41 (**E41** aus `/implement`
nach `/review` Runde 1, am 2026-11-21 vom Menschen angenommen).
**Ersetzt** E31 *Netz (Q3)* („Standard-Bridge, keine weitere Einschränkung") und **präzisiert** Restrisiko 2 des
Nachtrags zu #41. E28–E34 gelten sonst unverändert. Die Verhaltensentscheidungen stehen in
`docs/specs/spec-66-fetch-container-netz-abschotten.md`.

**Bedrohung:** Im Standard-Bridge-Netz erreicht feindlicher Release-Code im Container (1) den Host selbst über das
Bridge-Gateway und jede andere Host-Adresse, also alle Dienste, die auf dem Runner lauschen, (2) die Link-Local-Dienste
der Cloud (Azure IMDS `169.254.169.254`) und (3) den Azure-WireServer `168.63.129.16`. Die Azure-Regel, die den
WireServer nur für root freigibt, greift für weitergeleiteten Container-Verkehr vermutlich nicht. Ein Weg zum
Runtime-Token ist darüber nicht bekannt; die Dienste sind aber unnötige Angriffsfläche. Die Abholung braucht nur DNS
und HTTPS ins öffentliche Internet.

**Zwei Befunde, die den Mechanismus bestimmen:**
- *Verkehr zum Host ist kein Forwarding.* Pakete vom Container an das Gateway oder eine andere Host-Adresse laufen durch
  die Kette `INPUT` des Hosts, nicht durch `FORWARD`. Die von Docker vorgesehene Kette `DOCKER-USER` (in `FORWARD`)
  fängt sie nicht. Die Sperre des Hosts braucht deshalb eine eigene Regel in `INPUT`.
- *DNS läuft auf Azure über `168.63.129.16`.* Der Host fragt über `systemd-resolved` den Azure-Resolver; Dockers
  Resolver im Container leitet Anfragen an diesen Upstream weiter. Eine pauschale Sperre von `168.63.129.16` bräche die
  Namensauflösung. Freigegeben bleibt deshalb nur Port 53 (UDP und TCP) auf dieser Adresse, alles andere dort ist
  gesperrt (Q3). Annahme, belegt durch die Smoke-Probe (E40), nicht offline.

- **E35 · Eigenes Netz mit festem Bridge-Namen (Q1, Q2).** Vor dem Container legt `factory-update.sh` ein eigenes
  Docker-Netz an: `docker network create --driver bridge -o com.docker.network.bridge.name=factory-fetch0
  factory-fetch` (ohne `--ipv6`, ohne `--internal`). Der Container startet mit `--network factory-fetch`. Die
  Host-Schnittstelle `factory-fetch0` gehört damit **nur** dem Fetch-Container; alle Regeln aus E36 hängen an ihr
  (`-i factory-fetch0`) und lassen andere Container und Dienste des Runners unberührt. Name von Netz und Schnittstelle
  sind Konstanten im Skript (wie `FETCH_IMAGE`).
- **E36 · Regeln auf dem Host, gesetzt mit Code von `main`.** Per `sudo -n iptables` (nicht-interaktiv: fehlt
  passwortloses `sudo`, scheitert der Aufruf statt zu warten), in dieser Reihenfolge an den Anfang der Ketten:
  - `INPUT -i factory-fetch0 -j REJECT` — der Host ist für den Container ganz gesperrt, über das Gateway und über jede
    andere Host-Adresse, jeder Port, TCP und UDP.
  - `DOCKER-USER -i factory-fetch0 -d 168.63.129.16/32 -p udp --dport 53 -j RETURN`, dasselbe für `tcp`, danach
    `DOCKER-USER -i factory-fetch0 -d 168.63.129.16/32 -j REJECT`.
  - `DOCKER-USER -i factory-fetch0 -d 169.254.0.0/16 -j REJECT`.
  Die Regeln stehen als **ein** Array an **einer** Stelle des Skripts (wie die Optionen von `docker run`, E29), damit
  Tests sie vollständig prüfen können. Nach dem Setzen prüft das Skript jede Regel mit `iptables -C`; erst dann startet
  der Container. Release-Code kann sie nicht aufheben: Sie liegen im Netz-Namensraum des Hosts, und der Container hat
  weder `CAP_NET_ADMIN` noch einen Weg zu `sudo` (E28, Spec AK1.5).
- **E37 · IPv6 im Container aus (Q4).** Das Netz aus E35 hat kein IPv6. Zusätzlich startet der Container mit
  `--sysctl net.ipv6.conf.all.disable_ipv6=1`; damit hat er auch keine Link-Local-Adresse (`fe80::/10`) und kann keine
  erreichen. Eine `ip6tables`-Regel ist damit nicht nötig. Die Option ist offline prüfbar, die Wirkung belegt die
  Smoke-Probe (E40).
- **E38 · Lebenszyklus: idempotent anlegen, sicher abräumen (Q2, Spec F4).** Vor dem Anlegen entfernt das Skript
  Reste eines früheren Laufs: jede Regel aus E36 per `iptables -D`, solange `-C` sie findet, und das Netz
  `factory-fetch`, falls vorhanden. Nach dem Container (Erfolg oder Fehler, per `trap` auf `EXIT`) entfernt es Regeln
  und Netz wieder. Fehler beim Abräumen sind nur eine Warnung; sie ändern das Ergebnis nicht (der Container ist dann
  schon beendet, `--rm`). Auf Wegwerf-Runnern ist das Abräumen Hygiene, auf langlebigen selbst gehosteten Runnern
  verhindert es, dass sich Regeln stapeln.
- **E39 · Fail-closed (Spec AK3, F1, F2).** Scheitert `docker network create`, ein `iptables`-Aufruf oder eine
  Prüfung mit `-C`, oder fehlt die Kette `DOCKER-USER`, endet `fetch-isolated` bzw. `fetch-smoke` mit Exit 1 und dem
  Hinweis „fetch braucht passwortloses sudo und iptables auf dem Runner (GitHub-gehostet vorhanden) – kein Container
  ohne Netz-Sperre". Es gibt keinen Rückfall auf das Standard-Bridge-Netz, weder per Schalter noch automatisch. Die
  Reihenfolge in beiden Modi ist fest (Hilfsschritte wie Ausgabe-/Arbeitsverzeichnis und der Lauscher der Smoke-Probe
  ausgenommen): `require_docker` → Lock (E41) → Netz und Regeln (E35, E36) → Image bauen → Container. Der
  Gateway-Wert wird nicht gebraucht (E36 sperrt die Schnittstelle, nicht eine Adresse); Spec F2 entfällt damit als
  eigener Fall.
- **E40 · Tests (ergänzt E34).**
  (a) *Offline* mit Fake-`docker`, Fake-`sudo` und Fake-`iptables` im `PATH`, die ihre Argumente protokollieren:
  vollständiger Regelsatz aus E36 inkl. Reihenfolge der DNS-Ausnahme vor der Sperre von `168.63.129.16`; Netz mit
  festem Bridge-Namen; `docker run` mit `--network factory-fetch` und `--sysctl net.ipv6.conf.all.disable_ipv6=1`;
  Regeln und Netz **vor** `docker run`, beide Modi; jeder Fehler eines Fakes (`network create`, `iptables -I`,
  `iptables -C`) → Exit 1 ohne `docker run`; Abräumen nach Erfolg und nach Fehler.
  Der Verbots-Prüfer aus E34 (b) erlaubt `--network` nur noch mit dem Wert `factory-fetch` (`host`, `bridge`,
  `container:…`, `none` bleiben verboten bzw. abweichend); der exakte Vergleich des Aufrufs wird entsprechend
  erweitert, nicht gelockert.
  (b) *Mutationsbelege* je tragender Eigenschaft: ein Ziel fehlt, DNS-Ausnahme nach der Sperre, `INPUT`-Regel fehlt,
  Regeln nach dem Container-Start, ein Modus ohne `--network factory-fetch`, `--sysctl` fehlt, Fehler beim Setzen
  ignoriert, `sudo` ohne `-n`.
  (c) *Smoke-Probe in CI* (erweitert E34 f, Job `fetch-container-smoke`, Spec AK4.3): Der Host startet vor dem Container
  einen Lauscher auf dem Gateway von `factory-fetch` (`python3 -m http.server --bind <gateway>`), prüft als
  Gegenprobe, dass der Host ihn erreicht, und reicht die Gateway-Adresse als Positionsargument in den Container. Im
  Container scheitern dann: HTTP zum Lauscher, HTTP zu `169.254.169.254` und zu `168.63.129.16:80`. Es gelingen:
  Namensauflösung und HTTPS zu `github.com` (mit `curl --retry`, gegen kurze Aussetzer, Q5). `/proc/net/if_inet6`
  enthält keine Adresse außer gegebenenfalls `lo` (E37). Jede Abweichung → Exit 1. Kein Angriffsversuch, kein
  Release-Code. „Scheitern" heißt *abgewiesen*: `curl` endet mit Exit 7 (die `REJECT`-Regeln antworten mit ICMP
  port-unreachable); ein Timeout (Exit 28) ist rot, weil er die Regel nicht belegt (Ergänzung aus `/review` Runde 1).
  Grenze: `curl` meldet jeden gescheiterten `connect()` mit 7, auch eine fehlende Route (ENETUNREACH/EHOSTUNREACH). Die
  Probe belegt die Regeln deshalb nur auf einem Runner, auf dem die Ziele ohne Regel antworten – auf `ubuntu-latest`
  (Azure) tun IMDS und WireServer das; dort wäre eine fehlende Regel rot. Eine Prüfung des stderr-Textes („Connection
  refused") ist verworfen: neuere `curl`-Versionen melden dort teils nur „Couldn't connect to server" (`/review` Runde 2).
- **E41 · Ein fetch-Lauf je Docker-Host (ergänzt E38, E39; aus `/review` Runde 1, in `/implement` entschieden; Status
  Accepted, 2026-11-21, Entscheidung Mensch).** Netz, Bridge und Regeln tragen feste Namen; `iptables -C`/`-D` kann
  nicht unterscheiden, wessen Regel es ist. Zwei Läufe an
  einem Docker-Daemon (selbst gehostete Runner mit mehreren Instanzen; die `concurrency`-Gruppe greift nur je Repo)
  entfernten sich sonst gegenseitig die Sperre – stilles Fail-open. Deshalb hält `fetch-isolated` bzw. `fetch-smoke`
  vor dem Abräumen der Reste einen host-weiten Lock (`flock -w 900` auf `/tmp/factory-fetch.lock`, gehalten bis zum
  Prozessende, also über Container und Abräumen). Erst mit dem Lock gilt das Netz als „eigenes" und wird im EXIT-Trap
  abgeräumt. Bekommt der Lauf den Lock nicht (anderer Lauf länger als 900 s, `flock` fehlt, Datei nicht öffenbar),
  endet er mit Exit 1, ohne Netz oder Regeln anzufassen. Voraussetzung: alle Runner-Instanzen eines Hosts öffnen
  dieselbe Datei (gleiches `/tmp`, Schreibrecht für jede Instanz, `flock` vorhanden). Wo das nicht gilt, bleibt die
  Lücke (Restrisiko 6). Auf GitHub-gehosteten Runnern (ein Job je VM) ist der Lock nie belegt.

**Alternativen:**
- *Keine Sperre* (E31 Q3 bisher): kein Aufwand, aber Host-Dienste, IMDS und WireServer bleiben erreichbar; verworfen
  (Entscheidung Mensch, 2026-11-21, Spec #66).
- *Regeln auf `docker0` statt eigenem Netz:* kein `network create`, aber die Regeln träfen jeden Container auf dem
  Runner, auch fremde auf langlebigen Runnern, und die Schnittstelle gehört nicht der Factory. Verworfen zugunsten E35.
- *Nur `DOCKER-USER`* (Vorschlag im Security-Review zu #41): einfacher, sperrt aber den Host nicht (Befund oben,
  `INPUT`). Verworfen.
- *Container ohne Netz (`--network none`), Abholung auf dem Host mit Code von `main`:* schlösse auch den Datenabfluss
  (Restrisiko 2). Aber `factory-sync.sh` holt heute selbst ab und startet sich in der neuen Fassung neu (E4); der
  Umbau ist groß und außerhalb der Spec. Verworfen (Entscheidung Mensch, 2026-11-21); möglicher späterer Schritt.
- *Proxy mit Allowlist* (`--internal`-Netz, Ausgang nur über einen Proxy für GitHub-Hosts): neue Komponente mit
  eigenem Image und eigener Lieferkette; die Spec verlangt keine Allowlist. Verworfen.
- *Regeln im Container:* brauchen `CAP_NET_ADMIN`, und Release-Code könnte sie aufheben. Verworfen.
- *Pauschale Sperre von `168.63.129.16`:* bräche DNS auf Azure (Befund oben). Verworfen zugunsten der Port-53-Ausnahme.
- *Namen je Lauf statt Lock (zu E41):* Netz und Bridge je Lauf eindeutig benannt, Regeln mit `-m comment` dem Lauf
  zugeordnet; parallele Läufe kämen sich nicht in die Quere, auch bei getrenntem `/tmp` (Restrisiko 6). Verworfen: Ein
  Bridge-Name hat höchstens 15 Zeichen (`factory-fetch0` belegt 14), ein Lauf-Kennzeichen passt kaum hinein; Reste
  abgebrochener Läufe tragen fremde Namen, ihr Abräumen (E38) müsste fremde Läufe von toten unterscheiden; Regeln mit
  Kommentar ändern den festen Regelsatz aus E36, und die Offline-Tests (Fakes, Mutanten) wüchsen deutlich. Der Lock deckt
  den bekannten Fall (mehrere Instanzen auf einem Host) mit einer Zeile ab; möglicher späterer Schritt, falls Restrisiko 6
  real wird.

**Restrisiko (präzisiert Restrisiko 2 des Nachtrags zu #41):**
1. *Datenabfluss:* Der Container erreicht das öffentliche Internet und kann Inhalte des Checkouts hinaussenden
   (unverändert, Restrisiko 2 aus E17–E22).
2. *DNS am WireServer:* Port 53 auf `168.63.129.16` bleibt offen. Ein Fehler im Azure-Resolver wäre erreichbar; ein Weg
   zum Token ist darüber nicht bekannt.
3. *Private Netze:* RFC1918-Ziele außerhalb des Hosts bleiben erreichbar (Spec, bewusst nicht gesperrt). Auf
   GitHub-gehosteten Runnern liegt dort nach heutigem Stand nichts Relevantes; auf selbst gehosteten Runnern kann das
   anders sein.
4. *Annahmen über den Runner:* Backend von `iptables` (nft/legacy) wie von Docker genutzt, Kette `DOCKER-USER`
   vorhanden, DNS-Upstream `168.63.129.16`. Belegt nur durch die Smoke-Probe im Factory-CI; ändert GitHub das Image,
   wird zuerst dieser Job rot. Auf selbst gehosteten Runnern sperrt die `INPUT`-Regel auch einen DNS-Upstream auf einer
   Host-Adresse (z. B. lokaler Resolver) – `fetch` scheitert dann an der Namensauflösung (fail-closed).
5. *Abbruch und verwaiste Container:* Wird das Skript per Signal beendet, räumt der EXIT-Trap Regeln und Netz ab, während
   der Container noch laufen kann (`--rm` greift erst an seinem Ende); stirbt es ohne Trap (SIGKILL), bleibt er ebenso
   verwaist, und die Regeln bleiben zunächst stehen. Beides räumt das Skript selbst ab (Security-Review #66, W1): Beim
   Abbau und beim Abräumen der Reste entfernt es **zuerst alle Container am Netz** (`docker ps -aq --filter
   network=factory-fetch`, `docker rm -f`) und erst danach Regeln und Netz – sonst liefe der Container ungesperrt weiter.
   Gelingt das Entfernen nicht, bleiben die Regeln stehen (fail-safe) und der Lauf endet rot bzw. warnt. Die Sperre
   gilt für einen noch laufenden Container nur bis zum nächsten `fetch`-Lauf auf diesem Host, der ihn beendet; ohne
   Folgelauf (Job ohne `timeout-minutes`, Abbruch nach 360 min) wirkt sie bis dahin weiter.
6. *Gemeinsamer Docker-Daemon, getrenntes `/tmp`:* Der Lock (E41) serialisiert je Dateisystem von `/tmp`, nicht je
   Docker-Daemon. Laufen Runner-Instanzen in eigenen Containern mit gemountetem Docker-Socket (je eigenes `/tmp`), greift
   er nicht: Zwei Läufe können sich dann gegenseitig die Sperre entfernen (stilles Fail-open wie vor E41). Das Skript
   erkennt diesen Aufbau nicht und ist dort nicht fail-closed. Abhilfe beim Betreiber: `/tmp/factory-fetch.lock` aus einem
   gemeinsamen Verzeichnis in alle Instanzen einbinden oder `fetch` je Daemon nur auf einer Instanz laufen lassen.
   GitHub-gehostete Runner betrifft es nicht.

**Konsequenzen:** geändert `scripts/factory-update.sh` (Netz, Regeln, Lebenszyklus, Lock, `docker run`-Optionen,
Smoke-Probe), `.github/workflows/factory-ci.yml` (Kommentar im Smoke-Job), Tests in der neuen Gruppe
`scripts/checks/tests/factory-lock-66-tests.sh` (per Glob in `run-tests.sh`, von `scripts/checks/tests/**` in
`OWNERSHIP.md` gedeckt) mit gemeinsamen Fakes in `lib/factory-lock-fixtures.sh`, `docs/factory/OPERATING.md` §0.3
(Voraussetzungen passwortloses `sudo`, `iptables` und `flock`, Restrisiko), Verweise in E31 und im Restrisiko des
Nachtrags zu #41, `tasks/security-41.md` (Hinweis „Netz" → #66). Konsumenten auf GitHub-gehosteten Runnern brauchen
nichts einzurichten. Selbst gehostete Runner ohne passwortloses `sudo`, `iptables` oder `flock` werden in `fetch` rot; das
gehört in die Release-Notes.

---

## Nachtrag 2026-12-05 · Schnitt von T2b und Fund-Ablage im Factory-Repo (Spec #91, Q1–Q4)

Aus `/requirements` und `/architecture` zu #91; Status: Accepted (2026-12-05, Q1–Q3 und Q5 vom Menschen entschieden,
E42–E50 mit der Freigabe von Phase 2 angenommen; E46 nach `/review` W1 präzisiert). **Präzisiert** D7; D7 gilt sonst unverändert. Die
Verhaltensentscheidungen stehen in `docs/specs/spec-91-factory-funde-ins-factory-repo.md`.

**Schnitt von T2b (wie T2a, Entscheidung Mensch 2026-12-04).** Seit der Erst-Einbindung sind alle Dateien, die T2b
ändert, im Ursprungs-Projekt gesperrt. T2b läuft deshalb als drei Tasks: **T2b-1 Fund-Ablage** (#91, AK2.9–AK2.13b,
F8), **T2b-2 Neuprojekt** (#92, AK2.7a–d), danach **ein** Release mit beiden, danach **T2b-3 Einbindung** im
Ursprungs-Projekt (nothra/tch-gastro-services#441: Update-PR, Token-Recht, Ende-zu-Ende-Nachweis, Projekttexte).

- **E42 · Konsument oder Eigenbetrieb.** Ein Repo ist **Konsument**, wenn im Repo-Wurzelverzeichnis `factory.lock`
  liegt (dieselbe Quelle wie die Ownership nach ADR-064); sonst **Eigenbetrieb**. Offline entscheidbar, kein
  Slug-Vergleich über das Netz. Ein Projekt ohne Lock (vor der Einbindung) verhält sich damit wie bisher.
- **E43 · Ablage-Tabelle, eine Stelle.** Die Zuordnungsregel (AK2.12) und die Ablage je Fall stehen allein in
  `docs/factory/guidelines/git-workflow.md`, neuer Abschnitt „Fund-Ablage: Factory oder Projekt" direkt nach der
  Schwelle (ADR-043). Die fünf Skills verweisen auf den Abschnitt und wiederholen keine Ziele:

  | Fund | Konsument, Seite `factory` | Eigenbetrieb, Seite `factory` | Seite `project` |
  |---|---|---|---|
  | oberhalb der Schwelle | `create_factory_issue` | `create_issue_idempotent` | `create_issue_idempotent` |
  | Kleinfund | `create_factory_issue` + `kleinfund` | `docs/factory/kleinfunde.md` | `docs/project/kleinfunde.md` |
  | Lesson (`/codify`) | `create_factory_issue` + `lesson-vorschlag` | `docs/factory/lessons/` | `docs/project/lessons/` |

  Der Eigenbetrieb behält seine Datei-Wege (Q1); der Bestand von `kleinfunde.md` wird nicht migriert.
  Ergänzt im Nachtrag 2026-12-27 (E76).
- **E44 · `create_factory_issue` delegiert.** Signatur und Kontrakt wie `create_issue`. Ablauf: (1) Inhaltsprüfung
  (E46) auf Titel und Body (Herkunftsfelder je Feld, E45), (2) Eigenbetrieb → unverändert `create_issue_idempotent` im eigenen Repo,
  (3) Konsument → Ziel aus `upstream.repo` (`fl_upstream_repo`, Default `nothra/dev-factory` aus
  `factory.defaults.yml`; ungültiger Slug → F8), Herkunftsblock voranstellen, dann `create_issue_idempotent` mit
  `FACTORY_REPO=<upstream>` nur für diesen Aufruf. Idempotenz (ADR-069), Label-Degradation und `factory::`-Guard
  kommen damit aus dem vorhandenen Code, nicht aus einer Kopie. Immer idempotent: alle Aufrufer sind autonome Skills.
- **E45 · Herkunftsblock.** Erste Zeilen des Bodys, danach eine Trennlinie:
  `Herkunft: <projekt-slug> · Task <id> · <pr-url>`. Quellen in dieser Reihenfolge, jede fail-open auf `unbekannt`:
  Projekt-Slug aus `REPO`, sonst aus `git remote get-url origin` (GitHub-HTTPS/SSH geparst); Task-ID aus
  `FACTORY_TASK_ID`, sonst aus dem Branch-Namen `<typ>/<id>-…`; PR-Link aus `gh pr view --json url` für den
  aktuellen Branch. Kein Wert bricht die Anlage ab – auch nicht die Inhaltsprüfung (E46): sie prüft jedes Feld einzeln,
  ein abgelehntes Feld steht als `unbekannt` im Block, stderr nennt Feld und Kategorie (aus `/review` Runde 1: der
  Skill kann ein Herkunftsfeld nicht umformulieren, ein Exit 3 ließe den Fund verloren gehen). Ergänzt im Nachtrag
  2026-12-27 (E75).
- **E46 · Inhaltsprüfung, eine Heuristik-Quelle.** Neue sourcebare Bibliothek `scripts/lib/content-guard.sh`
  (Seite `factory`): Konstante mit dem Credential-Muster (heute in `pre-commit.sh` Check 4) und Funktion
  `content_guard_check <text>` mit drei Kategorien `credential`, `email`, `env-wert`. `pre-commit.sh` bezieht sein
  Muster aus dieser Konstante (präfixiert mit `^\+.*` für Diff-Zeilen), damit Seam und Gate nicht auseinanderlaufen.
  E-Mail: `[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}`. Env-Wert: Werte ≥ 8 Zeichen aus `KEY=VALUE`-Zeilen von
  `.env` und `.env.*` (ohne die Platzhalter `.env.example`, `.env.sample`, `.env.template`, `.env.dist`) im
  Repo-Wurzelverzeichnis, **nur für Schlüssel mit Secret-Namen** (`CONTENT_GUARD_SECRET_KEY_RE`: enthält `TOKEN`,
  `SECRET`, `PASS`, `KEY`, `AUTH`, `CREDENTIAL`, `PRIVATE`, `DSN` oder endet auf `_URL`, Großschreibung egal; Q5 –
  ohne Filter blockierten `NODE_ENV=development` oder `DB_HOST=localhost` jeden Fund) – auch `export KEY = VALUE`; Wert
  in Anführungszeichen bis zum schließenden Zeichen, sonst ohne ` #`-Kommentar und Leerraum am Ende (`#` direkt nach
  `=` gehört zum Wert) –, Vergleich per
  `grep -F` mit dem Wert aus einer Datei bzw. Prozess-Substitution, **nie** als Argument in der Prozessliste und nie
  ausgegeben. Meldungen nennen nur die Kategorie. Präzisiert im Nachtrag 2026-12-07 (#104, E60–E66): präzise
  Token-Formate, Seam-Regel für unquotierte Zuweisungen, Env-Abgleich mit dem Haupt-Worktree.
- **E47 · Exit-Codes.** `0` angelegt oder vorhandenes Issue (Nummer auf stdout) **oder** F8 gesichert (stdout leer);
  `1` nichts angelegt und nichts gesichert (Konsument: F8b, Fund vollständig auf stderr; Eigenbetrieb: Anlage
  gescheitert wie bei `create_issue_idempotent`); `3` Inhaltsprüfung lehnt Titel oder Body ab oder ist nicht
  ausführbar (Q3, nichts gesendet, nichts geschrieben; Herkunftsfelder siehe E45). Ablehnung schlägt F8 (FS91.4): Prüfung läuft vor jedem Netz- und Dateizugriff.
- **E48 · Fallback F8 in die Task-Datei.** Task-Datei = `tasks/task-<id>-*.md` im Repo-Wurzelverzeichnis zur Task-ID
  aus E45 (genau eine Datei, sonst F8b). Abschnitt `## Factory-Funde (nicht übertragen)` am Dateiende anlegen, falls
  er fehlt; Eintrag `### <titel>` mit Datum, Labels, Ziel-Repo und Body (inkl. Herkunftsblock) als eingerückter
  Codeblock, damit Fund-Inhalt kein Markdown-Gerüst und keine Checkbox erzeugt (das Checkbox-Gate bliebe sonst rot).
  Gleicher Titel schon vorhanden → kein zweiter Eintrag. Schreiben per `printf '%s'`, nie `echo -e`/`eval` (FS91.2).
- **E49 · Labels des Factory-Repos.** `kleinfund` und `lesson-vorschlag` sind **Eingangs-Labels des Factory-Repos**,
  keine Aspekte der Konsumenten: sie stehen nicht in `labels.aspects`, sondern als feste Literale in der
  Ablage-Tabelle (E43) und werden als Aspekt-CSV an `create_factory_issue` übergeben; Art-Label wählt der Skill wie
  bisher. `git-workflow.md` → „GitHub-Labels" beschreibt sie in einem eigenen Absatz. Angelegt einmalig per
  `gh label create` in Phase 2 (Q2); fehlen sie, greift die Label-Degradation.
- **E50 · Tests offline.** Neue Fälle in der ausgelieferten Suite mit `gh`-Stub auf `PATH` (protokolliert Argumente,
  simuliert Erfolg/Fehler) und Temp-Repo mit bzw. ohne `factory.lock`; ein Drift-Fall prüft, dass alle fünf Skills
  den Abschnitt aus E43 verweisen und die alte Zwei-Dateien-Formulierung nirgends mehr steht; ein Fall prüft, dass
  `pre-commit.sh` das Muster aus `content-guard.sh` nutzt.

**Alternativen (verworfen):**
- *Eigenbetrieb über Slug-Vergleich `upstream.repo` = eigenes Repo* – braucht Netz oder Remote-Parsing, scheitert bei
  Forks und Spiegeln; `factory.lock` ist die vorhandene, offline prüfbare Grenze (E42).
- *Eigene Kopie von Idempotenz und Label-Degradation in `create_factory_issue`* – zweite Implementierung desselben
  Kontrakts, Drift-Risiko; Delegation mit gesetztem `FACTORY_REPO` reicht (E44).
- *Heuristik in `create-issue.sh` duplizieren* – genau der Drift, den AK2.13a ausschließt (E46).
- *Ablehnung wie F8 behandeln (Exit 0 + Task-Datei)* – schriebe den sensiblen Inhalt in eine committete Datei (Q3).
- *`kleinfund`/`lesson-vorschlag` in `labels.aspects`* – Konsumenten bekämen Labels zugeschrieben, die nur im
  Factory-Repo existieren (E49).

**Konsequenzen:** neue Datei `scripts/lib/content-guard.sh` (Zeile in `OWNERSHIP.md`, Seite `factory`); Änderungen
an `create-issue.sh`, `pre-commit.sh`, `git-workflow.md` (Abschnitt E43, Labels E49, Anlage-Weg), den Skills
`/review`, `/security-review`, `/codify`, `/test`, `/refactor` und der Suite. Konsumenten brauchen für die echte
Anlage aus CI/Stage 3 `issues:write` auf das Factory-Repo im Sync-Token (nothra/tch-gastro-services#441, AK441.2);
ohne das Recht greift F8. Lokal genügt die `gh`-Anmeldung des Entwicklers.

---

## Nachtrag 2026-12-05 · Neuprojekt per `--init` (Spec #92)

Aus `/requirements` und `/architecture` zu #92; Status: Accepted (2026-12-05, Q1–Q4 der Spec vom Menschen entschieden,
umgesetzt in #92; **E59** aus `/implement`, vom Offline-Nachweis AK2.7b gefunden). **Präzisiert** D10; D10 gilt sonst unverändert. Die
Verhaltensentscheidungen stehen in `docs/specs/spec-92-neuprojekt-factory-sync-init.md`.

- **E51 · Aufruf und Ziel.** `bash <kopie>/scripts/factory-sync.sh --init <version>` im Ziel-Repo-Wurzelverzeichnis.
  Ziel = aktuelles Arbeitsverzeichnis (nicht `FACTORY_DIR`, nicht die Projektwurzel des Skripts); es muss ein
  Git-Repo-Wurzelverzeichnis sein (`.git` direkt darin) und darf nicht die aufrufende Kopie selbst sein (Vergleich der
  physischen Pfade, `pwd -P`). `--init` schließt `--adopt`, `--compose` und `--check` aus und verlangt genau eine
  Version der Form `vX.Y.Z` – geprüft vor jedem Netzzugriff wie im Abhol-Modus.
- **E52 · „Leer" heißt nur `.git`.** Das Ziel-Repo-Wurzelverzeichnis enthält außer `.git` keinen Eintrag (auch keine
  Punkt-Datei, kein leeres Verzeichnis, keinen Symlink); geprüft per Verzeichnis-Listing, nicht per `git status` –
  ignorierte Dateien zählen mit. Ein vorhandenes `factory.lock` wird gesondert benannt („trägt schon eine
  Factory-Version"). Jede Verletzung → Exit 1 mit Liste der Einträge, nichts geschrieben (Mensch, Q2: kein
  Überschreiben fremder Arbeit; ein GitHub-Repo mit README/LICENSE ist nicht leer).
- **E53 · Vorlagen aus der aufrufenden Kopie.** `templates/` bleibt Seite `project` des Factory-Repos und steht nicht
  im Manifest; `--init` liest die Vorlagen aus `templates/` **der aufrufenden Kopie**, nicht aus dem Tag-Klon (Mensch,
  Q1). Begründung: Vorlagen sind ein einmaliger Startpunkt, den das Projekt danach selbst besitzt; die aufrufende Kopie
  ist laut `NEW-PROJECT.md` (seit #99 `INSTALL.md`) ein Klon desselben Tags, das Vertrauen ist dasselbe wie in das ausgeführte Skript; und der
  echte Nachweis (AK2.7c) ist so schon vor dem nächsten Release gegen eine vorhandene Version möglich. Vorlagen-Pfad
  unter `templates/` = Zielpfad im Ziel-Repo. Prüfung vor dem Schreiben: jeder Zielpfad steht in
  `customization-points.txt` und nicht im Manifest (sonst Exit 1, FS92.3).
- **E54 · Quell-Repo aus der aufrufenden Kopie.** Das Ziel-Repo hat noch keine Config; `--init` ermittelt
  `upstream.repo` deshalb mit `FACTORY_DIR` = aufrufende Kopie (dieselbe Funktion `fl_upstream_repo`, dieselbe
  Slug-Prüfung). Forks setzen den Wert in ihrer Config und bootstrappen so von sich selbst. Spätere Abholungen im
  Ziel-Repo lesen die dann vorhandene eigene Config.
- **E55 · Ablauf = Abhol-Modus + Vorlagen.** `--init` nutzt dieselben Phasen wie `<version>` (Manifest holen und
  prüfen, Tag klonen und Hashes prüfen, Zusammensetzen im Temp-Baum, Übernahme mit Sicherung und Rückbau per `trap`,
  zuletzt `factory.lock`). Unterschiede: die Projekt-Fragmente (`.claude/settings.project.json`, `.gitignore.project`)
  kommen für das Zusammensetzen aus den Vorlagen statt aus dem Ziel-Repo; die Vorlagen werden in Phase 2 vor dem Lock
  mitgeschrieben. Keine zweite Implementierung der Phasen – `--init` ist eine Variante von `run_pull`, nicht ein
  eigenes Skript.
- **E56 · Hooks zuletzt, Fehlschlag sichtbar.** Nach dem Lock ruft `--init` `scripts/install-hooks.sh` **des
  Ziel-Repos** (gerade übernommen, also die Version) auf. Scheitert er fail-closed, bleiben die Dateien (kein Rückbau –
  das Repo ist vollständig, nur ohne Hooks), Exit ≠ 0 und das Banner „Bootstrap unvollständig – keine Git-Hooks" mit dem
  Nachzieh-Befehl (übernommen aus `init-factory.sh`, ADR-042). Nichts wird committet.
- **E57 · `init-factory.sh` entfällt.** Datei, OWNERSHIP-Zeile und Verweise gehen; die nothra/tch-gastro-services#262-Tests prüfen dasselbe
  Verhalten an `--init`. Da die Datei in `v0.9.0` im Manifest steht, löscht der nächste Sync sie bei Konsumenten als
  „entfallen" – gewollt. Interaktive Projektwerte fragt `--init` nicht ab (deterministisch, testbar); Platzhalter
  `{{NAME}}` in den Vorlagen befüllt danach `/setup-project`.
- **E58 · Nachweis.** Offline-Self-Test in der **Projekt-Suite** (`scripts/project/tests/run-tests.sh`), weil er
  `templates/` dieses Repos liest (ADR-064 D6): Fixture-Release (`file://`-Seams), Bare-Remote als `origin`, `gh`-Stub;
  `start-work.sh`, `pre-commit.sh`, `pre-push.sh`, `factory-integrity-check.sh` grün. Die Fehlerfälle von `--init`, die
  keine echten Vorlagen brauchen, stehen in der ausgelieferten Suite mit einer Fixture-`templates/`. Der echte Nachweis
  (AK2.7c) ist ein manueller Schritt in der Session nach Phase 2, gegen `v0.9.0`, mit privatem Wegwerf-Repo nach
  Freigabe im Chat.
- **E59 · `pre-commit.sh` scannt unveränderte übernommene Dateien nicht.** Der erste Commit eines neuen Projekts staged
  die ganze Factory, deren Doku und Tests Debug- und Credential-Muster nennen; die Inhalts-Checks 1–4 blockierten ihn.
  Sie lassen jetzt – in **jedem** Repo mit `factory.lock` – eine übernommene Datei aus, wenn ihr Index-Blob gleich dem
  Blob des Arbeitsbaums ist und dessen SHA-256 gleich dem Hash im **gestagten** `factory.lock`. (Check 5a prüft davon
  unabhängig den Arbeitsbaum gegen dessen Lock; laufen Index- und Arbeitsbaum-Lock auseinander, sichert 5a den Stand der
  Ausnahme nicht.) Nennt das gestagte Lock einen Pfad in einem Projektbereich oder an einer Anpassungsstelle
  (`fl_protected_findings`), gibt es keine Ausnahme, sondern Warnung und vollen Scan; die Ausnahme ist nie still (Anzahl
  der ausgenommenen Dateien, Warnung bei gegenüber `HEAD` neuem oder geändertem Lock) – Security-Review #92, AK92.15. Vergleich über Blob-IDs, nicht über `git diff --name-only` (kein Pfad-Quoting durch
  `core.quotePath`, kein Verdecken durch `assume-unchanged`). Jeder Fehlschlag (Lock nicht gestagt oder ungültig, Lib
  fehlt, Hash scheitert) heißt: alles scannen – die Ausnahme lockert nie bei einem Fehler. Im Factory-Repo (kein Lock)
  unverändert. Bewusst offen (Restrisiko): wer im gestagten Lock eine übernommene Datei **und** ihren Hash gemeinsam
  ändert **oder einen neuen Pfad außerhalb der Projektbereiche und Anpassungsstellen** (z. B. `src/…`) samt Hash einträgt,
  nimmt ihn lokal aus dem Scan; die Warnung „gegenüber HEAD neu oder geändert" macht das sichtbar, das Lock-Diff steht im PR,
  und die CI-Stufe des Integritäts-Gates (Lock == Release-Manifest, E8) wird rot – allerdings erst nach dem Push. Lokal
  ist das kein neuer Fähigkeits-Bypass (`git commit --no-verify` umgeht das Gate ohnehin). Verworfen: nur Pfade aus
  `HEAD:factory.lock` ausnehmen – beim ersten Commit gibt es kein HEAD-Lock, und bei jedem lokalen Update änderten sich
  die Einträge; beides liefe wieder in die Sperre, die E59 löst. Verworfen: Ausnahme nur beim ersten Commit (kein HEAD) – jeder Update-PR staged ebenfalls
  geänderte Factory-Dateien und liefe in dieselbe Sperre.

**Alternativen (verworfen):**
- *Vorlagen aus dem Tag-Klon* – strikt an den Manifest-Commit gebunden, aber `v0.9.0` hat keine `templates/`; der echte
  Nachweis ginge erst nach dem Release, AK2.7c bliebe bis nach dem Merge offen (Q1).
- *Vorlagen ins Manifest (Seite `factory`)* – das Integritäts-Gate sperrte sie beim Konsumenten; dieselben Pfade sind
  aber Anpassungsstellen (`fl_protected_findings` lehnte das Manifest ab).
- *Einzeldatei per `curl … | bash`* – `factory-sync.sh` sourct `lib/factory-lock.sh` und `lib/gate-config.sh`; ein
  Klon des Tags ist einfacher und prüfbar.
- *Ziel über `FACTORY_DIR`* – `FACTORY_DIR` bezeichnet im übrigen Skript die Projektwurzel mit Config; für `--init`
  hieße das zwei Bedeutungen einer Variablen. Das Arbeitsverzeichnis ist eindeutig und entspricht der Anleitung.
- *„Leer" großzügig (README/LICENSE erlaubt)* – Sonderfälle beim Überschreiben von `README.md` (Anpassungsstelle) und
  `.gitignore` (zusammengesetzt); verworfen vom Menschen (Q2).

**Konsequenzen:** neue Dateien `docs/factory/NEW-PROJECT.md` (seit #99 `docs/factory/INSTALL.md`, Seite `factory`) und `templates/**` (Seite `project`,
wie unter „Konsequenzen" Q4 vorgesehen); `scripts/init-factory.sh` entfällt; Änderungen an `factory-sync.sh`,
`pre-commit.sh` (E59), `git-workflow.md`, `OPERATING.md` §5.5a, ADR-042 (Nachtrag), beiden Suiten und `/setup-project`
(Patch-Workflow). Bestehende, nicht leere
Projekte bleiben auf `factory-sync.sh <version> [--adopt]`; ein Retrofit-Weg mit Vorlagen und Hooks wäre ein eigenes Issue
(umgesetzt mit #99 als Anleitung ohne neuen Skript-Modus: `INSTALL.md` → Weg B, Aufruf von `<version>` aus der
Factory-Kopie mit `FACTORY_DIR` = Projektwurzel; `--init` bleibt beim Arbeitsverzeichnis).

---

## Nachtrag 2026-12-07 · Inhaltsprüfung: präzise Formate, Seam-Regel, Env-Fallback (Spec #104, erledigt #104 und #95)

Aus `/requirements` und `/architecture` zu #104; Status: Accepted (2026-12-07, Geltung der unquotierten Regel, Umfang
des Env-Fallbacks vom Menschen entschieden; E60–E65 mit der Freigabe von Phase 2 angenommen, E66 aus `/implement` vom
Menschen am 2026-12-07 entschieden).
**Präzisiert** E46; E45, E47 und die Kategorien gelten unverändert. Verhalten: `docs/specs/spec-104-content-guard-token-formate.md`.

Anlass: Die Heuristik aus E46 traf nur `<schlüsselwort> = "<wert>"`. Ein unquotierter GitHub-Token-Wert hätte die
Inhaltsprüfung bestanden und wäre ins öffentliche Factory-Repo gegangen (F441.3, nothra/tch-gastro-services#441); der Env-Abgleich entfiel ohne
Meldung, wenn im aktuellen Worktree keine `.env*` lag (`tasks/security-91.md` H2/H3).

- **E60 · Zwei Stufen, zwei Konstanten in einer Datei.** `scripts/lib/content-guard.sh` führt
  (a) `CONTENT_GUARD_CREDENTIAL_RE` – **gemeinsam** für pre-commit-Check 4 und Seam: die bisherige quotierte
  Schlüsselwort-Regel **plus** die präzisen Formate (E61); und (b) `CONTENT_GUARD_SEAM_CREDENTIAL_RE` – **nur** in
  `content_guard_check`: unquotierte und quotierte Zuweisungen mit erweiterten Schlüsselwörtern (E62).
  `content_guard_check` prüft (a), dann (b), beide mit Kategorie `credential`; `pre-commit.sh` bezieht weiterhin nur
  (a) – Muster und Bezug bleiben, Check 4 ändert nur die Aufbereitung des Diffs (E66). Damit bleibt E46s Kern („Gate und Seam laufen bei dem, was beide prüfen, nicht auseinander") erhalten: es gibt
  je Muster genau eine Definition. Die unscharfe Regel gehört an die Grenze zum öffentlichen Repo, wo Fund-Texte Prosa
  sind und umformuliert werden können; im Gate träfe sie Test- und Fixture-Zeilen (`password=geheim-24`) und
  blockierte Commits (Entscheidung Mensch 2026-12-07).
- **E61 · Präzise Formate (POSIX-ERE, portabel).** Je Format eine Alternative, jeweils mit linker Grenze
  `(^|[^A-Za-z0-9_-])` statt `\b` (BSD- und GNU-`grep` gleich; hinter dem Präfix `^\+.*` von Check 4 nur mit E66):
  GitHub `gh[pousr]_[A-Za-z0-9]{30,}` und `github_pat_[A-Za-z0-9_]{30,}`; Anthropic `sk-ant-[A-Za-z0-9_-]{20,}`;
  allgemein `sk-([a-z]+-)?[A-Za-z0-9]{20,}` (das optionale Segment deckt OpenAI `sk-proj-`/`sk-svcacct-`); AWS `AKIA[A-Z0-9]{16}` mit rechter Grenze `([^A-Za-z0-9]|$)`; Slack
  `xox[abprs]-[A-Za-z0-9-]{10,}`; PEM-Kopfzeile privater Schlüssel (fünf Bindestriche, `BEGIN`, optional
  `([A-Z0-9]+ )*`, `PRIVATE KEY`, fünf Bindestriche); `bearer[[:space:]]+` + Wert aus ≥ 20 Zeichen aus
  `[A-Za-z0-9._~+/=-]` **mit mindestens einer Ziffer** (Wert beginnt so nie mit `$` oder `<`; ohne Ziffer träfen Prosa
  und Doku-Platzhalter, auch in Check 4 jedes Konsumenten). Weil ERE kein Lookahead kennt, erzeugt
  `_cg_digit_run_re` die Alternativen je Ziffernposition. Die Mindestlängen trennen Werte von Erwähnungen („Präfix `ghp_`"). **Groß-/Kleinschreibung:**
  das ganze Muster bleibt `grep -iE` (eine Option, ein Aufruf in Check 4, keine zweite Grep-Stufe); das erweitert die
  Präfix-Formate um Großschreib-Varianten, die real nicht vorkommen – Fehlalarme dadurch sind wegen Mindestlänge und
  Grenze vernachlässigbar (offene Frage der Spec, hier entschieden). Kein `grep -P`, keine Rückwärtsreferenzen
  (FS104.3). Die Muster stehen nicht als vollständige Beispielwerte in Kommentaren.
- **E62 · Seam-Regel (b).** Schlüssel = eines der Wörter `password|passwd|secret|token|auth|api_key|apikey|private_key|access_key|credential`,
  entweder allein oder als letztes Segment nach `_`, `-` oder `.`: `(^|[^A-Za-z0-9])([A-Za-z0-9_.-]*[_.-])?(<wort>)`,
  dann `[[:space:]]*[:=][[:space:]]*` und Wert: quotiert `['"][^'"]{8,}['"]` oder unquotiert
  `[^'"$<[:space:]][^[:space:]]{7,}`. Das Wortende ist durch das direkt folgende `[:=]`/Leerraum erzwungen, daher treffen
  `author:`, `tokens_used=`, `authority=` und `oauth=` nicht; `$…`/`<…>` sind Verweise bzw. Platzhalter.
  **Korrektur aus `/implement`:** die linke Grenze ist `(^|[^A-Za-z0-9_.{-])` – mit `[^A-Za-z0-9]` wäre `_` selbst die
  Grenze, und `${OTEL_TOKEN:-REPLACE_ME}` (AK104.4) träfe über `_TOKEN:` + `-REPLACE_ME}`; die Trenner gehören in die
  Präfix-Gruppe, `{` schließt den Inhalt von `${…}` als Verweis aus. Lib-Konstanten heißen nie auf ein Schlüsselwort der
  quotierten Regel (`_CG_FMT_PEM_KEY`, nicht `…PRIVATE_KEY`): ihre Zuweisung `NAME='…'` träfe sonst Check 4.
  **Präzisierungen aus Review-Runde 1 (Entscheidung Mensch 2026-12-07):** hinter dem Schlüsselwort ist ein
  Anführungszeichen erlaubt (`_CG_SEAM_KEY_QUOTE`, `['"]?`), damit JSON- und Python-Schlüssel (`"passwd": "…"`) treffen;
  ein Anführungszeichen vor dem Schlüssel erfüllt die linke Grenze bereits. Dasselbe gilt für AK104.2 (`sk-proj-`) und
  AK104.4 (Ziffer im Bearer-Wert), siehe E61.
  **Präzisierung aus Review-Runde 2 (AK104.9):** auch der quotierte Wert beginnt nie mit `$` oder `<`
  (`_CG_SEAM_QUOTED_VALUE`, `['"][^'"$<][^'"]{7,}['"]`, Mindestlänge unverändert 8), sonst träfen `"token": "$GH_TOKEN"`
  und `token: "${{ … }}"`. Die quotierte Gate-Regel bleibt unverändert (AK104.7): `password = "$X"` trifft weiter.
- **E63 · Env-Fallback auf den Haupt-Worktree.** Neue Funktion `_cg_env_roots <wurzel>`: gibt die übergebene Wurzel und
  – falls verschieden – die des Haupt-Worktrees aus (erste `worktree`-Zeile von
  `git -C <wurzel> worktree list --porcelain`, beide per `cd -P … && pwd` normalisiert, Duplikat entfällt).
  Scheitert `git` oder ist die Wurzel kein Worktree, nur die übergebene Wurzel, ohne Fehler (AK104.14).
  `content_guard_env_files` iteriert über diese Wurzeln (je Wurzel `_cg_root_env_files`); Lesbarkeitsprüfung (fail-closed) und Wertebehandlung (Builtins,
  Prozess-Substitution, nie in Prozessliste oder Ausgabe) gelten unverändert für beide. Unterverzeichnisse: nein.
- **E64 · Meldung im Seam, nicht in der Bibliothek.** Die Bibliothek bleibt ohne stderr-Ausgabe (sie wird je Fund
  mehrfach aufgerufen: Titel+Body und drei Herkunftsfelder). Sie bietet `content_guard_env_files <wurzel>` (öffentlich,
  je Zeile ein Pfad, Inhalte nie). `create_factory_issue` ruft sie **einmal** je Aufruf vor der Inhaltsprüfung und
  schreibt bei leerer Liste genau einen Hinweis auf stderr („Env-Abgleich entfällt: keine Env-Datei im Worktree oder
  Haupt-Worktree"); der Exit-Code ändert sich dadurch nicht.
- **E65 · Tests.** In der ausgelieferten Suite (Gruppe neben `factory-lock-91-tests.sh`): je Format und Präfix ein
  Treffer- und ein Erwähnungs-Fall, Seam-only-Fälle zusätzlich gegen Check 4 (dort **kein** Treffer), Env-Fallback mit
  echtem `git worktree add` in einem Temp-Repo, Mutationsbelege per `sed` auf die Lib-Kopie (Muster `mut_word_91`).
  Testwerte entstehen zur Laufzeit aus Teilen (z. B. Präfix + `printf 'X0%.0s' {1..20}`); kein vollständiger Wert als
  Literal in einer getrackten Datei – sonst schlüge Check 4 auf dem eigenen Commit an und Push-Protection auf GitHub.
  Drift-Guard: `pre-commit.sh` referenziert `CONTENT_GUARD_CREDENTIAL_RE`, aber **nicht** `CONTENT_GUARD_SEAM_CREDENTIAL_RE`.
- **E66 · Check 4: Token in Spalte 1 (Korrektur zu E60/E61, aus `/implement`, Entscheidung Mensch 2026-12-07).**
  Beginnt eine hinzugefügte Zeile direkt mit einem Token, verbraucht `^\+` das `+`; danach greift weder das `^` der
  Grenze noch `[^A-Za-z0-9_-]` – Check 4 übersähe den Wert (AK104.6). POSIX-ERE kennt kein Lookbehind, die Lücke lässt
  sich in `content-guard.sh` allein nicht schließen. Daher prüft Check 4 in `pre-commit.sh` eine Kopie des gestagten
  Diffs, in der hinter jedem führenden `+` ein Leerzeichen steht (`+X` → `+ X`); das Leerzeichen erfüllt die linke
  Grenze. Muster, Bezug aus `content-guard.sh` und Drift-Guard bleiben unverändert; geändert ist in `pre-commit.sh` nur
  die Aufbereitung (`LC_ALL=C sed`, bytebasiert, damit ungültige UTF-8-Bytes sie nie scheitern lassen) und ein optionaler dritter
  Parameter von `diff_check` (der zu prüfende Diff). Test: Token in Spalte 1 einer neuen
  Datei → Check 4 schlägt fehl, mit Mutationsbeleg (Aufbereitung entfernt → Test rot).

**Alternativen (verworfen):**
- *Ein Muster für beides (E46 strikt)* – Check 4 blockierte Commits an Testzeilen mit Schlüsselwort-Zuweisungen; vom
  Menschen verworfen (2026-12-07).
- *Seam-Regel in `create-issue.sh`* – zweite Heuristik-Stelle außerhalb der Bibliothek; genau der Drift, den E46
  ausschließt.
- *Modus-Parameter für `content_guard_check` (`--strict`)* – nur ein Aufrufer, der Parameter wäre immer gleich gesetzt;
  zwei benannte Konstanten machen die Geltung im Code sichtbar.
- *Präfix-Formate case-sensitiv in eigener Grep-Stufe* – zweiter Aufruf in Check 4 und im Seam für einen vernachlässigbaren
  Gewinn an Präzision.
- *Meldung in der Bibliothek* – erschiene je Fund bis zu viermal.
- *`git rev-parse --git-common-dir`* – liefert bei Worktrees den Pfad des gemeinsamen `.git`, der Haupt-Worktree folgt
  daraus nur über String-Annahmen (`…/.git`); `worktree list --porcelain` nennt ihn direkt.

**Konsequenzen:** geändert `scripts/lib/content-guard.sh` (Konstanten, `_cg_env_roots`, `content_guard_env_files`,
Kopfkommentar), `scripts/lib/create-issue.sh` (einmaliger Hinweis), `scripts/checks/pre-commit.sh` (nur die
Diff-Aufbereitung für Check 4, E66), Tests in der ausgelieferten Suite. Check 4 prüft über (a) die präzisen Formate
mit – das wirkt in **jedem** Konsumenten nach dem
nächsten Update (Release-Notes). Bestehende Commits sind nicht betroffen; bereits getrackte Zeilen mit einem präzisen
Format würden erst bei ihrer nächsten Änderung gemeldet.

## Nachtrag 2026-12-08 · Eigenes Token für die Fund-Anlage im Factory-Repo (Spec #103)

Aus `/requirements` und `/architecture` zu #103. Status: Accepted (2026-12-08). E68 und E69 hat der Mensch entschieden,
E67 und E70–E72 gelten mit der Freigabe von Phase 2 als angenommen.
**Ergänzt** E44 (Anlage im Factory-Repo) und E17–E19 (Secret im Environment). E45–E48 und die Inhaltsprüfung (E60–E66)
gelten unverändert. Verhalten: `docs/specs/spec-103-factory-create-issue-token.md`.

Anlass: Im Konsumenten legt `create_factory_issue` den Fund mit dem aktiven `gh`-Login an. In CI ist das das
eingebaute `GITHUB_TOKEN` von `factory-poll.yml`, und das hat auf das Factory-Repo kein Recht: Jeder Fund aus CI endet in F8
(nothra/tch-gastro-services#441, AK441.2). `FACTORY_SYNC_TOKEN` scheidet aus, weil ein Fine-grained Token für alle
ausgewählten Repos dieselben Rechte hat und er im Factory-Repo dann auch Code, PRs und Workflows schreiben dürfte.

- **E67 · Override nur um die Factory-Repo-Aufrufe.** `_cri_create_upstream` setzt `GH_TOKEN` auf den Wert von
  `FACTORY_CREATE_ISSUE_TOKEN`, wenn dieser nicht leer ist. Das gilt **nur** für den Aufruf von `create_issue_idempotent`
  gegen `upstream.repo`, also für Duplikat-Suche und alle Label-Stufen der Anlage, und zwar innerhalb der vorhandenen
  Befehlssubstitution. Die Aufrufer-Shell sieht deshalb nie einen geänderten `GH_TOKEN`. Der Herkunftsblock
  (`_cri_pr_url`, `gh pr view` im Konsumenten-Repo) läuft vorher und mit dem ursprünglichen Login. Der Eigenbetrieb
  (kein `factory.lock`) liest die Variable nie. `create_issue`/`create_issue_idempotent` bleiben unverändert, und kein
  weiterer Seam kennt das Token. `GH_TOKEN` genügt, weil `gh` es vor `GITHUB_TOKEN` und vor dem gespeicherten Login
  auswertet. Die Inhaltsprüfung bleibt der erste Schritt (E47), vor jedem `gh`-Aufruf.
- **E68 · Eigenes Environment `factory-poll` (Entscheidung Mensch 2026-12-08).** Der Job `factory-poll` erhält
  `environment: factory-poll` und `FACTORY_CREATE_ISSUE_TOKEN: ${{ secrets.FACTORY_CREATE_ISSUE_TOKEN }}` im Job-`env`.
  `GH_TOKEN` bleibt das eingebaute Token. Das Environment braucht die Branch-Regel `main` (wie in E17–E19 für
  `factory-update`): Ein `workflow_dispatch` von einem anderen Branch, dessen Workflow-Datei geändert sein kann, erhält
  das Secret dann nicht. Ein gleichnamiges Repository-Secret ist ausgeschlossen, weil PR-Workflows es sähen.
  Existiert das Environment noch nicht, legt GitHub es beim ersten Lauf ohne Regel und ohne Secret an. Der Wert ist dann
  leer und der Seam verhält sich wie vor #103 (FS103.3).
- **E69 · Kein Rückfall auf den Login (Entscheidung Mensch 2026-12-08).** Scheitert die Anlage mit gesetztem Token,
  folgt kein zweiter Versuch ohne Token. Der Weg geht direkt über F8/F8b, und die stderr-Meldung nennt
  `FACTORY_CREATE_ISSUE_TOKEN` als mögliche Ursache (abgelaufen, widerrufen, Rechte zu knapp), nie seinen Wert. So fällt
  ein abgelaufenes Token am ersten Fund auf, statt lokal hinter einem funktionierenden Login zu verschwinden.
- **E70 · Restrisiko: Der Agent sieht das Token.** Die Skills rufen den Seam über das Bash-Werkzeug des Agenten auf, das
  Token muss also in dessen Umgebung stehen. Der Agent könnte damit `gh` am Seam vorbei aufrufen und so die
  Inhaltsprüfung umgehen. Der Wirkradius beschränkt sich auf *Issues: Read and write* im Factory-Repo (Issues und
  Kommentare anlegen, ändern, schließen). Code, PRs und Workflows sind nicht betroffen, andere Repos auch nicht.
  Angenommen. Ein Broker-Prozess, der das Token vor dem Agenten verbirgt, wäre für diesen Wirkradius
  unverhältnismäßig.
- **E71 · Kein Guard-Job gegen ein Repository-Secret.** Anders als `factory-update.yml` (Job `guard`) bekommt
  `factory-poll.yml` keinen eigenen Prüf-Job. Der Wirkradius eines versehentlich als Repository-Secret angelegten Tokens
  ist E70, nicht Schreibzugriff auf Code. Die Regel steht in `OPERATING.md` §0.3.
- **E72 · Tests.** Ausgelieferte Suite, neue Gruppe neben `factory-lock-91-tests.sh`: Ein `gh`-Stub protokolliert je
  Aufruf Unterbefehl, `--repo` und den gesehenen `GH_TOKEN` (gesetzt oder ungesetzt). Daraus folgen die Belege für
  AK103.1–103.5 und FS103.1–103.4. Der Token-Wert entsteht zur Laufzeit, und FS103.2 sucht ihn in stdout, stderr,
  Task-Datei und dem an den Stub übergebenen Body. Mutationsbeleg: Ohne Override wird AK103.1 rot, ein Rückfall-Versuch
  macht FS103.1 rot. Strukturtest für AK103.6 über `poll_yaml_block` (Job-Block: `environment`, Secret-Zuordnung,
  `GH_TOKEN` unverändert, kein `FACTORY_SYNC_TOKEN`).

**Alternativen (verworfen):**
- *`FACTORY_SYNC_TOKEN` um das Factory-Repo erweitern* – derselbe Token dürfte dort Code, PRs und Workflows schreiben.
- *Environment `factory-update` mitbenutzen* (Vorschlag im Issue) – der Agent-Job liefe im Environment des Sync-Tokens,
  und `factory-update` erhielte Deployments vom Poll-Job. Vom Menschen verworfen (2026-12-08).
- *Repository-Secret* – sichtbar für jeden PR-Workflow.
- *Rückfall auf den aktiven Login* – nicht deterministisch, ein abgelaufenes Token bliebe unbemerkt. Vom Menschen
  verworfen (2026-12-08).
- *`GH_TOKEN` im ganzen Seam oder im ganzen Job überschreiben* – `gh pr view` und die übrigen Pipeline-Aufrufe im
  eigenen Repo verlören ihr Recht.

**Konsequenzen:** Geändert werden `scripts/lib/create-issue.sh` (Override und Meldung, Kopfkommentar),
`.github/workflows/factory-poll.yml` (Environment, Secret, Einrichtungs-Checkliste), `docs/factory/OPERATING.md` §0.3
(zweites Token) und Tests in der ausgelieferten Suite. In jedem Konsumenten referenziert `factory-poll.yml` nach dem
nächsten Update das Environment `factory-poll` (Release-Notes). Ohne eingerichtetes Secret bleibt das Verhalten gleich. Mit
Branch-Regel startet der Poll-Job nur noch von `main`. Konsumenten, die das Secret schon in `factory-update` hinterlegt
haben, ziehen es nach `factory-poll` um (menschlicher Schritt im jeweiligen Repo).

## Nachtrag 2026-12-13 · Label-Validierung nach T3: harte Ablehnung nur in `start-work.sh` (Spec #124, Q5)

**Kontext:** Q5 (Nachtrag 2026-10-19) hat die harte Ablehnung unbekannter Aspekt-Labels gegen die Vereinigung
`labels.aspects ∪ labels.aspects_extra` frühestens für T3 vorgesehen; D3 nennt „`start-work.sh` und Seam validieren
gegen die Vereinigung“ als Zielbild. T3 (nothra/tch-gastro-services#429) ist gemergt: Das Ursprungs-Projekt führt
`build-pipeline` in `labels.aspects_extra`, `factory-pipeline` ist dort gelöscht. Damit fällt die Bedingung für Q5 weg.

**Entscheidung (Maintainer, 2026-12-13):**

- **E73 · `start-work.sh` lehnt hart ab.** Aspekt-Labels aus `--labels`/`FACTORY_ASPECT_LABELS` werden direkt nach dem
  Argument-Parsing gegen die Vereinigung geprüft (`factory_cfg_list`). Ein unbekanntes Label bricht ab, bevor Fetch,
  Issue, Worktree oder Push laufen (Exit ≠ 0, Meldung nennt Label und erlaubte Menge). Ist die Menge nicht lesbar,
  scheitert die Prüfung ebenfalls (fail-closed). Ohne angegebene Labels wird nicht geprüft. Die Prüfung gilt in beiden
  Modi (neues und bestehendes Issue).
- **E74 · Der Seam bleibt fail-open.** `create_issue`, `create_issue_idempotent` und `create_factory_issue` behalten die
  Label-Degradation aus ADR-018 §3. D3 wird damit für den Seam **nicht** umgesetzt; das Zielbild gilt nur noch für
  `start-work.sh`.

**Begründung:** `start-work.sh` bekommt Labels von einem Menschen auf der Kommandozeile – ein Tippfehler soll sofort
auffallen, solange noch nichts angelegt ist. Der Seam dagegen bekommt Labels aus Skills (feste Literale) und über
`create_factory_issue` die Eingangs-Labels `kleinfund`/`lesson-vorschlag` des Factory-Repos, die bewusst nicht in
`labels.aspects` stehen; die Menge des Konsumenten ist für das Factory-Repo ohnehin die falsche Referenz. Eine
Ablehnung dort würde automatisierte Fund-Anlagen scheitern lassen, wo heute nur ein Label wegfällt – ADR-018 §3
(„die Anlage darf nicht an Label-Kosmetik scheitern“) wiegt schwerer.

**Alternativen (verworfen):**
- *`start-work.sh` und Seam lehnen ab* – braucht je Ziel-Repo eine eigene Label-Menge (Konsument vs. Factory-Repo) und
  kehrt ADR-018 §3 um; großer Umbau ohne Vorfall, der ihn verlangt.
- *Keine harte Ablehnung (Q5 bleibt Zielbild)* – ein falsches Label wie `factory-pipeline` fiele bei der Issue-Anlage
  weiter still weg.

**Konsequenzen:** Geändert werden `scripts/start-work.sh` (Prüfung, Kopfkommentar), `git-workflow.md` (Absatz zu
`start-work.sh` und Aspekt-Labels) und die ausgelieferte Suite. Konsumenten, die `--labels` mit einem Label außerhalb
ihrer Config aufrufen, bekommen nach dem Update einen Abbruch statt eines stillen Wegfalls (Release-Notes v0.11.0).
Die Skill-Texte `review.md`, `codify.md`, `security-review.md` und `OPERATING.md` bieten `factory-pipeline` nicht mehr
an (Spec #124).

## Nachtrag 2026-12-26 · Kollisions-Gate prüft auch Projekt-ADRs (Spec #147)

- **Deploy-Freeze-ADR (zu Q3 · ADR-Zuordnung):** Die Deploy-Freeze-ADR heißt im Ursprungs-Repo seit nothra/tch-gastro-services#321
  `ADR-064`; `032` bezeichnet dort nur noch die Session-Rotation.
- **`docs/adr/` im ausgelieferten Check:** `scripts/checks/adr-number-collision-check.sh` prüft neben
  `docs/factory/adr/` auch die Projekt-ADRs eines Konsumenten in `docs/adr/`. Die Nummernfolgen bleiben nach D8
  getrennt; ein fehlendes oder leeres Verzeichnis besteht.
- **Nicht konfigurierbar:** `docs/adr/` ist in D8, in den Skills und im Lock-Schutz der feste Ort für
  Projekt-ADRs. Ein Config-Knopf brächte Pflegeaufwand ohne bekannten abweichenden Ablageort und würde erst
  wirken, wenn ein Konsument ihn einträgt (verworfen).
- **Konsequenz:** Ein Konsument mit vorhandenen Dubletten in `docs/adr/` wird nach dem Update beim Push blockiert.
  Im Factory-Repo prüft CI (ausgelieferte Suite) nur `docs/factory/adr/`, im Konsumenten läuft in CI kein Test des
  Gates; `docs/adr/` deckt allein der pre-push-Hook ab.

## Nachtrag 2026-12-27 · Sichtbarkeit von Herkunftsblock und Fund-Text (Spec #94)

Status: Accepted (2026-12-27), E75 und E76 hat der Mensch entschieden. **Ergänzt** E45 (Herkunftsblock) und E43
(Zuordnungsregel); der Seam und die Inhaltsprüfung (E46, E60–E66) bleiben unverändert.
Verhalten: `docs/specs/spec-94-herkunftsblock-sichtbarkeit-entscheiden.md`.

**Kontext:** Das Factory-Repo ist öffentlich, ein dort angelegtes Issue lässt sich nicht verlässlich zurückholen. Bei einem
privaten Konsumenten werden so Projektname, Factory-Nutzung und der Inhalt des Funds öffentlich (Security-Review zu #91, H1).
Der bekannte Konsument ist selbst öffentlich. `INSTALL.md` legt ein neues Projekt (Weg A) aber mit
`gh repo create … --private` an, ein privater Konsument ist also ein vorgesehener Fall.

**Entscheidung (Maintainer, 2026-12-27):**

- **E75 · Sichtbarkeit akzeptiert und dokumentiert.** Der Herkunftsblock bleibt wie in E45 und ist nicht abschaltbar.
  `git-workflow.md` → „Fund-Ablage: Factory oder Projekt" nennt, was sichtbar wird; `INSTALL.md` weist vor dem ersten
  Einbindungsschritt darauf hin und verweist auf den Abschnitt. `INSTALL.md`, `QUICKSTART.md` und `README.md` sagen dazu:
  Mit dem Einbinden der Factory erklärt man sich damit einverstanden.
- **E76 · Fund-Text neutral formulieren.** Titel und Body beschreiben das Factory-Verhalten, ohne Fachinhalte, Code oder
  Namen aus dem Projekt. Die Regel steht allein in der „Fund-Ablage" (E43: eine Stelle). Sie bindet die Skills als
  Anweisung; die Inhaltsprüfung erkennt Projektinhalte nicht.

**Begründung:** Ein Schalter verbirgt nur Slug und PR-URL. Der Fund-Text und der anlegende GitHub-Account blieben sichtbar,
ein privater Konsument wäre also nur scheinbar anonym. Den fachlichen Inhalt schützt allein die Formulierung (E76). Zugleich
braucht die Factory die Herkunft, um einen Fund nachzuvollziehen und Rückfragen zu stellen.

**Alternativen (verworfen):**
- *Config-Schalter, Standard sichtbar* – verändert für bestehende Konsumenten nichts, wirkt aber nur, wenn ein privater
  Konsument ihn kennt und setzt; bis dahin ist er ein Knopf ohne Nutzer.
- *Config-Schalter, Standard verborgen* – sicher ab Werk, nimmt aber auch öffentlichen Konsumenten die Rückverfolgbarkeit,
  bis sie ihn umstellen.
- *Automatisch nach Sichtbarkeit des Konsumenten-Repos* – ohne Einstellung, braucht aber je Fund einen weiteren `gh`-Aufruf
  und eine Regel für den Fall, dass die Sichtbarkeit nicht ermittelbar ist.

**Konsequenzen:** Geändert werden `git-workflow.md`, `INSTALL.md` und die ausgelieferte Suite (Drift-Guard). Ein privater
Konsument, der die Sichtbarkeit nicht hinnehmen will, hat bis auf Weiteres keine Abschaltung. **Neu zu entscheiden** beim
ersten privaten Konsumenten; ein Schalter ließe sich dann in `_cri_herkunft` ergänzen, ohne den Kontrakt zu ändern.
