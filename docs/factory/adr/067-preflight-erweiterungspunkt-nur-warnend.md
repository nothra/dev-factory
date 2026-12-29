# ADR 067: Projekt-Erweiterungspunkt `preflight.d/` beim Start – nur warnend

## Status

Accepted (2026-12-02, umgesetzt mit Spec #55; vorgeschlagen 2026-12-01). Ergänzt das `pre-*.d`-Muster aus
Factory-ADR-063 (Tabelle „übernommen", Zeile `pre-commit.sh`/`pre-push.sh`) und Factory-ADR-064 D6. Enthält als
Nebenentscheidungen den zweiten yq-Pin für `linux/arm64` (§5) und die Ausnahme für yq im macOS-Hinweis-Job (§6).

## Kontext

Ein Projekt kann heute an zwei Stellen eigene Prüfungen in die ausgelieferten Gates hängen: `pre-commit.d/` und
`pre-push.d/` unter `scripts/project/checks/`. Beide laufen über `run_project_checks` in `scripts/lib/gate-config.sh`,
lexikalisch und **fail-closed**: Ein Fehlschlag oder ein fehlendes Ausführbar-Bit lässt den Hook rot werden.

Für den **Start der Arbeit** gibt es keinen solchen Haken:
- `scripts/start-work.sh` (Phase 1) und `preflight_checks` in `scripts/run-pipeline.sh` (Phase 2) sind ausgelieferte Dateien.
- Ein Projekt kann sie nicht ändern, ohne bei jedem Factory-Update einen Integritätsfehler zu bekommen.

**Auslöser ist Spec #55:**
- Das Factory-Repo lässt seine Self-Test-Suiten lokal in einem Linux-Container laufen, weil die Prozessstart-Prüfung des Endpoint-Schutzes auf macOS die Suite von ~3 min auf ~45 min verlangsamt.
- Ob die Container-Umgebung läuft, soll **zu Beginn der Arbeit** geprüft werden, mit Startangebot, und nicht erst beim Push.
- Die Prüfung ist projektspezifisch. Kein Konsument soll Docker brauchen.

Die Anforderung lässt sich verallgemeinern: Ein Projekt will beim Start auf fehlende lokale Voraussetzungen hinweisen (Container-Runtime, VPN, Werkzeugversion), **ohne** den Start zu verhindern.

## Entscheidung

### §1 Neuer Erweiterungspunkt `scripts/project/checks/preflight.d/`

`start-work.sh` und `run-pipeline.sh` führen die ausführbaren Skripte dieses Verzeichnisses beim Start aus, in lexikalischer Reihenfolge. Sie werden mit `FACTORY_DIR` aufgerufen, wie bei `pre-*.d`.

| Aufrufer | Stelle |
|---|---|
| `start-work.sh` | nach dem Argument-Check, **vor** Issue-Anlage, Fetch und Worktree |
| `run-pipeline.sh` | in `preflight_checks`, nach den blockierenden Prüfungen 1–3 und vor dem ersten Agenten-Schritt; auch bei `--dry-run` |

### §2 Nur warnend – bewusster Unterschied zu `pre-*.d`

Die neue Funktion `run_project_checks_warn <verzeichnis>` in `gate-config.sh` lässt `run_project_checks` unverändert.

| Fall | `pre-*.d` (`run_project_checks`) | `preflight.d` (`run_project_checks_warn`) |
|---|---|---|
| Verzeichnis fehlt / leer | still, rc 0 | still, rc 0 |
| Skript endet ≠ 0 | ✗, rc 1 | ⚠ Warnung mit Skriptname, nächstes Skript läuft |
| Ausführbar-Bit fehlt | ✗, rc 1 | ⚠ Warnung mit `chmod +x`-Hinweis |
| Rückgabewert | 0/1 | **immer 0** |
| Ausgabe | gesammelt, nur bei Fehler gezeigt | **direkt** (ungepuffert), damit Rückfragen sichtbar sind |
| stdin des Skripts | vom Aufrufer geerbt | `/dev/null`: Ein Skript kann den Aufrufer (z. B. die Ref-Liste eines Hooks) nicht leerlesen. Für Rückfragen öffnet es selbst `/dev/tty`. |

**Begründung „nur warnend":** Der Start einer Task darf nicht an einer lokalen Komfort-Voraussetzung scheitern. Fail-closed bleibt CI (Factory-ADR-029); ein Preflight, der den Start blockiert, würde nur zum Umgehen erziehen.

### §3 Vertrag für Skripte in `preflight.d/`

- Ein Skript darf über `/dev/tty` fragen, **nur** wenn es lesbar und schreibbar ist. Ohne Terminal (Claude-Session, GUI, CI) fragt es nicht.
- Es darf nichts tun, was die Arbeit blockiert oder verändert: keinen Branch, keine Datei im Repo, keinen `exit` des Aufrufers.
- Seine Ausgabe ist für Menschen: Präfix `✓`/`⚠`, eine Zeile im Normalfall.

### §4 Kein Eintrag in `customization-points.txt`

`customization-points.txt` listet einzelne Dateien, die ein Projekt besitzt. `scripts/project/**` ist als Ganzes Projekt-Seite; `pre-commit.d/` und `pre-push.d/` stehen dort ebenfalls nicht. `preflight.d/` folgt dem: kein Eintrag, und ausgeliefert wird nur der Aufruf, nicht das Verzeichnis.

### §5 `install-yq.sh`: zweiter Pin für `linux/arm64`

Container-Runtimes auf Apple Silicon (colima, Docker Desktop, OrbStack) laufen `aarch64`. Die Guardrail „Fremd-Binaries nur aus `install-yq.sh`" ließ sich dort bisher nicht einhalten.

- **Pins je Architektur:** Je Architektur gibt es ein Paar aus Artefaktname und SHA-256 (`amd64`: `yq_linux_amd64`, `arm64`: `yq_linux_arm64`). Ausgewählt wird über `uname -m`: `x86_64|amd64` bzw. `aarch64|arm64`. Eine andere Architektur oder ein anderes OS bricht weiter fail-closed ab.
- **Herkunft des arm64-Pins:** Die `checksums`-Datei derselben Version v4.53.3, die den bestehenden amd64-Pin bestätigt, abgerufen am 2026-12-01: `578648e463a11c1b6db6010cbf41eafed6bee79466fcffa1bb446672cf7945ea`. Er ist wie der amd64-Pin ein Trust-on-First-Use-Anker; die Grenze der Zusage aus nothra/tch-gastro-services#258 gilt unverändert.
- **Versions-Bump:** Er ändert künftig drei Zeilen im Skript (Version und zwei Hashes) statt zwei, dazu die zwei
  Pin-Literale der ausgelieferten Suite. Die Suite liest die Pins bewusst nicht aus dem Skript, sie sind ihr
  unabhängiges Orakel für die Auswahl je Architektur.

### §6 Ausnahme: yq im macOS-Hinweis-Job ungepinnt

Der CI-Job `factory-self-test-macos` in `ci.yml` (Seite project, nur dieses Repo) nimmt yq aus dem Runner-Image bzw.
aus Homebrew. Er weicht damit bewusst von der Guardrail „Fremd-Binaries in CI nur aus `install-yq.sh`" ab.

- **Grund:** `install-yq.sh` installiert nur Linux-Binaries (§5). macOS-Pins würden eine ausgelieferte Datei um eine
  Plattform erweitern, die kein Konsument in CI braucht – nur für einen Job, der nichts entscheidet.
- **Grenze:** Der Job ist ein Hinweis auf bash-3.2-/BSD-Abweichungen, **kein** Required Check (Factory-ADR-029) und läuft
  nur täglich auf `main` und per Handstart (seit #164, siehe Nachtrag). Fail-closed bleibt `factory-self-test` mit
  gepinntem yq. Die verwendete yq-Version steht im Log (`yq --version`).
- **Geltungsbereich:** genau dieser Job. Jeder andere Job, auch ein künftiger macOS-Job, der entscheidet, folgt der
  Guardrail.

## Alternativen

### Option A: Prüfung nur im Push-Wrapper (kein Erweiterungspunkt)
Vorteile: keine Änderung an ausgelieferten Dateien.
Nachteile: Der Hinweis kommt erst nach getaner Arbeit; das Startangebot im Hook stört (stdin = Ref-Liste) und kostet Zeit genau beim Push.

### Option B: `preflight.d` fail-closed wie `pre-*.d`
Vorteile: ein einheitliches Muster.
Nachteile: Ein fehlendes Docker würde `start-work.sh` und die Pipeline blockieren, obwohl CI ohnehin prüft. Das widerspricht der Festlegung in #55 („blockiert nie").

### Option C: Ein Konfigurationsknopf `preflight.commands` in `factory.config.yml`
Vorteile: keine neue Verzeichniskonvention.
Nachteile: Ein zweites Erweiterungsmuster neben `*.d/`, Config-Gate-Regeln und Doku nötig, Kommandos als Strings statt prüfbarer Skripte. Das `*.d`-Muster ist bekannt und getestet.

### Option D (gewählt): `preflight.d/`, nur warnend

## Begründung

D nutzt das eingeführte `*.d`-Muster und erfüllt die Festlegung „nie blockierend". Es bleibt für Konsumenten ohne Verzeichnis wirkungsfrei: Ausgabe und Exit-Code sind unverändert. Die abweichende Semantik (warnend statt fail-closed) liegt in einer eigenen, benannten Funktion und ist dort sichtbar; `run_project_checks` bleibt unverändert.

## Konsequenzen

- **Ausgelieferte Dateien:**
  - `scripts/lib/gate-config.sh` bekommt `run_project_checks_warn`.
  - `start-work.sh` und `run-pipeline.sh` rufen diese Funktion auf.
  - `install-yq.sh` wählt den Pin nach Architektur.
  - Dazu kommen Tests in der ausgelieferten Suite: leer bzw. fehlend, Warnung statt Abbruch, fehlendes Ausführbar-Bit, Exit-Code unverändert, stdin nicht geerbt, arm64-Auswahl.
- **Konsumenten:** Ohne `preflight.d/` ändert sich nichts. Mit dem nächsten Release steht der Haken zur Verfügung; Doku in `OPERATING.md` (Erweiterungspunkte).
- **Dieses Repo:**
  - `scripts/project/checks/preflight.d/` enthält die Docker-Prüfung.
  - Der Container-Lauf der Suiten liegt projekteigen hinter `commands.test`/`commands.coverage` und `pre-push.d/10-project-tests.sh`; die Begründung steht in `tasks/task-55-*.md`.
- **Startdauer:** Ein langsames Preflight-Skript verlängert den Start. Skripte müssen ihre Wartezeiten selbst begrenzen (§3).
- **Restrisiko „Gates grün ohne Testlauf" (dieses Repo):** Ohne laufendes Docker enden `commands.test` und
  `commands.coverage` mit Warnung und Exit 0 (Spec #55 E1/AK-C1). Die Quality-Gates von `run-pipeline.sh` sind dann grün,
  ohne dass lokal ein Test lief. Das ist bewusst entschieden: Fail-closed bleiben die Required Checks in CI
  (`factory-self-test`, `project-self-test`), und das Preflight weist schon beim Start auf das fehlende Docker hin.

## Nachtrag 2026-12-28 (#164): macOS-Hinweis-Job täglich statt je PR

`factory-self-test-macos` startet nur noch über `schedule` (täglich, `main`) und `workflow_dispatch`. Der Vorab-Job
`shell-changes` entfällt.

- **Grund:** GitHub teilt macOS-Runner bei Engpass nicht zu. Von 76 Jobs zwischen dem 2026-12-26 und dem 2026-12-28
  wurden 20 nach 15 min abgebrochen, ohne dass ein Schritt lief („not acquired by Runner"); 24 weitere warteten 5 oder
  10 min. Die Suite selbst braucht rund 6,5 min. Der PR war dadurch oft rot, ohne dass es einen Befund gab.
- **Folge:** Eine bash-3.2- oder BSD-Abweichung fällt in der Regel erst nach dem Merge auf. Wer vorher prüfen will,
  startet den Job von Hand: `gh workflow run ci.yml --ref <branch>`.
- **Zuständigkeit:** Der Maintainer sieht die Läufe von Hand durch und handelt bei Bedarf. Es gibt bewusst keine
  automatische Meldung und keine Prüfung in Release-Check oder Pipeline (Entscheidung des Menschen, 2026-12-28).
- **Grenze:** Auch der tägliche Lauf kann ohne Runner abgebrochen werden; dann prüft erst der nächste. Ein Handstart auf
  einem PR-Branch läuft auf dessen Head-Commit und kann den PR deshalb ohne Runner rot färben. Der macOS-Job
  selbst blockiert nichts; `lint` und `project-self-test` laufen dabei erneut als Required Checks mit.
- **Grenze Zeitplan:** GitHub schaltet Workflows mit `schedule` in öffentlichen Repos nach 60 Tagen ohne Aktivität ab.
  Das kann auch `lint` und `project-self-test` aus derselben Datei treffen; PRs wären dann bis
  `gh workflow enable ci.yml` voraussichtlich nicht mergebar. Der Job bleibt trotzdem in `ci.yml` (Entscheidung des
  Menschen, 2026-12-28).
- **Verworfen:** ein höheres `timeout-minutes` (zählt erst ab Jobstart, die Zuteilung liegt davor).
