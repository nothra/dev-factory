# Quickstart

So bringst du die Development Factory in dein Projekt. Danach arbeitest du jede Aufgabe mit Claude in festen Schritten
ab: Anforderung klären, umsetzen, prüfen, mergen.

> **Die Factory ist für Claude Code gebaut** und läuft heute nur damit. Sie von diesem Werkzeug unabhängig zu machen, ist
> eine mögliche Weiterentwicklung.

Du hast schon ein Projekt mit Code? Dann lies nach Schritt 1 bei [Bestehendes Projekt](#bestehendes-projekt) weiter.

## 1. Was du brauchst

| Werkzeug | Prüfen | Hinweis |
|---|---|---|
| [Claude Code](https://claude.com/claude-code) | `claude --version` | aktuelle Version, angemeldet |
| [GitHub CLI](https://cli.github.com) | `gh auth status` | angemeldet |
| `git`, `curl`, `jq` | `jq --version` | |
| [`yq` von mikefarah](https://github.com/mikefarah/yq) | `yq --version` | Version 4; das gleichnamige Python-Werkzeug geht nicht |

Auf dem Mac installierst du die fehlenden Werkzeuge mit `brew install gh jq yq`.

**Privates Repo?** Dann brauchst du einen bezahlten GitHub-Tarif (z. B. Pro oder Team). Mit GitHub Free lassen sich der
Schutz von `main` und die automatischen Updates aus Schritt 5 nur in öffentlichen Repos einrichten.

## 2. Factory in ein neues Projekt holen

Lege ein leeres Repo an, ohne README, Lizenz und `.gitignore`. Ersetze `<owner>` und `<projekt>`:

```bash
gh repo create <owner>/<projekt> --private
gh repo clone <owner>/<projekt>
cd <projekt>
```

Hole die neueste Version der Factory und richte sie ein:

```bash
VERSION=$(gh release view -R nothra/dev-factory --json tagName -q .tagName)
git clone --depth 1 --branch "$VERSION" https://github.com/nothra/dev-factory.git "/tmp/dev-factory-$VERSION"
bash "/tmp/dev-factory-$VERSION/scripts/factory-sync.sh" --init "$VERSION"
```

Speichere den ersten Stand:

```bash
git add -A
git commit -m "chore: factory $VERSION einbinden"
git push --no-verify -u origin HEAD:main
```

`--no-verify` brauchst du nur dieses eine Mal. Danach läuft jede Änderung über einen Pull Request.

## 3. Projekt einrichten mit `/setup-project`

```bash
bash scripts/start-work.sh "projekt einrichten" chore
```

Das Skript legt Issue, Branch und Pull Request an und dazu einen eigenen Arbeitsordner. Den Pfad zeigt es am Ende an.
Öffne Claude Code in diesem Ordner und gib ein:

```
/setup-project
```

Claude fragt dich nach deinem Projekt und trägt die Antworten in die Factory-Dateien ein, auch die Befehle für Lint und
Tests **deines Projekts** (`commands.lint` und `commands.test` in `factory.config.yml`). Danach den Pull Request fertigstellen und mergen.

## 4. Die erste Aufgabe

Starte jede Aufgabe so und öffne Claude Code wieder im angezeigten Ordner:

```bash
bash scripts/start-work.sh "<was du bauen willst>" feature
```

Dann gehst du die Skills der Reihe nach durch, jeweils mit der Issue-Nummer, zum Beispiel `/requirements 42`:

| Skill | Was passiert |
|---|---|
| `/requirements` | Claude klärt mit dir, was genau gebaut werden soll |
| `/implement` | Claude schreibt Tests und Code (bei einem Fehler stattdessen `/bug-fix`) |
| `/review` | unabhängige Agenten prüfen die Änderung |
| `/test` | fehlende Tests kommen dazu |
| `/refactor` | der Code wird aufgeräumt |
| `/security-review` | ein Agent sucht Sicherheitslücken |
| `/codify` | Gelerntes wird als Regel festgehalten |
| `/pr-shepherd` | der Pull Request wird bis zum Merge begleitet |

**Lieber automatisch?** Nach `/requirements` erledigt dieser Befehl alles von `/implement` bis `/codify`:

```bash
bash scripts/run-pipeline.sh <issue-nummer>
```

## 5. Einmal auf GitHub einstellen

Diese Einstellungen machst du von Hand. Die Anleitung steht jeweils hinter dem Link:

- **`main` schützen**, damit nur geprüfte Änderungen hineinkommen:
  [Ruleset `protect-main`](docs/factory/NEW-PROJECT.md#6-menschliche-schritte-secret-und-ruleset)
- **Automatische Updates**, damit neue Factory-Versionen als Pull Request ankommen:
  [Token `FACTORY_SYNC_TOKEN`](docs/factory/OPERATING.md#06-update-workflow-token-factory_sync_token-je-konsumenten-repo)

Kommt ein Update, sagt dir der [`CHANGELOG`](CHANGELOG.md) unter „Für Konsumenten zu tun", ob du etwas tun musst.

## Bestehendes Projekt

Committe zuerst deinen aktuellen Stand. Hole dann im Ordner deines Projekts die Factory:

```bash
git switch -c chore/factory-einbinden
VERSION=$(gh release view -R nothra/dev-factory --json tagName -q .tagName)
FACTORY="/tmp/dev-factory-$VERSION"
git clone --depth 1 --branch "$VERSION" https://github.com/nothra/dev-factory.git "$FACTORY"
```

Bereite die Dateien vor, die deinem Projekt gehören. Vorhandene Dateien bleiben dabei erhalten:

```bash
touch .gitignore && cp .gitignore .gitignore.project
mkdir -p .claude && [ -f .claude/settings.json ] && cp .claude/settings.json .claude/settings.project.json
cp "$FACTORY/factory.defaults.yml" .
cp -Rn "$FACTORY/templates/." .
```

Richte die Factory ein und speichere den Stand:

```bash
FACTORY_DIR="$PWD" bash "$FACTORY/scripts/factory-sync.sh" "$VERSION"
bash scripts/install-hooks.sh
git add -A
git commit -m "chore: factory $VERSION einbinden"
git push -u origin HEAD
```

- **Bricht `factory-sync.sh` ab?** Dann gibt es bei dir schon andere Dateien mit gleichem Namen; das Skript listet sie auf.
  Mit `--adopt` am Ende des Befehls **überschreibt** es sie.
- **Hattest du schon eine `CLAUDE.md`?** Dann ergänze darin die zwei Zeilen `@docs/factory/FACTORY.md` und
  `@docs/factory/PROJECT-CONTEXT.md`, damit Claude die Regeln der Factory kennt.

Öffne einen Pull Request, merge ihn und mach bei [Schritt 3](#3-projekt-einrichten-mit-setup-project) weiter.

## Mehr erfahren

- [`README.md`](README.md): was die Factory enthält
- [`docs/factory/NEW-PROJECT.md`](docs/factory/NEW-PROJECT.md): die Einrichtung in allen Einzelheiten
- [`docs/factory/OPERATING.md`](docs/factory/OPERATING.md): Betrieb und Automatik
