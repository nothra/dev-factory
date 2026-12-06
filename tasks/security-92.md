# Security Review: Task 92

> Geprüft: `git diff origin/main...HEAD` (Branch `feature/92-neuprojekt-factory-sync-init`), Schwerpunkt
> `scripts/checks/pre-commit.sh` (E59), `scripts/factory-sync.sh --init`, `scripts/lib/factory-lock.sh`,
> `scripts/install-hooks.sh`, `templates/**`, `docs/factory/NEW-PROJECT.md`, Tests `factory-lock-92-tests.sh`.
> Threat Surface: lokales Bash-Werkzeug; Angreifer-Modelle sind (a) ein Agent/Mensch, der das lokale Gate umgehen will,
> (b) ein kompromittiertes bzw. manipuliertes Quell-Release, (c) ein anderer lokaler Benutzer auf einem geteilten Host.
> SQL/XSS/Auth: n/a.

## Kritische Findings (Blocker)

Keine.

## Wichtige Findings

- [x] [Gate-Umgehung / Credential-Scan] **Ein im selben Commit gestagtes, von Hand ergänztes `factory.lock` nimmt
  beliebige Pfade still aus Check 1–4 aus – auch Projektdateien, nicht nur übernommene.**
  `scripts/checks/pre-commit.sh:39-59` vertraut dem Index-Stand von `factory.lock` ohne jeden Abgleich mit einer
  vertrauenswürdigen Quelle: `fl_validate_manifest` (`scripts/lib/factory-lock.sh:66-89`) prüft nur Form/Pfadsyntax, nicht
  ob ein Pfad in einem Projektbereich (`FL_PROJECT_AREAS`) oder an einer Anpassungsstelle liegt. Szenario: Datei mit
  Credential anlegen (z. B. `src/config.js` oder `CLAUDE.md`), ihren SHA-256 als neuen Eintrag in `factory.lock` eintragen,
  beides stagen → Index-Blob = Arbeitsbaum-Blob = Lock-Hash (`:54-57`) → Pfad landet als `:(exclude,literal)` vor
  `git diff --cached` (`:91`, `:96`) → „✓ Keine offensichtlichen Credentials". Check 5a schützt hier nicht: er prüft den
  **Arbeitsbaum**-Lock (`factory-integrity-check.sh:22`, `LOCK_FILE=$FACTORY_DIR/factory.lock`) gegen den Arbeitsbaum, und
  der gefälschte Lock ist in sich konsistent; er erkennt weder einen neuen Eintrag noch einen Lock, der im Index anders
  aussieht als im Arbeitsbaum. Der Test `factory-lock-92-tests.sh:352-354` belegt das Verhalten sogar als gewollte
  Gegenprobe. Erst die CI-Stufe (`factory-integrity --ci`, Lock == Release-Manifest) schlägt an – **nach** dem Push, d. h.
  das Secret liegt dann bereits auf dem Remote-Branch (pre-push fährt nur die lokale Integritätsstufe ohne Manifest).
  **Realistische Einordnung:** Kein neuer *Fähigkeits*-Bypass – `git commit --no-verify` ist weder per Hook noch per
  `.claude/settings*.json` gesperrt und hinterlässt sogar weniger Spuren; das Lock-Diff ist im PR sichtbar und die CI
  wird rot. ADR-063 E59 (`adr/063…:1263-1265`) nennt das Restrisiko aber nur für „übernommene Datei **und** ihr Hash",
  nicht für das Hinzufügen beliebiger neuer Pfade (Projektdateien, Anpassungsstellen) – der Bypass ist breiter als
  dokumentiert und läuft vollständig still (keine Ausgabe, welche/wie viele Pfade ausgenommen wurden).
  **Empfohlene Lösung (klein, ohne Netz):** (1) auf das gestagte Lock `fl_protected_findings` anwenden – jeder Fund
  (Projektbereich/Anpassungsstelle) → keine Ausnahme, voller Scan, mit Warnung; (2) die Ausnahme sichtbar machen
  („N übernommene Dateien vom Inhalts-Scan ausgenommen") und, wenn `:factory.lock` ≠ `HEAD:factory.lock`, deutlich warnen
  („factory.lock geändert – Ausnahme stützt sich auf ungeprüftes Lock, CI-Stufe factory-integrity prüft es"); optional
  (3) nur Pfade ausnehmen, die im gestagten Lock **und** in `HEAD:factory.lock` stehen oder deren Lock-Eintrag ≠ HEAD nur
  bei gleichzeitig geändertem `version`-Feld akzeptieren. Dazu E59 im ADR präzisieren (Restrisiko umfasst neue Pfade)
  und einen Negativtest „neuer Projektpfad im gestagten Lock → wird trotzdem gescannt" ergänzen.

  **Behoben 2026-12-05 (Entscheidung des Entwicklers: vor dem Merge beheben), AK92.15:** `pre-commit.sh` wendet
  `fl_protected_findings` auf das gestagte Lock an (Fund → keine Ausnahme, Warnung, voller Scan), meldet die Anzahl der
  ausgenommenen Dateien und warnt bei gegenüber `HEAD` neuem/geändertem Lock. Negativtests `tasks/geheim.md` und `CLAUDE.md`
  (vorher grün = Bypass nachgestellt, jetzt blockiert) + Gegenprobe nach dem ersten Commit in `factory-lock-92-tests.sh`
  (153 grün / 0 rot). Restrisiko (neuer Pfad außerhalb geschützter Bereiche) präzisiert in ADR-063 E59; Kommentar
  `pre-commit.sh` zu Check 5a angeglichen. Empfehlung (3) verworfen, Begründung in E59.

## Hinweise

- [ ] [Doku / geteilter Host] `docs/factory/NEW-PROJECT.md:29` empfiehlt als Ziel der Factory-Kopie den festen Pfad
  `/tmp/dev-factory-<version>`. Auf einem Mehrbenutzer-Host kann ein anderer Benutzer das Verzeichnis vorab leer und
  welt-beschreibbar anlegen; `git clone` akzeptiert ein vorhandenes leeres Verzeichnis, der Eigentümer des Verzeichnisses
  kann danach Einträge wie `scripts/` umbenennen/ersetzen – `factory-sync.sh --init` liefe dann fremden Code (inkl.
  `templates/`, `upstream.repo`). Lösung: `kopie="$(mktemp -d)/dev-factory"` bzw. einen Pfad unter `$HOME` empfehlen.
- [ ] [Secret-Hygiene / Vorlage] `templates/.gitignore.project:4` ignoriert nur `.env.local`; `.env` und `.env.*` sind
  weder dort noch in `docs/factory/gitignore.factory` ignoriert. Check 4 (`CONTENT_GUARD_CREDENTIAL_RE`,
  `content-guard.sh:18`) trifft nur `password|secret|api_key… = "…"`, nicht `KEY=value`-Dotenv-Zeilen – ein
  versehentlich gestagtes `.env` eines neuen Projekts passiert das Gate. Lösung: `.env` und `.env.*` (mit
  `!.env.example`) in die Vorlage aufnehmen.
- [ ] [CI-Härtung / Vorlage] `templates/.github/workflows/ci.yml:21,28`: `actions/checkout@v7` ohne
  `persist-credentials: false` – der `GITHUB_TOKEN` (nur `contents: read`, `:14-15`) bleibt in `.git/config` für alle
  Folge-Schritte, die später `/setup-project` mit Stack-Kommandos (Abhängigkeiten installieren) füllt. Die Factory macht
  das in `factory-ci.yml:126` bereits so. Positiv: `permissions: contents: read`, kein `pull_request_target`, keine
  `${{ github.* }}`-Ausdrücke in `run:`.
- [ ] [Tests] `factory-lock-92-tests.sh` deckt Index≠Arbeitsbaum, nicht gestagtes/ungültiges Lock, Tab-Pfad,
  Nicht-ASCII-Pfad und `assume-unchanged` gut ab. Es fehlen Negativtests für (a) einen Symlink an einem Lock-Pfad
  (Kommentar `pre-commit.sh:78-79` behauptet „wird gescannt", ungetestet), (b) `skip-worktree` und (c) den oben
  beschriebenen neuen Projektpfad im gestagten Lock.
- [ ] [Doku-Präzision] Kommentar `pre-commit.sh:36` und E59 („genau der Stand, den Check 5a sichert") sind ungenau:
  Check 5a liest den Arbeitsbaum-Lock, die Ausnahme den Index-Lock; laufen beide auseinander, sichert 5a den Stand der
  Ausnahme nicht. Formulierung angleichen.
- [ ] [Positiv, keine Aktion] `factory-sync.sh --init`: Version vor jedem Netzzugriff gegen `^v[0-9]+\.[0-9]+\.[0-9]+$`
  geprüft (`factory-sync.sh:466-468`, `:484`), Repo-Slug geprüft (`factory-lock.sh:114-121`), Manifest-Pfade gegen absolut/`..`/
  Steuerzeichen validiert, geschützte Pfade abgelehnt, Symlinks in Zielpfaden abgelehnt (`check_target_path`), Vorlagen
  nur als reguläre Dateien mit exaktem Zielpfad aus `customization-points.txt` (`factory-sync.sh:415-436`, kein Traversal möglich),
  Clone-HEAD == Manifest-Commit + Hash je Datei, `mktemp -d` + `trap cleanup_pull EXIT`, Rückbau signalfest
  (`trap '' INT TERM`). Platzhalter `{{…}}` werden von keinem Skript ersetzt (nur vom Agenten in `/setup-project`) – keine
  sed/awk-Injection. `install-hooks.sh` und `factory-lock.sh` (Extraktion `fl_customization_points`) ohne neue
  Quoting-Probleme. Pathspecs in `pre-commit.sh:91` mit `literal`-Magic, Index NUL-getrennt gelesen; jeder Fehlerpfad der
  Ausnahme fällt auf den vollen Scan zurück (fail-closed). Keine hartkodierten Secrets, keine neuen Dependencies.
- [ ] [Out of Scope · Kleinfund] `FL_BAD_PATH_JQ` (`factory-lock.sh:64`) und `FL_PROJECT_AREAS` (`:31-35`) lehnen
  Manifest-Pfade unter `.git/` nicht ab; ein manipuliertes Release könnte z. B. `.git/config` (`core.fsmonitor`) oder
  `.git/hooks/*` schreiben – bei `--init` und bei jedem Abholen. Da das Quell-Release ohnehin ausführbare Skripte liefert,
  ist das Defense-in-Depth, kein neuer Angriffsweg. Vorschlag: `(^|/)\.git(/|$)` in `FL_BAD_PATH_JQ`.
  **Abgelegt:** `docs/factory/kleinfunde.md` → „Manifest-Pfade unter `.git/` werden nicht abgelehnt".
- [ ] [Out of Scope · Issue] Factory-weit sind Actions nur per Tag gepinnt (`actions/checkout@v7` in allen Workflows,
  jetzt auch in der neuen Vorlage) – **bereits erfasst als #85**. Zusätzlich gibt es keine serverseitige
  Secret-Erkennung (CI-Credential-Scan bzw. GitHub Push Protection/Secret Scanning) als Rückfallebene für das umgehbare
  lokale Gate; sie schlösse auch das Zeitfenster aus dem wichtigen Finding (Secret auf dem Remote, bevor
  `factory-integrity --ci` rot wird). **Issue noch nicht angelegt:** `create_issue_idempotent` bekam in der
  nicht-interaktiven Session keine Freigabe. Mensch: anlegen mit
  `. scripts/lib/create-issue.sh && create_issue_idempotent "Serverseitige Secret-Erkennung als Rückfallebene für das lokale pre-commit-Gate einrichten" "<Kontext aus diesem Absatz; Abgrenzung: SHA-Pinning ist #85>" enhancement "security"`.
  **Entschieden 2026-12-06 (Entwickler): kein Issue.** Secret Scanning und Push Protection sind in `nothra/dev-factory` und
  im Ursprungs-Projekt bereits aktiv (per `gh api …/security_and_analysis` geprüft); die verbleibende Lücke – neue Projekte
  haben sie nicht automatisch – schließt ein menschlicher Schritt in `docs/factory/NEW-PROJECT.md` §6 (in diesem PR,
  Guard in der Projekt-Suite, AK92.9).
- [ ] [Out of Scope · Kleinfund] Zwischen `collect_diverging` (Symlink-Prüfung der Manifest-Pfade) und `write_all_targets`
  liegt der Netz-Klon; Manifest-Pfade werden vor dem Schreiben nicht erneut per `check_target_path` geprüft
  (`factory-sync.sh:323-347`). Ausnutzbar nur mit Schreibrecht auf das Ziel-Repo (TOCTOU, sehr geringes Risiko);
  vorbestehend aus dem Abhol-Modus. Verifiziert: `fetch_verify_apply` (`:368-379`) prüft vor `clone_and_verify`,
  `backup_all_targets` (`:323-331`) prüft danach nur Vorlagen- und zusammengesetzte Pfade.
  **Abgelegt:** `docs/factory/kleinfunde.md` → „Manifest-Pfade werden nach dem Klon nicht erneut auf Symlinks geprüft".

## Ergebnis

PASSED

Kein Blocker. Das wichtige Finding ist kein neuer Fähigkeits-Bypass gegenüber `--no-verify` und wird von der CI-Stufe
des Integritäts-Gates erkannt, ist aber breiter als in E59 dokumentiert und läuft lokal still – vor dem Merge beheben
(protected-findings-Abgleich + sichtbare Warnung) oder bewusst im ADR als Restrisiko inkl. neuer Pfade festhalten.
