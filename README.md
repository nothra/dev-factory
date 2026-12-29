# dev-factory

Die **Development Factory** ist ein Baukasten für KI-gestützte Softwareentwicklung mit festen Regeln: Ein Issue
wird in klaren Schritten zur fertigen, geprüften Änderung – Anforderung schärfen, testgetrieben umsetzen, reviewen,
absichern, mergen. Die Schritte erledigt ein KI-Agent, den Ablauf steuern Shell-Skripte und Gates.

> **Kernprinzip:** *Deterministische Skripte orchestrieren nicht-deterministische Agenten-Schritte – nie umgekehrt.*

**Schnellstart:** [`QUICKSTART.md`](QUICKSTART.md) – Voraussetzungen und Einbindung in ein eigenes Projekt in wenigen
Schritten.

## Für Claude Code entwickelt

Die Factory ist für [Claude Code](https://claude.com/claude-code) gebaut: Die Pipeline-Schritte sind Claude-Code-Skills
(`.claude/commands/`), Review, Security-Prüfung und Tests laufen in Claude-Code-Sub-Agenten (`.claude/agents/`),
Claude-Code-Hooks (`.claude/settings.json`) ergänzen die Git-Hooks, und die automatisierte Pipeline ruft die `claude`
CLI auf. Mit einem anderen Agenten-Harness läuft sie heute nicht ohne Anpassung.

Die Prinzipien selbst – Skripte steuern, Agenten arbeiten zu, Gates entscheiden – hängen an keinem bestimmten Werkzeug.
Eine **mögliche Weiterentwicklung** ist deshalb, die Factory vom Harness unabhängig zu machen, sodass sich die Skills und
Agenten-Schritte auch mit anderen Werkzeugen ausführen lassen.

## Was das Repo enthält

| Bestandteil | Wozu | Pfad |
|---|---|---|
| **Skills** | Arbeitsanweisungen für beide Phasen, aufgerufen mit `/<name>` (`/requirements`, `/implement`, `/review`, …) | `.claude/commands/` |
| **Sub-Agenten** | unabhängige Prüfer für Review und Security sowie der Test-Agent; sie sehen den Gesprächsverlauf nicht | `.claude/agents/` |
| **Pipeline und Werkzeuge** | Task starten, Pipeline orchestrieren, Factory-Version einbinden und aktualisieren | `scripts/` (`start-work.sh`, `run-pipeline.sh`, `factory-sync.sh`) |
| **Gates und Hooks** | Lint, Tests, Branch-/Secret-Prüfungen vor Commit und Push; Self-Test-Suite | `scripts/checks/` |
| **Agenten-Regeln** | Prinzipien, Pipeline, Personas, Guidelines, ADRs, gesammelte Lessons | `docs/factory/` |
| **Konfiguration** | Factory-Defaults und die eigene Anpassung je Projekt | `factory.defaults.yml`, `factory.config.yml` |
| **Vorlagen** | Startdateien für ein neues Projekt (`CLAUDE.md`, `README.md`, Config, CI) | `templates/` |
| **CI** | Workflows für Prüfung, Integrität und Release | `.github/workflows/` |

## Wie man die Factory nutzt

Jede Änderung beginnt mit einem Issue und läuft in zwei Phasen:

```
Phase 1 · interaktiv          Phase 2 · automatisierbar
start-work.sh                 /implement → /review → /test → /refactor
  → /requirements               → /security-review → /codify → (/pr-shepherd)
  → /architecture (bei Bedarf)
```

- **Phase 1 – Anforderung schärfen:** `bash scripts/start-work.sh "<beschreibung>" feature` legt Issue, Branch,
  eigenen Worktree, Task-Datei und Draft-PR an. Im Worktree klärst du mit Claude per `/requirements` (und bei
  Architekturfragen `/architecture`) Spec und Akzeptanzkriterien.
- **Phase 2 – Umsetzung:** entweder Skill für Skill in Claude Code oder vollautomatisch mit
  `bash scripts/run-pipeline.sh <task-id>`. Die Automatik startet lokal und braucht die Spec aus `/requirements`.
  Statt `/implement` startet `/bug-fix` von einem Fehlerbild aus; danach geht es manuell mit `/review` weiter.

Einstieg in die Details: [`docs/factory/FACTORY.md`](docs/factory/FACTORY.md) (Regeln und Pipeline) und
[`docs/factory/OPERATING.md`](docs/factory/OPERATING.md) (Workflows, Betrieb, Automatisierung, Interrupts). Die Begriffe
erklärt das [Glossar](docs/factory/GLOSSAR.md).

## Wie man die Factory einbindet

Projekte binden die Factory als **übernommene Dateien** ein: eine committete Kopie einer Release-Version plus
`factory.lock`, das jede übernommene Datei mit ihrem Hash festhält (Factory-ADR-063). Die übernommenen Dateien ändert
das Projekt nicht – ein Integritäts-Gate prüft das. Eigenes steht in den **Anpassungsstellen**, etwa `CLAUDE.md`,
`factory.config.yml` und `docs/factory/PROJECT-CONTEXT.md` (Liste:
[`customization-points.txt`](scripts/checks/customization-points.txt)).

> **Öffentlich sichtbar:** Findet ein Skill in deinem Projekt etwas zur Factory, etwa einen Fehler, eine Verbesserung oder
> ein Learning, legt er dafür ein Issue im öffentlichen Repo `nothra/dev-factory` an, auch aus einem privaten Projekt. Damit werden unter
> anderem der Name deines Repos und die Beschreibung des Funds öffentlich. Das lässt sich nicht abschalten.
> **Mit dem Einbinden der Factory erklärst du dich damit einverstanden.** Was genau sichtbar wird:
> [`git-workflow.md` → „Fund-Ablage: Factory oder Projekt"](docs/factory/guidelines/git-workflow.md).

- **Neues Projekt:** in einem leeren Repo `factory-sync.sh --init <version>` ausführen.
- **Bestehendes Projekt:** auf einem Branch die Vorlagen dazulegen, dann `factory-sync.sh <version>` ausführen.

Beide Wege sind gleichwertig und enden mit `/setup-project` in Claude Code. Kurzfassung: [`QUICKSTART.md`](QUICKSTART.md),
alle Einzelheiten: [`docs/factory/INSTALL.md`](docs/factory/INSTALL.md).

- **Aktualisieren:** ein täglicher Update-Workflow öffnet einen PR, sobald eine neue Version vorliegt
  ([`OPERATING.md`](docs/factory/OPERATING.md) §0.3). Was dabei zu tun ist, steht je Version im
  [`CHANGELOG.md`](CHANGELOG.md) unter „Für Konsumenten zu tun".

Welche Datei der Factory und welche dem Projekt gehört: [`docs/factory/OWNERSHIP.md`](docs/factory/OWNERSHIP.md).

## An der Factory selbst entwickeln

Das Repo nutzt seine eigene Factory. Voraussetzungen: `git`, `gh`, `jq`, `yq` (`bash scripts/install-yq.sh`), lokal
eine laufende Docker-Umgebung für die Self-Tests; kein Node, keine Datenbank.

```bash
bash scripts/install-hooks.sh                  # Git-Hooks (pre-commit, pre-push, commit-msg)
bash scripts/checks/tests/run-tests.sh         # Self-Test-Suite
```

Neue Aufgaben starten mit `bash scripts/start-work.sh <beschreibung> [branch-typ]`. Details:
[`CONTRIBUTING.md`](CONTRIBUTING.md).

## Herkunft

Die Factory entstand im Projekt [`nothra/tch-gastro-services`](https://github.com/nothra/tch-gastro-services)
(Epic `nothra/tch-gastro-services#424`) und wurde mit ihrer Historie herausgelöst: Commits, Autoren
und Daten sind unverändert, Verweise auf Issues und PRs des Ursprungs-Repos sind als
`nothra/tch-gastro-services#<nr>` qualifiziert. Ein unqualifiziertes `#<nr>` meint dieses Repo.

## Versionen

SemVer-Tags `vX.Y.Z` mit GitHub Release und Manifest `factory-release.json`; die Änderungen je
Version stehen in [`CHANGELOG.md`](CHANGELOG.md).

## Lizenz

Apache License 2.0 – siehe [`LICENSE`](LICENSE).
