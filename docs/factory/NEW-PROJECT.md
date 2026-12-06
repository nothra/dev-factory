# Neues Projekt mit der Factory aufsetzen

> **Besitzer: Factory** (`bash scripts/checks/ownership-check.sh --list factory`). Anleitung für ein **neues, leeres**
> Projekt-Repo; Entscheidung und Begründung: [Factory-ADR-063](adr/063-factory-eigenes-repo-vendored-manifest.md) D10,
> Nachtrag „Neuprojekt per `--init`" (E51–E58). Ein bestehendes Projekt bindet die Factory anders ein – siehe
> [unten](#bestehende-projekte).

`factory-sync.sh --init <version>` legt in einem leeren Repo die Dateien der Factory-Version, `factory.lock`, die Vorlagen
der Anpassungsstellen und die Git-Hooks an – und committet nichts. Alles Projektspezifische befüllt danach `/setup-project`.

## 1. Voraussetzungen

- **Werkzeuge:** `git`, `gh` (authentifiziert, `gh auth status`), `jq`, `yq`, `curl`, `shasum` oder `sha256sum`, `bash`;
  für die Pipeline zusätzlich die `claude` CLI (Übersicht: [`OPERATING.md`](OPERATING.md) §0.1).
- **Leeres Repo:** auf GitHub **ohne** README, LICENSE und `.gitignore` anlegen und klonen – `--init` verlangt ein
  Wurzelverzeichnis, das außer `.git` nichts enthält (auch keine ignorierte Datei, kein leeres Verzeichnis; unter macOS
  zählt auch ein vom Finder angelegtes `.DS_Store` – dann löschen):

  ```bash
  gh repo create <owner>/<projekt> --private
  git clone https://github.com/<owner>/<projekt>.git
  ```

## 2. Factory-Kopie: Tag der gewünschten Version klonen

Die aufrufende Kopie liefert das Skript, die Vorlagen (`templates/`) und das Quell-Repo (`upstream.repo`). Sie ist ein
Klon **des Tags** der Version, die eingebunden werden soll (Releases: `gh release list -R nothra/dev-factory`):

```bash
git clone --depth 1 --branch <version> https://github.com/nothra/dev-factory.git /tmp/dev-factory-<version>
```

## 3. Aufsetzen: `factory-sync.sh --init`

Im Wurzelverzeichnis des neuen Repos:

```bash
cd <projekt>
bash /tmp/dev-factory-<version>/scripts/factory-sync.sh --init <version>
```

- **Vor jedem Netzzugriff** prüft `--init`: Git-Repo-Wurzelverzeichnis, nicht die Factory-Kopie selbst, kein
  `factory.lock`, außer `.git` leer, jede Vorlage gültig. Jede Verletzung → Exit 1, nichts geschrieben.
- **Danach** wie beim Abholen einer Version: Release-Manifest holen und prüfen, Tag klonen und jede Datei gegen den
  Manifest-Hash prüfen, übernehmen, `.claude/settings.json` und `.gitignore` aus den Fragmenten zusammensetzen,
  zuletzt `factory.lock`. Scheitert ein Schritt oder bricht der Lauf ab, bleibt das Repo leer.
- **Zuletzt** `bash scripts/install-hooks.sh` des neuen Repos. Scheitert er (z. B. gesetztes `core.hooksPath`), endet
  `--init` mit Exit 1 und dem Banner „Bootstrap unvollständig – keine Git-Hooks"; die Dateien bleiben. Ursache beheben,
  dann `bash scripts/install-hooks.sh` nachziehen.

## 4. Erster Commit und Push

```bash
git add -A
git commit -m "chore: factory <version> einbinden"
git push --no-verify -u origin HEAD:main
```

`HEAD:main` statt `main`: so gelingt der Push auch, wenn der lokale Branch anders heißt (älteres `git`,
`init.defaultBranch=master`).

Der pre-commit-Hook läuft beim Commit regulär. `--no-verify` beim Push ist hier **einmalig und nur hier** richtig: der
pre-push-Hook lehnt jeden Push auf `main` ab, das Repo braucht aber einen ersten `main`-Stand, von dem
`scripts/start-work.sh` Branches abzweigt. Ab dem nächsten Schritt läuft jede Änderung über Branch und PR.

## 5. `/setup-project`

Projekt einrichten als erste Task – `start-work.sh` legt Issue, Branch, Worktree und Task-Datei an:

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
  Update-PR: [`OPERATING.md`](OPERATING.md) §0.6.
- **Ruleset `protect-main`** mit Required Checks – einzige serverseitige Durchsetzung der Regeln für `main`
  ([Factory-ADR-029](adr/029-branch-protection-main-ruleset.md), Check-Liste dort); dazu `factory-integrity`
  ([`OPERATING.md`](OPERATING.md) §0.7) und `task-checkboxes` (§0.8).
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

## Bestehende Projekte

`--init` ist nur für leere Repos. Ein bestehendes Projekt holt die Factory-Dateien aus einer Factory-Kopie heraus ab:

```bash
FACTORY_DIR=<projekt> bash <kopie>/scripts/factory-sync.sh <version> [--adopt]
```

Ohne Vorlagen und ohne Hooks – `bash scripts/install-hooks.sh` danach im Projekt selbst ausführen, Anpassungsstellen
selbst anlegen. Details: [`OPERATING.md`](OPERATING.md)
§5.5a.
