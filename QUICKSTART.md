# Quickstart: die Factory in ein eigenes Projekt einbinden

In wenigen Schritten vom leeren Repo zur ersten Task mit der Development Factory. Die ausführliche Fassung mit allen
Prüfungen und Sonderfällen steht in [`docs/factory/NEW-PROJECT.md`](docs/factory/NEW-PROJECT.md).

> **Für Claude Code gebaut.** Die Pipeline-Schritte sind Claude-Code-Skills, die Gates Claude-Code-Hooks, die
> Automatik ruft die `claude` CLI auf. Andere Agenten-Harnesses werden heute nicht unterstützt; die Unabhängigkeit
> vom Harness ist eine mögliche Weiterentwicklung.

## 1. Voraussetzungen

- [Claude Code](https://claude.com/claude-code) mit der `claude` CLI
- `git`, `bash`, `curl`, `jq`, `yq`, `shasum` oder `sha256sum`
- `gh`, angemeldet (`gh auth status`)
- ein **leeres** GitHub-Repo – ohne README, LICENSE und `.gitignore`

```bash
gh repo create <owner>/<projekt> --private
git clone https://github.com/<owner>/<projekt>.git
```

## 2. Factory einbinden

Die gewünschte Version klonen (`gh release list -R nothra/dev-factory` zeigt die Releases) und im neuen Repo
`--init` aufrufen:

```bash
git clone --depth 1 --branch <version> https://github.com/nothra/dev-factory.git /tmp/dev-factory-<version>
cd <projekt>
bash /tmp/dev-factory-<version>/scripts/factory-sync.sh --init <version>
```

`--init` legt die Factory-Dateien, `factory.lock`, die Vorlagen der Anpassungsstellen und die Git-Hooks an – und
committet nichts.

## 3. Erster Commit

```bash
git add -A
git commit -m "chore: factory <version> einbinden"
git push --no-verify -u origin HEAD:main
```

`--no-verify` gilt **nur für diesen einen Push**: der Hook blockt Pushes auf `main`, das Repo braucht aber einen ersten
Stand. Ab jetzt läuft jede Änderung über Branch und PR.

## 4. Projekt einrichten mit `/setup-project`

```bash
bash scripts/start-work.sh "projekt einrichten" chore
```

Im angelegten Worktree Claude Code öffnen und **`/setup-project`** ausführen. Der Skill fragt nach Stack und
Konventionen, füllt die `{{…}}`-Platzhalter in `CLAUDE.md`, `README.md` und `docs/factory/PROJECT-CONTEXT.md` und
trägt Lint- und Test-Kommandos in `factory.config.yml` und die CI ein. Danach PR erstellen und mergen.

Einzelne Einstellungen später ändern: **`/configure-factory`**.

## 5. Einmalig auf GitHub

- Ruleset `protect-main` mit Required Checks ([Factory-ADR-029](docs/factory/adr/029-branch-protection-main-ruleset.md))
- Secret `FACTORY_SYNC_TOKEN` für den automatischen Update-PR ([`OPERATING.md`](docs/factory/OPERATING.md) §0.6)
- Secret Scanning und Push Protection einschalten

## 6. Mit der Factory arbeiten

Jede Aufgabe beginnt mit `start-work.sh` und läuft dann über die Skills:

```bash
bash scripts/start-work.sh "<beschreibung>" feature
```

| Skill | Wofür |
|---|---|
| `/requirements` | Spec und Akzeptanzkriterien mit dir zusammen schärfen |
| `/architecture` | Architekturentscheidung als ADR festhalten (bei Bedarf) |
| `/implement` | testgetrieben umsetzen (Red → Green → Refactor) |
| `/bug-fix` | statt `/implement`: vom Fehlerbild zum Fix |
| `/review`, `/test`, `/refactor`, `/security-review` | prüfen, Tests vervollständigen, aufräumen, absichern |
| `/codify` | Learnings zu Regeln machen |
| `/pipeline` | Phase 2 komplett am Stück |
| `/pr-shepherd` | PR bis zum Merge begleiten |

Phase 2 läuft alternativ ohne Interaktion: `bash scripts/run-pipeline.sh <task-id>`.

## Bestehendes Projekt?

`--init` ist nur für leere Repos. Ein bestehendes Projekt übernimmt die Factory-Dateien so:

```bash
FACTORY_DIR=<projekt> bash /tmp/dev-factory-<version>/scripts/factory-sync.sh <version> --adopt
```

Danach `bash scripts/install-hooks.sh` im Projekt ausführen und die Anpassungsstellen anlegen – Details in
[`OPERATING.md`](docs/factory/OPERATING.md) §5.5a.

## Weiterlesen

- [`README.md`](README.md) – was das Repo enthält
- [`docs/factory/FACTORY.md`](docs/factory/FACTORY.md) – Regeln und Pipeline
- [`docs/factory/OPERATING.md`](docs/factory/OPERATING.md) – Betrieb und Automatisierung
