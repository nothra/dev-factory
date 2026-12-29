# Zuordnungstabelle: Factory- vs. Projekt-Dateien

> **Kanonische Quelle** für die Frage „Gehört diese Datei der Factory-Auslieferung oder dem Repo
> selbst?" (Factory-ADR-063 D3/D9/D11). Jede getrackte Datei gehört **genau einer** Seite – es gibt
> keine Mischdateien.
>
> - **`factory`** – wird ausgeliefert: ein adoptierendes Projekt übernimmt diese Dateien als Kopie
>   (Release-Manifest `factory-release.json` = genau diese Seite am Tag). Änderungen gehören in
>   dieses Repo.
> - **`project`** – gehört diesem Repo selbst (Anpassungsstellen des Dogfoodings: `CLAUDE.md`,
>   `factory.config.yml`, `PROJECT-CONTEXT.md`, …); wird nie ausgeliefert.

## Zeilenformat (maschinenlesbar)

Eine Zeile je Muster, genau diese Form – `scripts/checks/ownership-check.sh` ist der **einzige**
Parser und liest nichts anderes:

```
| <seite> | `<muster>` | <begründung> |
```

- `<seite>` ist `factory` oder `project`.
- `<muster>` ist ein Pfad relativ zur Repo-Wurzel oder ein Glob: `*` steht für beliebig viele Zeichen
  **innerhalb** eines Pfadsegments, `**` für beliebig viele Segmente. Alles andere ist wörtlich
  (ein `.` ist ein Punkt). Backticks um das Muster sind Pflicht-Optik, das Muster selbst enthält
  kein `|`.
- Alle anderen Zeilen (Überschriften, Prosa, die Kopfzeile jeder Tabelle) werden ignoriert.

## Regeln

1. **Jede** von `git ls-files` gelistete Datei trifft mindestens ein Muster – sonst schlägt der Check
   fehl und nennt die Datei. Eine neue Datei braucht also in **demselben PR** eine Zeile.
2. Treffen Muster **beider** Seiten dieselbe Datei, schlägt der Check ebenfalls fehl (beide Muster
   werden genannt). Zwei Muster derselben Seite sind erlaubt.
3. Der Check läuft im lokalen `pre-push.sh` und in der Self-Test-Suite (`run-tests.sh`), die CI als
   Required Check `factory-self-test` ausführt – kein eigener Check-Name.
4. **Allowlist für T1b:** `bash scripts/checks/ownership-check.sh --list factory` gibt genau die
   Dateien der Factory aus (Eingabe für das Release-Manifest). Ein zweites Format gibt es nicht.

## Factory

| Seite | Muster | Begründung |
|---|---|---|
| factory | `.claude/commands/**` | Skills der Pipeline |
| factory | `.claude/agents/factory-*.md` | Agent-Definitionen der isolierten Rollen (`/review`, `/security-review`; Factory-ADR-071) und der unabhängigen Rolle (`/test`; Factory-ADR-072) |
| factory | `.github/workflows/factory-ci.yml` | Factory-Jobs (`pr-closes-issue`, `issue-sync`, `config-validation`, `factory-integrity`, `factory-self-test`, `fetch-container-smoke`, `post-merge-verify`); kein `pnpm` |
| factory | `.github/workflows/factory-task-checkboxes.yml` | Merge-Gate `task-checkboxes`: keine offene Checkbox in der Task-Datei (Factory-ADR-029, Nachtrag #76) |
| factory | `.github/workflows/factory-update.yml` | Täglicher Auslöser des Update-PRs auf `chore/factory-update` (ADR-063 E10) |
| factory | `config/otel.env.example` | Vorlage für die Telemetrie-Erhebung |
| factory | `docs/factory/FACTORY.md` | Generischer Teil der Agenten-Regeln (aus `CLAUDE.md`, nothra/tch-gastro-services#431) |
| factory | `docs/factory/OPERATING.md` | Betriebshandbuch der Factory: Pipeline, Interrupts, Menschen-Gates, Wartung |
| factory | `docs/factory/GLOSSAR.md` | Begriffe der Factory und ihre Beziehungen (#156) |
| factory | `docs/factory/kleinfunde.md` | Kleinfunde zu Factory-Dateien (Q6) |
| factory | `docs/factory/agents/**` | Agenten-Personas |
| factory | `docs/factory/guidelines/**` | Coding-/Workflow-Guidelines |
| factory | `docs/factory/lessons/**` | generische `/codify`-Learnings (App-Lessons: `docs/project/lessons/`) |
| factory | `docs/factory/adr/**` | Factory-ADRs (ADR-063 D8, Nummern unverändert) |
| factory | `factory.defaults.yml` | Konfigurations-Defaults (ADR-009) |
| factory | `factory.config.yml.example` | Vorlage der Projekt-Konfiguration |
| factory | `scripts/checks/adr-links-check.sh` | Gate: kein toter ADR-Link (Spec nothra/tch-gastro-services#426 AK-B3) |
| factory | `scripts/checks/adr-number-collision-check.sh` | Gate: keine ADR-Nummer doppelt in `docs/factory/adr/` bzw. `docs/adr/` (#123, #147) |
| factory | `scripts/checks/branch-name-check.sh` | Hook: Branch-Namen |
| factory | `scripts/checks/check.sh` | Hook-Einstieg (PreToolUse) |
| factory | `scripts/checks/commit-msg-check.sh` | Hook: Commit-Message-Flag-Guard |
| factory | `scripts/checks/completion-check.sh` | Hook: Task-Abschluss |
| factory | `scripts/checks/config-validation-check.sh` | Gate: `factory.config.yml` (ADR-010) |
| factory | `scripts/checks/customization-points.txt` | Liste der Anpassungsstellen, die ein Projekt selbst besitzt (Factory-ADR-064 D4) |
| factory | `scripts/checks/final-state-check.sh` | Endzustand eines PR-Laufs nachweisen, Wrapper über `lib/verify-final-state.sh` (`/pr-shepherd`, Factory-Issue #76) |
| factory | `scripts/checks/factory-integrity-check.sh` | Gate: übernommene Dateien unverändert, lokal und in CI (Factory-ADR-063 E8) |
| factory | `scripts/checks/git-context-check.sh` | Hook: Git-Kontext |
| factory | `scripts/checks/hooks-installed-check.sh` | Gate: Git-Hooks installiert (ADR-042) |
| factory | `scripts/checks/factory-self-test.sh` | Umfang des Required Checks `factory-self-test`: volle Suite ohne, Konsumenten-Teilmenge mit `factory.lock` (Factory-ADR-068 E-B1) |
| factory | `scripts/checks/import-context-limit-check.sh` | Gate: `@import`-Deckel (ADR-047) |
| factory | `scripts/checks/interrupt-check.sh` | Hook: Interrupt-Sentinel |
| factory | `scripts/checks/ownership-check.sh` | Gate: diese Tabelle |
| factory | `scripts/checks/pr-check-wait.sh` | Auf einen bestandenen Lauf eines PR-Checks warten (`/pr-shepherd`, Factory-Issue #76) |
| factory | `scripts/checks/pr-closes-keyword-check.sh` | Gate: `Closes #<id>` im PR-Body |
| factory | `scripts/checks/pre-commit.sh` | Git-Hook; Projekt-Checks über `scripts/project/checks/pre-commit.d/` |
| factory | `scripts/checks/pre-push.sh` | Git-Hook; Projekt-Checks über `scripts/project/checks/pre-push.d/` |
| factory | `scripts/checks/task-checkboxes-check.sh` | Gate: keine offene Checkbox in der Task-Datei vor dem Merge (Factory-Issue #76) |
| factory | `scripts/checks/tests/**` | Self-Test-Suite der Factory |
| factory | `scripts/checks/tests/lib/**` | gemeinsame Prüf-Helfer der Test-Suiten; Factory- und Projekt-Suite sourcen sie (nothra/tch-gastro-services#432, Q10) |
| factory | `scripts/factory-sync.sh` | Holt eine Factory-Version ab (`<version>`, ADR-063 E3/E4), setzt ein neues Projekt auf (`--init <version>`, ADR-063 E51–E58) und setzt `settings.json`/`.gitignore` aus Fragmenten zusammen (`--compose`, ADR-063 Q2) |
| factory | `docs/factory/INSTALL.md` | Anleitung: Factory in ein neues oder bestehendes Projekt einbinden (ADR-063 D10, #99) |
| factory | `.claude/settings.factory.json` | Factory-Anteil der Settings (Hooks, generische Permissions) |
| factory | `docs/factory/gitignore.factory` | Factory-Anteil der `.gitignore` |
| factory | `scripts/factory-commit.sh` | Commit/Push-Seam (ADR-019) |
| factory | `scripts/factory-update.sh` | Erkennt eine neuere Factory-Version und pflegt den Update-PR (ADR-063 E11–E13) |
| factory | `scripts/factory-release-check.sh` | Release-Prüfung: Version in `FACTORY.md` == Tag, CHANGELOG-Abschnitt (Factory-ADR-063 D6), `--self-test`: grüner `factory-self-test` auf dem Tag-Commit (Factory-ADR-068 E-B4) |
| factory | `scripts/factory-release-manifest.sh` | Release-Manifest `factory-release.json` (Factory-ADR-063 Q1) |
| factory | `scripts/install-hooks.sh` | Hook-Installation (ADR-042) |
| factory | `scripts/install-yq.sh` | gepinnter `yq`-Seam |
| factory | `scripts/lib/**` | Bibliotheken der Pipeline-Skripte |
| factory | `scripts/metrics.sh` | Prozess-Kennzahlen (ADR-006) |
| factory | `scripts/post-merge-verify.sh` | Verifikation nach dem Merge (ADR-007) |
| factory | `scripts/raise-interrupt.sh` | Interrupt-Mechanismus (ADR-004) |
| factory | `scripts/run-pipeline.sh` | Pipeline-Orchestrierung |
| factory | `scripts/start-work.sh` | Task-Start (ADR-013) |
| factory | `scripts/sync-issues.sh` | Task↔Issue-Sync |

## Projekt

| Seite | Muster | Begründung |
|---|---|---|
| project | `.claude/settings.json` | Ergebnis von `factory-sync.sh --compose` aus Factory- + Projekt-Fragment; nicht von Hand ändern |
| project | `.claude/settings.project.json` | Projekt-Fragment der Settings |
| project | `.github/workflows/release.yml` | Release des Factory-Repos: Tag `v*` → Prüfung, Manifest, GitHub Release (nur dieses Repo) |
| project | `.github/workflows/ci.yml` | CI des Repos: Jobs `lint` (`bash -n` über alle Shell-Skripte), `project-self-test` (Projekt-Suite) und `factory-self-test-macos` (Hinweis-Job, täglich und per Handstart, Factory-ADR-067 §6) |
| project | `.gitignore` | Ergebnis von `factory-sync.sh --compose`; nicht von Hand ändern |
| project | `.gitignore.project` | Projekt-Fragment der `.gitignore` |
| project | `CHANGELOG.md` | Versionshistorie (Release-PR, Factory-ADR-063 D6) |
| project | `CLAUDE.md` | Projekt-Regeln dieses Repos; importiert `FACTORY.md` und `PROJECT-CONTEXT.md` |
| project | `CONTRIBUTING.md` | Beitragsleitfaden |
| project | `LICENSE` | Lizenz des Repos (Apache-2.0, wie das Ursprungs-Projekt) |
| project | `QUICKSTART.md` | Kurzanleitung: Voraussetzungen und Einbindung der Factory in ein eigenes Projekt (#99) |
| project | `SECURITY.md` | vertraulicher Meldeweg für Schwachstellen (GitHub Private Vulnerability Reporting) |
| project | `README.md` | Zweck, Inhalt, Nutzung und Einbindung, Herkunftshinweis, Verweis auf `CHANGELOG.md` |
| project | `docs/factory/OWNERSHIP.md` | diese Tabelle; gehört dem Repo, nicht dem Release – ein Konsument bestimmt die Zuordnung über `factory.lock` (Factory-ADR-064 D5) |
| project | `docs/factory/PROJECT-CONTEXT.md` | Projekt-Gedächtnis dieses Repos (Anpassungsstelle) |
| project | `docs/specs/**` | Spec-Archiv des Repos |
| project | `factory.config.yml` | Projekt-Konfiguration (Anpassungsstelle) |
| project | `scripts/project/**` | Projekt-Erweiterungen dieses Repos: Projekt-Suite `tests/`, Hooks `checks/pre-push.d/` (Factory-ADR-064 D6), Suite-Gate `checks/factory-suite-gate.sh` (commands.test, #51), Container-Lauf der Suiten `lib/` + `container/` und Docker-Prüfung `checks/preflight.d/` (#55) |
| project | `tasks/**` | Task-, Review- und Telemetrie-Archiv des Repos |
| project | `templates/**` | Vorlagen der Anpassungsstellen für `factory-sync.sh --init` und Weg B in `INSTALL.md`; Pfad unter `templates/` = Zielpfad im Projekt, gelesen aus der aufrufenden Kopie, nicht ausgeliefert (ADR-063 E53) |
