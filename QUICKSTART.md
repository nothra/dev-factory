# Quickstart

So bringst du die Development Factory in dein Projekt. Danach arbeitest du jede Aufgabe mit Claude in festen Schritten
ab: Anforderung klären, umsetzen, prüfen, mergen.

> **Die Factory ist für Claude Code gebaut** und läuft heute nur damit. Sie von diesem Werkzeug unabhängig zu machen, ist
> eine mögliche Weiterentwicklung.

Es gibt zwei Wege: Du startest ein **neues Projekt** (Weg A) oder holst die Factory in ein **bestehendes Projekt** (Weg B).
Beide führen zum selben Ergebnis und unterscheiden sich nur in Schritt 3.

## 1. Was du brauchst

Du brauchst einen Mac oder Linux-Rechner, ein GitHub-Konto und diese Werkzeuge:

| Werkzeug | Wofür | Installieren auf dem Mac |
|---|---|---|
| [Claude Code](https://code.claude.com/docs/en/setup) (`claude`) | führt die Skills aus, z. B. `/setup-project` | `brew install --cask claude-code` |
| [GitHub CLI](https://github.com/cli/cli#installation) (`gh`) | legt Issues und Pull Requests an | `brew install gh` |
| [Git](https://git-scm.com/downloads) (`git`) | verwaltet Branches und Commits | `brew install git` |
| [jq](https://jqlang.org/download/) (`jq`) | liest JSON-Dateien der Factory | `brew install jq` |
| [yq](https://github.com/mikefarah/yq#install) (`yq`) | liest die Einstellungen der Factory | `brew install yq` |

Unter Linux führt der Link beim Namen zur Installation. Melde dich danach einmal an: bei GitHub mit `gh auth login`, bei
Claude Code beim ersten Start von `claude`. Hast du Claude Code schon, bring es auf den neuesten Stand.

Prüfe, ob alles da ist. Jeder Befehl muss ohne Fehler antworten:

```bash
claude --version
gh auth status
git --version
jq --version
yq --version
```

Bei `yq` müssen `mikefarah` und Version 4 in der Ausgabe stehen. Es gibt ein anderes Werkzeug mit demselben Namen, das nicht
funktioniert.

**Privates Repo?** Dann brauchst du einen bezahlten GitHub-Tarif (z. B. Pro oder Team). Mit GitHub Free lassen sich der
Schutz von `main` und die automatischen Updates aus Schritt 6 nur in öffentlichen Repos einrichten.

## 2. Factory herunterladen

Das lädt die neueste Version in einen temporären Ordner. Bleib danach im selben Terminal, die nächsten Schritte nutzen
`$VERSION` und `$FACTORY`:

```bash
VERSION=$(gh release view -R nothra/dev-factory --json tagName -q .tagName)
FACTORY="$(mktemp -d)/dev-factory-$VERSION"
git clone --depth 1 --branch "$VERSION" https://github.com/nothra/dev-factory.git "$FACTORY"
```

## 3. Factory einbinden

> **Öffentlich sichtbar:** Findet ein Skill in deinem Projekt etwas zur Factory, etwa einen Fehler, eine Verbesserung oder
> ein Learning, legt er dafür ein Issue im öffentlichen Repo `nothra/dev-factory` an, auch aus einem privaten Projekt. Damit werden unter
> anderem der Name deines Repos und die Beschreibung des Funds öffentlich. Das lässt sich nicht abschalten.
> **Mit dem Einbinden der Factory erklärst du dich damit einverstanden.** Was genau sichtbar wird:
> [`git-workflow.md` → „Fund-Ablage: Factory oder Projekt"](docs/factory/guidelines/git-workflow.md).

| | Weg A: Neues Projekt | Weg B: Bestehendes Projekt |
|---|---|---|
| **Wann** | du fängst bei null an | du hast schon ein Repo mit Inhalt |
| **Ergebnis** | erster Stand auf `main` | Pull Request in deinem Repo |

### Weg A: Neues Projekt

1. Lege ein leeres Repo an, ohne README, Lizenz und `.gitignore`. Ersetze `<owner>` und `<projekt>`:

```bash
gh repo create <owner>/<projekt> --private
gh repo clone <owner>/<projekt>
cd <projekt>
```

2. Richte die Factory ein:

```bash
bash "$FACTORY/scripts/factory-sync.sh" --init "$VERSION"
```

3. Speichere den ersten Stand. `--no-verify` brauchst du nur dieses eine Mal:

```bash
git add -A
git commit -m "chore: factory $VERSION einbinden"
git push --no-verify -u origin HEAD:main
```

Weiter mit [Schritt 4](#4-projekt-einrichten-mit-setup-project).

### Weg B: Bestehendes Projekt

1. Committe deinen aktuellen Stand, wechsle in den Ordner deines Projekts und lege einen Branch an:

```bash
git switch -c chore/factory-einbinden
```

2. Bereite die Dateien vor, die deinem Projekt gehören. Was du schon hast, bleibt erhalten.
   Führst du schon eine `.gitignore`, ergänze danach `.env.local` in `.gitignore.project`, falls der Eintrag fehlt:

```bash
[ -f .gitignore ] && cp .gitignore .gitignore.project
mkdir -p .claude && [ -f .claude/settings.json ] && cp .claude/settings.json .claude/settings.project.json
cp "$FACTORY/factory.defaults.yml" .
cp -Rn "$FACTORY/templates/." .
```

3. Richte die Factory ein. Achtung: Der zweite Befehl ersetzt vorhandene Git-Hooks (`pre-commit`, `pre-push`, `commit-msg`)
   ohne Sicherung. Kopiere eigene vorher aus `.git/hooks`:

```bash
FACTORY_DIR="$PWD" bash "$FACTORY/scripts/factory-sync.sh" "$VERSION" &&
  bash scripts/install-hooks.sh
```

Bricht der erste Befehl ab, gibt es bei dir meist schon andere Dateien mit gleichem Namen; er listet sie auf. Sichere sie, setze
`--adopt` hinter `"$VERSION"` und führe den ganzen Block noch einmal aus. `--adopt` **überschreibt** die Dateien. Bricht der zweite Befehl ab, verwaltet ein anderes Werkzeug wie husky deine Hooks
(`core.hooksPath`); die Meldung nennt die Auswege.

4. Hattest du schon eine `CLAUDE.md`? Dann ergänze darin diese zwei Zeilen, damit Claude die Regeln der Factory kennt:

```
@docs/factory/FACTORY.md
@docs/factory/PROJECT-CONTEXT.md
```

5. Prüfe, ob deine `.gitignore` nötige Dateien ausschließt. Der Befehl darf nichts ausgeben:

```bash
{ echo factory.lock; echo .claude/settings.json
  jq -r '.files[].path' factory.lock
  grep -v '^#' scripts/checks/customization-points.txt; } | git check-ignore --stdin
```

Gibt er Dateien aus, zeigt `git check-ignore -v <datei>` das störende Muster, zum Beispiel `.claude/`. Ersetze es in
`.gitignore.project` durch ein engeres, hier `.claude/settings.local.json` (persönliche Einstellungen,
nie committen), führe `bash scripts/factory-sync.sh --compose` aus und prüfe noch einmal.

6. Speichere den Stand, lege ein Issue an, öffne den Pull Request und merge ihn. Der Pull Request muss ein Issue schließen,
   sonst wird eine Prüfung der Factory rot:

```bash
git add -A
git commit -m "chore: factory $VERSION einbinden"
git push -u origin HEAD
ISSUE=$(gh issue create --title "Development Factory einbinden" --body "Version $VERSION") &&
  gh pr create --title "chore: factory $VERSION einbinden" --body "Closes #${ISSUE##*/}"
```

Weiter mit [Schritt 4](#4-projekt-einrichten-mit-setup-project).

## 4. Projekt einrichten mit `/setup-project`

Ab hier ist alles für beide Wege gleich. Starte im Ordner deines Projekts:

```bash
bash scripts/start-work.sh "projekt einrichten" chore
```

Das Skript legt Issue, Branch und Pull Request an und dazu einen eigenen Arbeitsordner. Den Pfad zeigt es am Ende an.
Öffne Claude Code in diesem Ordner und gib ein:

```
/setup-project
```

Claude fragt dich nach deinem Projekt und trägt die Antworten in die Factory-Dateien ein, auch die Befehle für Lint und
Tests **deines Projekts** (`commands.lint` und `commands.test` in `factory.config.yml`). Danach den
Pull Request fertigstellen und mergen.

## 5. Die erste Aufgabe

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

## 6. Einmal auf GitHub einstellen

Diese Einstellungen machst du von Hand. Die Anleitung steht jeweils hinter dem Link:

- **`main` schützen**, damit nur geprüfte Änderungen hineinkommen:
  [Ruleset `protect-main`](docs/factory/INSTALL.md#6-menschliche-schritte-secret-und-ruleset)
- **Automatische Updates**, damit neue Factory-Versionen als Pull Request ankommen:
  [Token `FACTORY_SYNC_TOKEN`](docs/factory/OPERATING.md#03-update-workflow-token-factory_sync_token-je-konsumenten-repo)

Kommt ein Update, sagt dir der [`CHANGELOG`](CHANGELOG.md) unter „Für Konsumenten zu tun", ob du etwas tun musst.

## Mehr erfahren

- [`README.md`](README.md): was die Factory enthält
- [`docs/factory/INSTALL.md`](docs/factory/INSTALL.md): die Einrichtung in allen Einzelheiten
- [`docs/factory/OPERATING.md`](docs/factory/OPERATING.md): Betrieb und Automatik
