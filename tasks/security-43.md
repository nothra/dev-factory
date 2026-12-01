# Security Review: Task 43

## Kritische Findings (Blocker)
- keine

## Wichtige Findings
- keine

## Hinweise
- [ ] [Lieferkette / Out of Scope] Alle 17 `uses:` stehen weiter auf beweglichen Major-Tags (`@v7`, `@v8`) statt auf
  Commit-SHAs, darunter `factory-poll.yml:59` (Job mit `contents: write` + `issues: write`) und
  `factory-update.yml:123` (Download im Job mit `FACTORY_SYNC_TOKEN`). Laut Spec bewusst außerhalb des Scopes; der Fund
  wurde schon in `tasks/security-22.md:20` und `tasks/security-37.md:34` als Hinweis geführt. **Ein Issue dafür gibt es
  bisher nicht** (`gh issue list --search "SHA pin" --state all` findet nur #43; das Thema steht nur in dessen Abschnitt
  „Nicht im Scope"). Deshalb unten als Issue-Kandidat aufgeführt, kein Blocker für diesen PR.
- [ ] [Lieferkette / Out of Scope, schon vorher so] `factory-poll.yml:66–69` installiert `@anthropic-ai/claude-code`
  ohne feste Version per `npm install -g`. Das läuft in einem Job, in dem `GH_TOKEN` (`contents: write`) und
  `ANTHROPIC_API_KEY` auf Job-Ebene in der Umgebung stehen (`factory-poll.yml:52–55`), sodass ein kompromittiertes Paket
  oder Install-Skript sie lesen könnte. Der Diff ändert daran nichts; mit in den Issue-Kandidaten aufgenommen.
- [ ] [Robustheit Guard] `node20_action_refs_43` übergibt `"$f"` als Datei-Operand an awk
  (`scripts/checks/tests/lib/assert-helpers.sh:272`). Nach POSIX wertet awk einen Operanden der Form `name=wert` als
  Variablenzuweisung und `-` als stdin. Ein relativer Pfad wie `a=b.yml` würde also nicht gelesen, und der Guard bliebe
  grün (fail-open). Das trifft heute nicht zu: alle Aufrufer übergeben absolute Pfade (`FACTORY_ROOT` per `cd … && pwd`,
  `scripts/checks/tests/run-tests.sh:176`, `scripts/project/tests/run-tests.sh:15/31`, Mutanten unter `mktemp -d`). Daher
  nur ein Kleinfund, siehe unten. Ich habe das aus der POSIX-Semantik abgeleitet und nicht ausgeführt (die Probe brauchte
  eine Freigabe).

## Ergebnis
PASSED

## Geprüft
- **Echte Upstream-Tags, offizielle Actions:** Per `git ls-remote --tags` auf `github.com/actions/*` zeigt `checkout`
  `v7` auf denselben Commit wie `v7.0.1` (`3d3c42e5…`). Bei `upload-artifact` zeigen `v7` und `v7.0.2` auf `cf430e03…`,
  bei `download-artifact` zeigen `v8` und `v8.0.2` auf `90008278…`. In den per Shallow-Clone geholten `action.yml` steht
  `runs.using` = `node24` (checkout `action.yml:116`, upload-artifact `:74`, download-artifact `:52`). Es kommen keine
  Actions von Dritten und keine neuen Abhängigkeiten hinzu: `git grep 'uses:' .github/workflows` findet genau 17
  Einträge, alle `actions/*`.
- **AK4, Push-Pfad `factory-poll.yml`:** Die Begründung stimmt. `src/git-auth-helper.ts` (v7.0.1, Z. 370–379) legt
  `includeIf.gitdir:<workspace>/.git.path` und `…/.git/worktrees/*.path` an. Gepusht wird per
  `git -C "$FACTORY_DIR" push` (`scripts/factory-poll.sh:110`, `scripts/run-pipeline.sh:227`). Kein Skript liest
  `extraheader`/`credential` aus `.git/config`; Treffer gibt es nur in `factory-update.sh` mit eigenem Helfer. Die
  Rechte des Jobs bleiben unverändert (`factory-poll.yml:36–39`).
- **`persist-credentials`-Verhalten v6+:** Bei `persist-credentials: false` entfernt checkout die Auth nach dem Fetch
  (`src/git-source-provider.ts:319–322`). Damit entsteht in den `factory-update.yml`-Jobs (`:49/:71/:91/:120`) und in
  `fetch-container-smoke` (`factory-ci.yml:126`) keine Credential-Datei. Der Container von `fetch-isolated` bindet nur
  `$ROOT` nur lesend ein, dazu das Ausgabeverzeichnis und yq (`scripts/factory-update.sh:270–272`), nicht
  `$RUNNER_TEMP`. In Jobs mit Default `true`, die PR-Code ausführen (z. B. `factory-self-test`), liegt das Token jetzt
  unter `$RUNNER_TEMP` statt in `.git/config`. Für Code im selben Job ist es damit genauso erreichbar wie vorher. Die
  Rechte bleiben `contents: read`/`issues: read` (`factory-ci.yml:22–24`), die Angriffsfläche wächst also nicht. Bei
  Workspace-Mounts ist sie sogar kleiner, weil `.git/config` kein Token mehr enthält.
- **Trigger und untrusted Input:** Kein `pull_request_target` und kein `workflow_run`. Die Trigger sind `push` und
  `pull_request` in `ci.yml:8–11` und `factory-ci.yml:17–20`, `schedule`/`workflow_dispatch` in `factory-update.yml:25–28`
  und Tag-`push` in `release.yml:12–13`. `PR_BODY` und `PR_HEAD_REPO` laufen über `env:` statt Interpolation in `run:`
  (`factory-ci.yml:39/41`). Der Diff fasst keine `run:`-Zeile und keinen `permissions:`-Block an.
- **Artifact-Übergabe `fetch` → `publish`:** Gezippt wird nur die eine Datei
  `${{ runner.temp }}/fetch-out/update.bundle` (Default `archive: true`, upload-artifact `action.yml:48`;
  `if-no-files-found: error`, `retention-days: 1`, `factory-update.yml:101–107`). Der Download läuft per exaktem `name`
  mit `run_id` nach `${{ runner.temp }}/bundle` (`:123–126`). Es gibt weder `pattern` noch `merge-multiple` oder ein
  fremdes `run-id`/`github-token`, also kein Artefakt aus einem anderen Lauf (download-artifact `action.yml:28–37`). Der
  neue Default `digest-mismatch: error` (`action.yml:43–47`) schließt die Übergabe fail-closed ab. Dahinter liegen
  weiter die Rückweg-Prüfung (nur eine reguläre Datei, kein Symlink, `scripts/factory-update.sh:360–364`) und
  `verify_bundle` im Publish-Pfad.
- **Bash-Helfer und Tests:** Alle Variablen sind gequotet. awk bekommt den Dateinamen nur als Daten über `-v f=…` und
  gibt ihn aus; er landet nie im Programmtext. Die Grenze ist eine Konstante (`-v first_node24_major=5`). Der Helfer
  meldet einen Fund, wenn keine Eingabe kommt, eine Eingabe fehlt, ein Verzeichnis ist oder unlesbar ist, und wenn awk
  scheitert (`assert-helpers.sh:264–276`). Die Mutanten liegen unter `mktemp -d` und werden aufgeräumt (`rm -rf "$TMP_43"`,
  `scripts/checks/tests/run-tests.sh:9938/9957`). Die `sed`-Ausdrücke sind feste Literale (`:9946–9951`). Gelesen wird
  nur im Repo und im eigenen Temp-Verzeichnis. Die Ausgabe (`<datei>:<zeile>:<text>` einer `uses:`-Zeile) enthält
  keine Secrets.
- **Secrets/Logs:** Der Diff bringt keine neuen Secrets, `env:`-Einträge oder Ausgaben. Der CHANGELOG-Eintrag
  (`CHANGELOG.md:29–35`) nennt nur Versionen und Runner-Voraussetzung.

## Issue-Kandidaten
> **Status (2026-12-01):** noch **nicht angelegt** – der Aufruf von `create_issue_idempotent` (Seam
> `scripts/lib/create-issue.sh`) brauchte in der nicht-interaktiven Session eine Freigabe. Anlage mit Labels
> `enhancement` + `security` steht aus; danach die Nummer hier eintragen.

- **Titel:** Lieferkette der Workflows härten: Actions per Commit-SHA pinnen, claude-code-CLI-Version fixieren
  **Labels:** `enhancement`, `security`
  **Body:**
  > Alle `uses:` in `.github/workflows/*.yml` (Stand #43: `actions/checkout@v7`, `actions/upload-artifact@v7`,
  > `actions/download-artifact@v8`, 17 Stellen) stehen auf beweglichen Major-Tags. Ein umgehängter Tag führt neuen Code in
  > Jobs mit Schreibrechten aus: `factory-poll.yml` (`contents: write`, `issues: write`, `ANTHROPIC_API_KEY`),
  > `release.yml` (`contents: write`) und `factory-update.yml` `publish` (`FACTORY_SYNC_TOKEN` im Environment). Dazu
  > kommt `factory-poll.yml`, Schritt „Runtime bereitstellen": `npm install -g @anthropic-ai/claude-code` ohne Version,
  > während `GH_TOKEN` und `ANTHROPIC_API_KEY` auf Job-Ebene in der Umgebung stehen.
  >
  > Bisher nur als Hinweis geführt (`tasks/security-22.md`, `tasks/security-37.md`, `tasks/security-43.md`); in #43
  > ausdrücklich nicht im Scope.
  >
  > Vorschlag: `uses: actions/<a>@<40-stelliger-sha> # vX.Y.Z` mit Update-Weg (Dependabot `github-actions` oder ein
  > Skript wie `install-yq.sh`). Den Guard `node20_action_refs_43` dann auf SHA plus Versionskommentar erweitern, weil er
  > SHA-Verweise heute bewusst ignoriert. Die CLI in einer festen Version installieren (`@anthropic-ai/claude-code@<x.y.z>`,
  > möglichst `--ignore-scripts`) und `GH_TOKEN`/`ANTHROPIC_API_KEY` nur an den Schritt geben, der sie braucht.
  >
  > Akzeptanz: kein `uses:` ohne SHA, CLI-Version gepinnt, Guard mit Mutationsbeleg.

## Kleinfund-Vorschläge
> **Status:** in `docs/factory/kleinfunde.md` eingetragen (2026-12-01).

- **Datei:** `docs/factory/kleinfunde.md` (`scripts/checks/tests/lib/assert-helpers.sh` ist Seite `factory`)
  **Überschrift:** awk-Operand im Guard `node20_action_refs_43` ist nicht gegen `name=wert`/`-` geschützt
  **Wo:** `scripts/checks/tests/lib/assert-helpers.sh:272` (verifiziert 2026-12-01)
  **Was:** awk wertet einen Datei-Operanden `a=b.yml` als Zuweisung und `-` als stdin. Ein solcher relativer Pfad würde
  nicht gelesen, und der Guard bliebe grün. Heute übergeben alle Aufrufer absolute Pfade, deshalb tritt das nicht auf.
  **Fix:** Datei per Umleitung lesen (`awk … < "$f"`, `f` bleibt per `-v` für die Ausgabe) oder Operanden mit `./`
  präfixen. Etwa 1 Zeile plus ein Mutant mit Dateinamen `a=b.yml`, unter 10 Zeilen.
  **Herkunft:** `/security-review` #43
