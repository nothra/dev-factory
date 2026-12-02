# Security Review: Task 55

> Geprüft: `git diff origin/main` (Commits bis `6099061` plus uncommittete Runde-3-Änderungen), statisch.
> Keine Suite, kein Docker, kein Netzwerk ausgeführt. Zeilennummern beziehen sich auf den Arbeitsstand.
> Threat Surface: lokales Entwickler-Werkzeug (Gate, pre-push-Hook, Preflight) plus öffentliche CI ohne Secrets.
> Wer Umgebungsvariablen oder Repo-Inhalt kontrolliert, führt ohnehin Code als Entwickler aus. Beide gelten darum
> als vertrauenswürdige Eingaben, so wie bei `pre-push.d/` und `commands.*` heute schon.

## Kritische Findings (Blocker)

– keine –

## Wichtige Findings

– keine –

## Hinweise

- [ ] [Docker-Härtung / Defense in Depth] `scripts/project/lib/selftest-container.sh:191`: `docker run -i --rm --init --name …` läuft mit Standard-Netzwerk und Standard-Capabilities. Die Suiten brauchen zur Laufzeit kein Netz: `curl`/`wget` sind in den Tests gestubbt (z. B. `scripts/checks/tests/run-tests.sh:375`, `:5253`), und `gh` fehlt im Image. Schon gut gelöst ist: kein Bind-Mount, kein Docker-Socket, kein `--privileged`, ein unprivilegierter Benutzer `tester` (Dockerfile:21-24) und `--rm`. **Empfehlung:** `--network none --cap-drop ALL --security-opt no-new-privileges` ergänzen. Das muss mit einem echten Container-Lauf zusammen mit dem offenen Nachtest AK-B6 belegt werden, denn die Prüfung hier ist rein statisch. **Im Scope (optional).** Ohne Umsetzung: B → `docs/project/kleinfunde.md` (projekteigene Datei).
- [ ] [CI / Credential-Hygiene] `.github/workflows/ci.yml:48` und `:66`: Die neuen Jobs `shell-changes` und `factory-self-test-macos` checken mit dem Default `persist-credentials: true` aus. Das `GITHUB_TOKEN` liegt danach in `.git/config`, während im macOS-Job ungepinnter Fremdcode läuft (`brew install yq`, `:74`) und die PR-Suite. Das Risiko ist gering: Workflow-weit gilt `permissions: contents: read` (`:14-15`), der Trigger ist `pull_request` und nicht `pull_request_target`, und es gibt keine Secrets. `factory-ci.yml` setzt laut ADR-063 (Z. 567) bereits `persist-credentials: false`. **Empfehlung:** `with: persist-credentials: false` in beiden neuen Jobs setzen. `shell-changes` braucht nach dem Checkout mit `fetch-depth: 0` keine Credentials mehr. **Im Scope (optional, zwei Zeilen).**
- [ ] [Supply Chain] `.github/workflows/ci.yml:74`: `brew install yq` ist nicht gepinnt. Das ist die bewusst dokumentierte Ausnahme ADR-067 §6. Das Risiko ist vertretbar: kein Required Check, nur Lesezugriff, keine Secrets, `pull_request`. Ein kompromittiertes Paket könnte allenfalls das Job-Ergebnis verfälschen, und der Job ist ohnehin nur ein Hinweis. **Kein Handlungsbedarf** über den Hinweis oben hinaus.
- [ ] [Supply Chain] `scripts/project/container/Dockerfile:11`: Die apt-Pakete sind nicht versionsgepinnt. Das Basis-Image ist per Digest gepinnt (`:7`), und yq kommt nur über den verifizierten Seam (`:15-16`). Weil der Image-Tag ein Inhalts-Hash ist (`selftest-container.sh:78-82`), wird der Paketstand beim ersten Bau eingefroren und nicht still aktualisiert. Für ein lokales, nicht exponiertes Test-Image ist das akzeptabel. **Kein Handlungsbedarf.**
- [ ] [Supply Chain] `scripts/install-yq.sh:44`: Der arm64-Pin ist Trust-on-First-Use aus der veröffentlichten `checksums`-Datei vom 2026-12-01. Er ist damit schwächer verankert als der amd64-Pin aus einem verifizierten CI-Lauf, und genau so steht es in ADR-067 §5 und im Skriptkopf (`:29-31`). Fail-closed bleibt erhalten: Eine unbekannte Architektur bricht ab (`select_linux_artifact`, `:144-160`), und beide Pins stehen als unabhängiges Orakel in der Suite. **Kein Handlungsbedarf.**
- [ ] [Datenfluss] `scripts/project/lib/selftest-container.sh:114-120` und `:190`: Neben den getrackten Dateien gehen auch ungetrackte, nicht ignorierte Dateien des Worktrees per `tar` über stdin in den Container. Das ist so gewollt, denn es bildet den Arbeitsstand ab. Die Prüfung dazu:
  - Die Daten landen nur im `--rm`-Container in der lokalen VM, **nicht im Image**. Der Build-Kontext sind genau `Dockerfile` und `install-yq.sh` (`:99-110`).
  - Symlinks werden als Link archiviert, nicht dereferenziert (kein `-h`). Ein Link auf z. B. `~/.ssh` überträgt also keinen Inhalt.
  - `start_work.copy_files` ist leer (`factory.defaults.yml:136`, kein Override in `factory.config.yml`), und `.env.local` ist ignoriert.
  - Restrisiko: `.env` oder `.claude/settings.local.json` stehen nicht in `.gitignore`/`.gitignore.project`. Legte jemand sie an, gingen sie mit in den Container. Sie wären allerdings ebenso von `git add -A` bedroht, was das größere, schon bestehende Risiko ist.
  - Mit `--network none` (erster Hinweis) könnte selbst Branch-Code aus dem Container nichts abfließen lassen.
  - **Out-of-Scope, B** → `docs/project/kleinfunde.md` (`.gitignore.project` ist Seite `project`).
- [ ] [Supply Chain, bestehend] Alle Workflows nutzen `actions/checkout@v7` per Tag, nicht per Commit-SHA (auch die neuen Zeilen `ci.yml:48`, `:66`). Das ist bestehender Repo-Standard und ein bereits bekanntes Querschnittsthema (ADR-063 Z. 741, `tasks/security-22.md:20`, `tasks/codify-43.md:14`). Dieser PR bringt kein neues Muster. **Out-of-Scope.** Nicht erneut ablegen, falls das Thema bereits als Issue geführt wird. Sonst A: Issue mit Label `security`. **Stand 2026-12-02:** Per `gh issue list` wurde kein bestehendes Issue gefunden. Die Anlage über `create_issue_idempotent` ist **noch offen**, weil die Session keine Freigabe für den Aufruf hatte. Titel: „Lieferkette der Workflows härten: GitHub-Actions per Commit-SHA pinnen".
- [ ] [Ablage] `docs/project/kleinfunde.md` existiert nicht. Nach der Regel im Kopf von `docs/factory/kleinfunde.md` bleibt der Projekt-Kleinfund (Datenfluss, `.gitignore.project` ohne `.env`/`.claude/settings.local.json`) deshalb hier im Report vermerkt.

**Ohne Befund geprüft:**

- **Command Injection.**
  - Branchname und Skriptpfad gehen als argv an `bash -c` und werden dort gequotet (`selftest-container.sh:125-134`, `:191-192`). Git-Refnamen können nicht mit `-` beginnen.
  - `git ls-files -z` → `tar --null -T -` ist NUL-sicher.
  - `BASE_REF` kommt per `env:` und nicht per `${{ }}` in `run:` (`ci.yml:53-56`).
  - `FACTORY_DOCKER_START_COMMAND` läuft per `bash -c` (`preflight.d/10-docker-env.sh:59`). Das ist ein dokumentierter Steuerknopf aus der Umgebung des Aufrufers und keine neue Vertrauensgrenze, also kein `eval` auf Fremddaten.
- **preflight.d.** Gleiches Vertrauensmodell wie `pre-*.d`:
  - Es läuft nur, was im Repo liegt und das Ausführbar-Bit hat. Dotfiles werden übersprungen (`gate-config.sh:123-141`).
  - stdin ist `/dev/null`, und der Exit-Code wird nur gewarnt.
- **Temp-Dateien.**
  - Durchgehend wird `mktemp` verwendet, die Pfade werden vorgemerkt und bei INT/TERM aufgeräumt (`selftest-container.sh:90-97`, `:136-156`).
  - Die Logdatei liegt per `mktemp` (Modus 0600) in `$TMPDIR` (`10-docker-env.sh:57`).
  - Der Container-Name ist `$$-$RANDOM$RANDOM`.
  - Die Test-Fixtures liegen unter `mktemp -d`, und alle `rm -rf` zielen auf diese Pfade.
- **/dev/tty und Signale.**
  - Lesen erfolgt nur mit Zeitgrenze und nur nach der Prüfung `terminal_available`.
  - `trap '' TTIN TTOU` verhindert ein Hängen im Hintergrund.
  - `kill -s "$sig" "$$"` trifft nur den eigenen Prozess.
- **Secrets in Logs.** Ausgegeben werden nur der Startbefehl und der Log-Pfad, keine Umgebung und keine Inhalte.

## Ergebnis

PASSED
