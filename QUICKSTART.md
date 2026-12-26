# Quickstart: die Factory in ein eigenes Projekt einbinden

In wenigen Schritten vom leeren Repo zur ersten Task mit der Development Factory. Die ausführliche Fassung mit allen
Prüfungen und Sonderfällen steht in [`docs/factory/NEW-PROJECT.md`](docs/factory/NEW-PROJECT.md).

> **Für Claude Code gebaut.** Die Pipeline-Schritte sind Claude-Code-Skills, Review und Security-Prüfung laufen in
> Claude-Code-Sub-Agenten, die Automatik ruft die `claude` CLI auf. Andere Agenten-Harnesses werden heute nicht
> unterstützt; die Unabhängigkeit vom Harness ist eine mögliche Weiterentwicklung.

## 1. Voraussetzungen

- [Claude Code](https://claude.com/claude-code) mit der `claude` CLI, angemeldet und aktuell: die Pipeline nutzt die
  Modelle aus `factory.defaults.yml` → `model_tiers`, und ohne Sub-Agenten laufen `/review` und `/security-review` nicht
- `git`, `bash`, `curl`, `jq`, `shasum` oder `sha256sum`
- `yq` in Version 4 von [mikefarah/yq](https://github.com/mikefarah/yq) (macOS: `brew install yq`) – das gleichnamige
  Python-Werkzeug hat eine andere Syntax und funktioniert nicht
- `gh`, angemeldet (`gh auth status`)
- für ein neues Projekt ein **leeres** GitHub-Repo – ohne README, LICENSE und `.gitignore`; für ein vorhandenes siehe
  [Bestehendes Projekt?](#bestehendes-projekt)
- für ein **privates** Repo ein kostenpflichtiger GitHub-Tarif (z. B. Pro oder Team): Mit GitHub Free fehlen dort das
  Ruleset für `main` und das Environment-Secret für den Update-PR (Schritt 5); öffentliche Repos haben beides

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
trägt Lint- und Test-Kommandos in `factory.config.yml` und die CI ein (`commands.test` ist die Test-Suite **deines
Projekts**, nicht die der Factory). Danach den PR fertigstellen und mergen.

Einzelne Einstellungen später ändern: **`/configure-factory`**.

## 5. Einmalig auf GitHub

- Ruleset `protect-main` mit Required Checks ([Factory-ADR-029](docs/factory/adr/029-branch-protection-main-ruleset.md))
- Secret `FACTORY_SYNC_TOKEN` im Environment `factory-update` (nicht als Repository-Secret) für den automatischen
  Update-PR ([`OPERATING.md`](docs/factory/OPERATING.md) §0.6)
- Secret Scanning und Push Protection einschalten

## 6. Mit der Factory arbeiten

Jede Aufgabe beginnt mit `start-work.sh` und läuft dann im angelegten Worktree über die Skills, jeweils mit der
Task-ID (z. B. `/requirements 42`):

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

Ab `/implement` geht es auch ohne Interaktion: `bash scripts/run-pipeline.sh <task-id>`. Voraussetzung ist die Spec aus
`/requirements`, sonst bricht der Lauf ab.

**Neue Factory-Version:** Den Update-PR prüfen und mergen; was zu tun ist, steht im [`CHANGELOG.md`](CHANGELOG.md)
je Version unter „Für Konsumenten zu tun".

## Bestehendes Projekt?

`--init` ist nur für leere Repos. Ein bestehendes Projekt klont die Version wie in Schritt 2 und übernimmt die
Factory-Dateien so:

```bash
FACTORY_DIR=<projekt> bash /tmp/dev-factory-<version>/scripts/factory-sync.sh <version>
```

Liegen am selben Pfad schon abweichende Dateien, bricht das Skript ab und listet sie. Mit `--adopt` am Ende
**überschreibt** es sie – vorher den Stand committen.

Danach `bash scripts/install-hooks.sh` im Projekt ausführen und die Anpassungsstellen anlegen – Details in
[`OPERATING.md`](docs/factory/OPERATING.md) §5.5a.

## Weiterlesen

- [`README.md`](README.md) – was das Repo enthält
- [`docs/factory/FACTORY.md`](docs/factory/FACTORY.md) – Regeln und Pipeline
- [`docs/factory/OPERATING.md`](docs/factory/OPERATING.md) – Betrieb und Automatisierung
