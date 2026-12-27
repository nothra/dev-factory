# Die Factory in ein Projekt einbinden

> **Besitzer: Factory** (`bash scripts/checks/ownership-check.sh --list factory`). Anleitung für neue **und** bestehende
> Projekte; Entscheidung und Begründung: [Factory-ADR-063](adr/063-factory-eigenes-repo-vendored-manifest.md) D10,
> Nachtrag „Neuprojekt per `--init`" (E51–E58) und Abholen (E1–E4).

Es gibt zwei gleichwertige Wege. Sie unterscheiden sich nur in den Schritten 3 und 4, alles andere ist gleich:

| | Weg A: Neues Projekt | Weg B: Bestehendes Projekt |
|---|---|---|
| **Ausgangslage** | leeres Repo | Repo mit eigenem Inhalt |
| **Aufruf** | `factory-sync.sh --init <version>` | `factory-sync.sh <version> [--adopt]` |
| **Vorlagen der Anpassungsstellen** | legt `--init` an | kopierst du vorher, vorhandene Dateien bleiben |
| **Git-Hooks** | installiert `--init` | `bash scripts/install-hooks.sh` |
| **Erster Stand** | direkt auf `main` | Branch und Pull Request |

Am Ende liegen in beiden Fällen die Dateien der Factory-Version, `factory.lock`, die Anpassungsstellen und die Git-Hooks im
Projekt. Das Skript committet nichts. Alles Projektspezifische befüllt danach `/setup-project`.

## 1. Voraussetzungen

### Werkzeuge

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

`bash`, `curl` und `shasum` (oder `sha256sum`) nutzt die Factory auch; sie sind auf macOS und den meisten Linux-Systemen schon da.
Aktuell muss Claude Code sein, weil die Pipeline die Modelle aus `factory.defaults.yml` → `model_tiers` nutzt und eine alte
Version neue Modelle nicht kennt.

### Repo

> **Öffentlich sichtbar:** Findet ein Skill in deinem Projekt etwas zur Factory, etwa einen Fehler, eine Verbesserung oder
> ein Learning, legt er dafür ein Issue im öffentlichen Repo `nothra/dev-factory` an, auch aus einem privaten Projekt. Damit werden unter
> anderem der Name deines Repos und die Beschreibung des Funds öffentlich. Das lässt sich nicht abschalten.
> **Mit dem Einbinden der Factory erklärst du dich damit einverstanden.** Lies vorher, was genau sichtbar wird: [`git-workflow.md` → „Fund-Ablage: Factory oder Projekt"](guidelines/git-workflow.md).

- **GitHub-Tarif:** Ruleset und Environment-Secret (Schritt 6) gibt es in privaten Repos nur mit einem bezahlten Tarif
  (z. B. Pro oder Team), in öffentlichen Repos auch mit GitHub Free.
- **Weg A – leeres Repo:** auf GitHub **ohne** README, LICENSE und `.gitignore` anlegen und klonen. `--init` verlangt ein
  Wurzelverzeichnis, das außer `.git` nichts enthält (auch keine ignorierte Datei, kein leeres Verzeichnis; unter macOS
  zählt auch ein vom Finder angelegtes `.DS_Store` – dann löschen):

  ```bash
  gh repo create <owner>/<projekt> --private
  git clone https://github.com/<owner>/<projekt>.git
  ```

- **Weg B – sauberer Stand:** alle eigenen Änderungen committet, `main` aktuell, noch kein `factory.lock` im Repo.

## 2. Factory-Kopie: Tag der gewünschten Version klonen

Die aufrufende Kopie liefert das Skript, die Vorlagen (`templates/`) und das Quell-Repo (`upstream.repo`). Sie ist ein
Klon **des Tags** der Version, die eingebunden werden soll (Releases: `gh release list -R nothra/dev-factory`):

```bash
VERSION=<version>
FACTORY="$(mktemp -d)/dev-factory-$VERSION"
git clone --depth 1 --branch "$VERSION" https://github.com/nothra/dev-factory.git "$FACTORY"
```

Die folgenden Schritte nutzen `$VERSION` und `$FACTORY` im selben Terminal.

## 3. Factory einbinden

### Weg A: Neues Projekt

Im Wurzelverzeichnis des neuen Repos:

```bash
cd <projekt>
bash "$FACTORY/scripts/factory-sync.sh" --init "$VERSION"
```

- **Vor jedem Netzzugriff** prüft `--init`: Git-Repo-Wurzelverzeichnis, nicht die Factory-Kopie selbst, kein
  `factory.lock`, außer `.git` leer, jede Vorlage gültig. Jede Verletzung → Exit 1, nichts geschrieben.
- **Danach** wie beim Abholen einer Version: Release-Manifest holen und prüfen, Tag klonen und jede Datei gegen den
  Manifest-Hash prüfen, übernehmen, `.claude/settings.json` und `.gitignore` aus den Fragmenten zusammensetzen,
  zuletzt `factory.lock`. Scheitert ein Schritt oder bricht der Lauf ab, bleibt das Repo leer.
- **Zuletzt** `bash scripts/install-hooks.sh` des neuen Repos. Scheitert er (z. B. gesetztes `core.hooksPath`), endet
  `--init` mit Exit 1 und dem Banner „Bootstrap unvollständig – keine Git-Hooks"; die Dateien bleiben. Ursache beheben,
  dann `bash scripts/install-hooks.sh` nachziehen.

### Weg B: Bestehendes Projekt

Im Wurzelverzeichnis des Projekts, auf einem eigenen Branch:

```bash
cd <projekt>
git switch -c chore/factory-einbinden
```

**Vorbereiten:** Das Abholen braucht `factory.defaults.yml` (daraus liest es das Quell-Repo `upstream.repo`) und die beiden
Projekt-Fragmente `.gitignore.project` und `.claude/settings.project.json`; ohne sie bricht es ab. Der Block übernimmt deine
`.gitignore` und deine Claude-Einstellungen in die Fragmente und legt die übrigen Vorlagen dazu. `cp -n` überschreibt keine
vorhandene Datei. Führst du schon eine `.gitignore`, ergänze `.env.local` im Fragment, falls der Eintrag fehlt:

```bash
[ -f .gitignore ] && cp .gitignore .gitignore.project
mkdir -p .claude && [ -f .claude/settings.json ] && cp .claude/settings.json .claude/settings.project.json
cp "$FACTORY/factory.defaults.yml" .
cp -Rn "$FACTORY/templates/." .
```

**Abholen und Hooks installieren:**

```bash
FACTORY_DIR="$PWD" bash "$FACTORY/scripts/factory-sync.sh" "$VERSION" &&
  bash scripts/install-hooks.sh
```

- **Gleichnamige Dateien:** Weicht eine Datei des Projekts von der gleichnamigen Factory-Datei ab, bricht das Abholen mit einer
  Liste ab und schreibt nichts. Eigene Inhalte zuerst sichern oder umbenennen, dann `--adopt` hinter `"$VERSION"` setzen und
  den ganzen Block noch einmal ausführen: das **überschreibt** die gelisteten Dateien. `--adopt` gilt nur für dieses erste Mal; sobald `factory.lock`
  existiert, lehnt das Skript es ab.
- **Zusammengesetzte Dateien:** `.gitignore` und `.claude/settings.json` entstehen neu aus Factory- und Projekt-Fragment.
  Eigene Einträge gehören ab jetzt in die Fragmente ([`OPERATING.md`](OPERATING.md) §5.5). Die Freigaben für Claude aus
  `.claude/settings.factory.json` (z. B. `gh pr merge`) kommen hinzu; was du nicht willst, sperrt ein `deny`-Eintrag in
  `.claude/settings.project.json`.
- **Vorhandene `CLAUDE.md`:** `@docs/factory/FACTORY.md` und `@docs/factory/PROJECT-CONTEXT.md` als eigene Zeilen ergänzen,
  sonst kennt Claude die Regeln der Factory nicht.
- **Vorhandene CI:** Heißt dein Workflow nicht `.github/workflows/ci.yml`, liegt die Vorlage jetzt zusätzlich im Repo. In
  Schritt 5 beide zusammenführen.
- **Eigene Hooks:** `install-hooks.sh` bricht ab, wenn `core.hooksPath` gesetzt ist (z. B. durch husky). Vorhandene Hooks `pre-commit`,
  `pre-push` und `commit-msg` in `.git/hooks` **ersetzt** es mit einer Warnung, aber ohne Sicherung; eigene vorher kopieren.

## 4. Erster Commit und Push

### Weg A: Neues Projekt

```bash
git add -A
git commit -m "chore: factory $VERSION einbinden"
git push --no-verify -u origin HEAD:main
```

`HEAD:main` statt `main`: so gelingt der Push auch, wenn der lokale Branch anders heißt (älteres `git`,
`init.defaultBranch=master`).

Der pre-commit-Hook läuft beim Commit regulär. `--no-verify` beim Push ist hier **einmalig und nur hier** richtig: der
pre-push-Hook lehnt jeden Push auf `main` ab, das Repo braucht aber einen ersten `main`-Stand, von dem
`scripts/start-work.sh` Branches abzweigt. Ab dem nächsten Schritt läuft jede Änderung über Branch und PR.

### Weg B: Bestehendes Projekt

**Vor dem Commit** prüfen, ob Ignore-Muster des Projekts nötige Dateien ausschließen: übernommene Dateien, `factory.lock`,
`.claude/settings.json` und die Anpassungsstellen. `git add` lässt sie sonst ohne Hinweis weg: Mit `.claude/` fehlen die
Skills in jedem Klon und Worktree, ohne `.claude/settings.json` wird `factory-integrity` in CI rot, ohne `factory.lock`
prüft das Integritäts-Gate nichts. Der Befehl darf nichts ausgeben:

```bash
{ echo factory.lock; echo .claude/settings.json
  jq -r '.files[].path' factory.lock
  grep -v '^#' scripts/checks/customization-points.txt; } | git check-ignore --stdin
```

Gibt er Dateien aus, zeigt `git check-ignore -v <datei>` die Fundstelle des Musters. Das Muster aus
`.gitignore.project` enger fassen (z. B. `.claude/settings.local.json` statt `.claude/`; die Datei enthält persönliche
Einstellungen und gehört nie ins Repo) oder entfernen,
`bash scripts/factory-sync.sh --compose` ausführen und erneut prüfen. Danach:

```bash
git add -A
git commit -m "chore: factory $VERSION einbinden"
git push -u origin HEAD
ISSUE=$(gh issue create --title "Development Factory einbinden" --body "Version $VERSION") &&
  gh pr create --title "chore: factory $VERSION einbinden" --body "Closes #${ISSUE##*/}"
```

Beide Hooks laufen regulär, `--no-verify` ist hier nicht nötig. Das Issue braucht der PR, weil der mitgelieferte Check
`pr-closes-issue` ein `Closes #<nr>` verlangt. Den PR mergen, bevor es weitergeht: `scripts/start-work.sh`
zweigt neue Branches von `main` ab.

## 5. `/setup-project`

Ab hier sind beide Wege gleich. Projekt einrichten als erste Task – `start-work.sh` legt Issue, Branch, Worktree und
Task-Datei an:

```bash
bash scripts/start-work.sh "projekt einrichten" chore
```

Im Worktree Claude Code öffnen und `/setup-project` ausführen: es befüllt die `{{…}}`-Platzhalter in
`docs/factory/PROJECT-CONTEXT.md`, `CLAUDE.md` und `README.md` und ersetzt die Platzhalter-Kommandos in
`factory.config.yml` → `commands.*` (und gleichlautend in `.github/workflows/ci.yml`) durch die des Stacks. Danach PR
erstellen und mergen – der PR-Lauf bringt die CI-Jobs zum ersten Mal hervor, die der nächste Schritt als Required Checks
einträgt.

## 6. Menschliche Schritte: Secret und Ruleset

Nicht automatisiert, je Repo einmal:

- **Secret `FACTORY_SYNC_TOKEN`** im Environment `factory-update` (nicht als Repository-Secret) für den täglichen
  Update-PR: [`OPERATING.md`](OPERATING.md) §0.3.
- **Ruleset `protect-main`** mit Required Checks – einzige serverseitige Durchsetzung der Regeln für `main`
  ([Factory-ADR-029](adr/029-branch-protection-main-ruleset.md), Check-Liste dort); dazu `factory-integrity`
  ([`OPERATING.md`](OPERATING.md) §0.4) und `task-checkboxes` (§0.5).
- **Secret Scanning und Push Protection** einschalten (Repo → Settings → Advanced Security) – serverseitige Rückfallebene
  für das umgehbare lokale pre-commit-Gate (`--no-verify`, zweiter Klon): GitHub lehnt einen Push mit erkennbarem Token
  ab und meldet Funde in der Historie. Bei öffentlichen Repos meist schon aktiv und kostenlos, bei privaten Repos ggf.
  kostenpflichtig (GitHub Secret Protection). Selbst gewählte Passwörter erkennt es nur mit eingeschalteten Mustern ohne
  Anbieter („non-provider patterns"); dafür bleibt das lokale Gate maßgeblich.

## 7. Weitere Tasks

Nach dem Einrichten beginnt jede weitere Arbeit ebenso mit einem Issue und `start-work.sh` (Pipeline-Übersicht:
[`FACTORY.md`](FACTORY.md)):

```bash
bash scripts/start-work.sh "<beschreibung der ersten task>" feature
```
