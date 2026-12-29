# Spec: Volle Suite und Projekt-Suite lokal im Linux-Container

## Kontext

Lokal dauert `git push` im Factory-Repo rund 48 min. Gemessen wurde das am 2026-12-01 auf macOS arm64, Stand `main` @ dd085c8:

| Teil | lokal (macOS) | CI (`ubuntu-latest`) |
|---|---|---|
| ausgelieferte Suite | 2731 s | ~166 s |
| Projekt-Suite | 146 s | 13 s |

**Ursache:** Die zentral verwaltete Echtzeitprüfung von Microsoft Defender autorisiert jeden Prozessstart. Ein Start kostet lokal 17–200 ms statt ~1 ms. Die Suite startet sehr viele Prozesse; Parallelisierung hilft lokal nicht mehr, weil alle Teilprozesse auf denselben seriellen Prüfer warten. Details stehen im Issue #55, Kommentar „Messung 2026-12-01".

**Messung im Container:** Eine colima-VM (aarch64, 2 CPUs, `ubuntu:24.04` per Digest gepinnt) braucht für beide Suiten zusammen ~97 s (Median aus 3 Läufen, alles grün). Details: Kommentar „Messung Variante B" in #55.

Variante B ist damit entschieden: Lokal laufen beide Suiten in einem Linux-Container. Variante A, die volle Suite nur in CI, ist nicht nötig.

Die Akzeptanzkriterien leiten sich aus dem Kommentar „Festlegung 2026-12-01" in #55 ab. Sie ersetzen den Entwurf im Issue-Body; dessen Ziel „Suite ≤ 240 s" und die Senkung der Prozessstarts je Assertion entfallen.

## Entscheidungen aus `/requirements` (2026-12-01)

| # | Frage | Entscheidung |
|---|---|---|
| E1 | Läuft `commands.coverage` (Pipeline-Gate, heute direkter Suite-Aufruf) auch über den Container? | **Ja**, gleiches Verhalten wie `commands.test`. |
| E2 | Wird die Locale-Erkennung (`run-tests.sh`, nur `de_DE.UTF-8`) in dieser Task korrigiert? | **Ja**: Linux-Schreibweise `de_DE.utf8` erkennen, Image installiert die Locale. |
| E3 | Wie läuft der macOS-Job in CI? | **Nur Hinweis, kein Required Check**, und nur bei PRs, die Shell-Code ändern. _(Auslöser überholt durch #164: täglich und per Handstart, Factory-ADR-067 Nachtrag 2026-12-28.)_ |
| E4 | Zählt der Image-Neubau in die Messung „Push < 3 min"? | **Nein**: Gemessen wird mit vorhandenem Image; die Bauzeit wird getrennt ausgewiesen. |

## Scope

**Inbegriffen:**

- **Container-Lauf (nur dieses Repo):** Lokal laufen beide Suiten in einem Linux-Container.
  - Die ausgelieferte Suite über das Kommando hinter `commands.test` und `commands.coverage`, die Projekt-Suite über den
    pre-push-Hook (`pre-push.d`). In `run-pipeline.sh` läuft damit nur die ausgelieferte Suite, wie vor #55.
  - Getestet wird der aktuelle Arbeitsstand.
  - Die Skip-Regel für reine Spec-/Task-Diffs aus #51 bleibt erhalten.
- **Gepinntes Image** mit Neubau nur bei geänderter Definition.
- **Docker-Prüfung beim Start:** projekteigen in diesem Repo, aufgerufen von `start-work.sh` und vom Preflight von `run-pipeline.sh`.
  - Bei laufendem Terminal mit Startangebot.
  - Blockiert nie.
- **Neuer, allgemeiner Erweiterungspunkt `scripts/project/checks/preflight.d/`** in den ausgelieferten Skripten `start-work.sh` und `run-pipeline.sh`. Er wirkt nur warnend; Tests dafür kommen in die ausgelieferte Suite.
- **Rückfall ohne laufendes Docker:** Die Suiten werden mit deutlicher Warnung übersprungen, der Push wird nicht blockiert.
- **Zweiter yq-Pin für `linux/arm64`** in `scripts/install-yq.sh`, ausgewählt nach Architektur, samt Tests.
- **Locale-Erkennung** in der ausgelieferten Suite akzeptiert beide Schreibweisen (E2).
- **CI-Job auf `macos-latest`** mit der vollen ausgelieferten Suite, nur als Hinweis (E3; Auslöser seit #164: täglich und per Handstart).
- **Pflichtdateien:**
  - eine `OWNERSHIP.md`-Zeile je neuer getrackter Datei;
  - ein ADR oder ein Nachtrag zum `pre-*.d`-Muster (über `/architecture`).

**Nicht inbegriffen:**

- Änderungen an Testinhalten: Anzahl, Namen und Erwartungen der Asserts bleiben gleich. Einzige Ausnahme ist die Locale-Erkennung (E2). Sie entscheidet nur, ob drei vorhandene Tests laufen, und ändert keine Erwartung. Die Streichkandidaten aus #55 laufen getrennt (#46).
- Eine Defender-Ausnahme; die liegt beim IT-Betrieb.
- Verhaltensänderungen beim Konsumenten außer dem neuen, leeren Erweiterungspunkt `preflight.d/`.
  - Kein Docker-Zwang beim Konsumenten.
  - Der Container-Wrapper wird nicht ausgeliefert.
- Die CI-Jobs `factory-self-test` und `project-self-test`: Sie laufen weiter direkt auf `ubuntu-latest`.
- Den macOS-Job zum Required Check machen; das ist ein späterer, eigener Schritt nach Beobachtung.
- Automatisches Aufräumen alter Images.

## Begriffe

- **Arbeitsstand:** `HEAD` plus staged und unstaged Änderungen plus untracked, nicht ignorierte Dateien des Worktrees.
- **Docker-Umgebung läuft:** `docker info` antwortet erfolgreich innerhalb einer kurzen Zeitgrenze von wenigen Sekunden.
- **Terminal vorhanden:** `/dev/tty` ist les- und schreibbar. Davon unabhängig ist stdin: Der pre-push-Hook bekommt dort die Ref-Liste.
- **Startbefehl:** der Befehl, der die Docker-Umgebung startet. Standard ist `colima start`, per Umgebungsvariable überschreibbar; den Namen legt `/architecture` fest.

## Akzeptanzkriterien

### A · Container-Lauf hinter `commands.test` / `commands.coverage`

- [ ] **AK-A1 – Laufzeit-Ziel:** GIVEN macOS mit laufender Docker-Umgebung, vorhandenem Image und einem Branch mit Änderungen außerhalb von `tasks/` und `docs/specs/` WHEN `git push` im Worktree läuft THEN dauert der gesamte Push weniger als 3 min. Maßgeblich ist der Median aus 3 Läufen. Im Task-Abschluss stehen Wanduhrzeit, CPU-Zahl der VM und Commit; die Zeit eines Image-Neubaus steht getrennt daneben (E4).
- [ ] **AK-A2 – Beide Suiten im Container:** GIVEN laufende Docker-Umgebung WHEN der Push oder ein Quality-Gate von `run-pipeline.sh` das Test-Kommando ausführt THEN laufen die ausgelieferte Suite und die Projekt-Suite im Container. Auf dem Host läuft keine der beiden Suiten, und die Projekt-Suite läuft je Push genau einmal.
- [ ] **AK-A3 – `commands.coverage` gleich (E1):** GIVEN `factory.config.yml` WHEN `run-pipeline.sh` das Coverage-Kommando auflöst THEN gilt dasselbe Verhalten wie für `commands.test`: Container-Lauf, Skip-Regel aus #51, Rückfall und Override.
- [ ] **AK-A4 – Arbeitsstand wird getestet:** GIVEN eine staged, eine unstaged und eine untracked, nicht ignorierte Änderung, die jeweils einen Test rot macht WHEN das Test-Kommando im Container läuft THEN ist das Ergebnis rot. Ignorierte Dateien kommen nicht in den Container.
- [ ] **AK-A5 – Kopie statt Bind-Mount:** GIVEN ein Container-Lauf WHEN die Suiten laufen THEN arbeiten sie auf einer Kopie des Arbeitsstands im Dateisystem des Containers. Ein eventuelles Einbinden vom Host ist nur lesend, und der Lauf ändert keine Datei des Host-Worktrees.
- [ ] **AK-A6 – Hooks im Container:** GIVEN ein Container-Lauf WHEN die Suiten starten THEN sind im Container zuvor die Hooks über `bash scripts/install-hooks.sh` installiert, wie im CI-Job `factory-self-test`.
- [ ] **AK-A7 – Exit-Code:** GIVEN ein Container-Lauf WHEN eine der beiden Suiten rot ist THEN ist der Exit-Code des Test-Kommandos ungleich 0. Sind beide grün, ist er 0.
- [ ] **AK-A8 – Startfehler nie grün:** GIVEN die Docker-Umgebung läuft (`docker info` ist erfolgreich) WHEN Image-Bau, Container-Start oder das Kopieren des Arbeitsstands fehlschlagen THEN endet das Test-Kommando mit Exit-Code ungleich 0 und nennt den gescheiterten Schritt.
- [ ] **AK-A9 – Skip-Regel aus #51 bleibt:** GIVEN eine Änderungsmenge nur unter `tasks/` und `docs/specs/` WHEN das Test-Kommando läuft THEN wird die ausgelieferte Suite wie bisher übersprungen (Exit 0, Meldung mit Grund), ohne Image-Bau und ohne Container-Start. Die Projekt-Suite läuft wie vor #55 weiter im pre-push-Hook, der die #51-Regel nicht kennt (im Container oder, ohne Docker, übersprungen mit Warnung). Die Docker-Prüfung des Gates dient in diesem Zweig nur der Warnung, nicht der Skip-Entscheidung.
- [ ] **AK-A10 – Gleiche Tests:** GIVEN derselbe Stand WHEN die ausgelieferte Suite im Container und direkt auf macOS läuft THEN sind Anzahl und Namen der `✓`-/`✗`-Zeilen gleich, abgesehen von Temp-Pfaden in Testnamen, und das Ergebnis ist gleich. Das setzt AK-E1 voraus.
- [ ] **AK-A11 – Kein verschachtelter Container:** GIVEN die Suite läuft bereits im Container oder in CI WHEN sie `pre-push.sh` und damit `commands.test` echt aufruft THEN startet das Kommando keinen weiteren Container und keine Docker-Prüfung.

### B · Image und Werkzeuge

- [ ] **AK-B1 – Basis-Image per Digest:** GIVEN die Image-Definition WHEN man sie liest THEN ist das Basis-Image per Digest gepinnt, nicht nur per Tag.
- [ ] **AK-B2 – yq nur aus `install-yq.sh`:** GIVEN die Image-Definition WHEN yq installiert wird THEN geschieht das ausschließlich über `bash scripts/install-yq.sh`. `git` und `jq` kommen aus den Distributionspaketen des gepinnten Images.
- [ ] **AK-B3 – Wiederverwendung:** GIVEN ein bereits gebautes Image mit unveränderter Definition WHEN das Test-Kommando erneut läuft THEN wird nicht neu gebaut.
- [ ] **AK-B4 – Neubau bei Änderung:** GIVEN eine geänderte Image-Definition WHEN das Test-Kommando läuft THEN wird das Image neu gebaut und danach verwendet.
- [ ] **AK-B5 – Unprivilegiert:** GIVEN ein Container-Lauf WHEN die Suiten laufen THEN laufen sie als unprivilegierter Benutzer, ohne `--privileged`.
- [ ] **AK-B6 – Locale im Image:** GIVEN das Image WHEN `locale -a` im Container läuft THEN enthält die Ausgabe eine `de_DE`-UTF-8-Locale.

### C · Rückfall und Override

- [ ] **AK-C1 – Rückfall ohne Docker:** GIVEN `docker` fehlt oder die Docker-Umgebung läuft nicht, und eine Änderungsmenge außerhalb von `tasks/`/`docs/specs/` WHEN das Test-Kommando läuft THEN
  - werden beide Suiten nicht ausgeführt, weder im Container noch auf dem Host;
  - endet das Kommando mit Exit 0;
  - nennt eine deutlich sichtbare Warnung, dass lokal nicht getestet wurde und CI prüft (`factory-self-test`, `project-self-test`);
  - nennt die Warnung, wie man Docker startet und wie man den Host-Lauf erzwingt.
- [ ] **AK-C2 – Keine Frage beim Push und in Gates:** GIVEN Docker läuft nicht WHEN das Test-Kommando aus dem pre-push-Hook oder einem Pipeline-Gate läuft THEN fragt es nichts, liest nicht von `/dev/tty` und startet nie die Docker-Umgebung.
- [ ] **AK-C3 – Override für den Host:** GIVEN `FACTORY_FORCE_FULL_SUITE=1` WHEN das Test-Kommando läuft THEN laufen beide Suiten direkt auf dem Host, unabhängig von Docker-Zustand und Änderungsmenge, und die Ausgabe nennt den Override. Der Exit-Code ist der der Suiten.

### D · Docker-Prüfung beim Start (projekteigen, über `preflight.d/`)

- [ ] **AK-D1 – Docker läuft:** GIVEN die Docker-Umgebung läuft WHEN `start-work.sh` oder der Preflight von `run-pipeline.sh` startet THEN erscheint eine Zeile „✓ Docker-Umgebung läuft", und der Ablauf geht weiter.
- [ ] **AK-D2 – `docker` nicht installiert:** GIVEN `docker` ist nicht im `PATH` WHEN die Prüfung läuft THEN erscheint eine Warnung ohne Startangebot, und der Ablauf geht weiter.
- [ ] **AK-D3 – Startangebot mit Terminal:** GIVEN `docker` ist installiert, läuft aber nicht, und ein Terminal ist vorhanden WHEN die Prüfung läuft THEN erscheint eine Warnung und die Frage „Docker-Umgebung jetzt starten? [j/N]". Gelesen wird die Antwort über `/dev/tty`.
- [ ] **AK-D4 – Zustimmung:** GIVEN die Frage aus AK-D3 WHEN der Nutzer „j" antwortet THEN wird der Startbefehl ausgeführt und bis zu ~90 s auf `docker info` gewartet. Bei Erfolg erscheint „✓ Docker-Umgebung läuft", sonst eine Warnung. In beiden Fällen geht der Ablauf weiter.
- [ ] **AK-D5 – Ablehnung:** GIVEN die Frage aus AK-D3 WHEN der Nutzer „n" oder nur Enter eingibt oder die Antwort ausbleibt THEN wird nichts gestartet, und der Ablauf geht mit dem Hinweis auf den Rückfall weiter.
- [ ] **AK-D6 – Ohne Terminal:** GIVEN kein Terminal ist vorhanden (Claude-Session, GUI-Client, CI) WHEN die Prüfung läuft THEN erscheint nur die Warnung. Es gibt keine Frage, und die Docker-Umgebung wird nie gestartet.
- [ ] **AK-D7 – Startbefehl überschreibbar:** GIVEN die Umgebungsvariable für den Startbefehl ist gesetzt WHEN der Nutzer „j" antwortet THEN wird dieser Befehl statt `colima start` ausgeführt.
- [ ] **AK-D8 – Nie blockierend:** GIVEN ein beliebiger Ausgang der Prüfung (auch ein Fehler im Prüfskript) WHEN `start-work.sh` oder `run-pipeline.sh` läuft THEN ist deren Verhalten und Exit-Code wie ohne die Prüfung.
- [ ] **AK-D9 – Prüfungszeitpunkt:** GIVEN `start-work.sh` WHEN es startet THEN läuft die Prüfung vor Issue-Anlage und Worktree. GIVEN `run-pipeline.sh` WHEN es startet THEN läuft sie im Preflight vor dem ersten Agenten-Schritt.
- [ ] **AK-D10 – Tests mit Stubs:** GIVEN die Projekt-Suite WHEN sie läuft THEN prüft sie AK-D1 bis AK-D7 und AK-C1/C2 mit Stub-`docker` und Stub-Startbefehl, ohne echte VM.

### E · Locale-Erkennung (E2)

- [ ] **AK-E1 – Beide Schreibweisen:** GIVEN `locale -a` liefert `de_DE.UTF-8` (macOS) oder `de_DE.utf8` (Linux) WHEN die ausgelieferte Suite die Locale-Tests vorbereitet THEN laufen die Tests `#96` und `#341`, statt übersprungen zu werden.
- [ ] **AK-E2 – Fehlende Locale:** GIVEN keine der beiden Schreibweisen ist vorhanden WHEN die Suite läuft THEN werden die Tests wie bisher mit Hinweis übersprungen.

### F · Erweiterungspunkt `preflight.d/` (ausgeliefert)

- [ ] **AK-F1 – Ausführung:** GIVEN ausführbare Skripte in `scripts/project/checks/preflight.d/` WHEN `start-work.sh` oder der Preflight von `run-pipeline.sh` läuft THEN werden sie in lexikalischer Reihenfolge ausgeführt, und ihre Ausgabe ist sichtbar.
- [ ] **AK-F2 – Fehlt oder leer:** GIVEN das Verzeichnis fehlt oder ist leer WHEN die Skripte laufen THEN gibt es weder Fehler noch Warnung, und das Verhalten ist unverändert.
- [ ] **AK-F3 – Fehlschlag nur Warnung:** GIVEN ein Skript endet mit Exit-Code ungleich 0 WHEN es läuft THEN erscheint eine Warnung mit dem Skriptnamen, die übrigen Skripte laufen weiter, und der Exit-Code des Aufrufers bleibt unverändert.
- [ ] **AK-F4 – Ausführbar-Bit fehlt:** GIVEN eine Datei ohne Ausführbar-Bit in `preflight.d/` WHEN die Skripte laufen THEN erscheint eine Warnung mit Hinweis auf `chmod +x`, nie ein Abbruch.
- [ ] **AK-F5 – Terminal-Zugang:** GIVEN ein Skript in `preflight.d/` WHEN es läuft THEN kann es über `/dev/tty` mit dem Nutzer sprechen, sofern ein Terminal vorhanden ist. Eine umgeleitete Ausgabe des Aufrufers verhindert das nicht.
- [ ] **AK-F6 – Tests ausgeliefert, konsumenten-neutral:** GIVEN die ausgelieferte Suite WHEN sie läuft THEN prüft sie AK-F1 bis AK-F4 für beide Aufrufer, ohne Docker und ohne die Projektdateien dieses Repos vorauszusetzen.
- [ ] **AK-F7 – Konsument unverändert:** GIVEN ein Konsument ohne `preflight.d/` WHEN er `start-work.sh` oder `run-pipeline.sh` ausführt THEN sind Ausgabe und Verhalten wie vor dieser Task.

### G · yq-Pin für `linux/arm64`

- [ ] **AK-G1 – arm64-Pin:** GIVEN Linux auf `aarch64`/`arm64` WHEN `bash scripts/install-yq.sh` läuft THEN lädt es das arm64-Binary der gepinnten Version, prüft es gegen einen im Repo gepinnten SHA-256 und installiert es.
- [ ] **AK-G2 – amd64 unverändert:** GIVEN Linux auf `x86_64` WHEN das Skript läuft THEN ist das Verhalten wie bisher (gleiche Version, gleicher Pin).
- [ ] **AK-G3 – Fail-closed:** GIVEN eine nicht unterstützte Architektur oder ein abweichender SHA-256 WHEN das Skript läuft THEN bricht es mit Exit-Code ungleich 0 ab und installiert nichts.
- [ ] **AK-G4 – Tests:** GIVEN die vorhandenen Tests zu `install-yq.sh` (`#258`) WHEN sie laufen THEN decken sie zusätzlich die Auswahl nach Architektur ab, ohne Netzzugriff.

### H · macOS-Abdeckung in CI (E3)

> **Überholt durch #164:** Der Auslöser aus AK-H1 und AK-H2 gilt nicht mehr. Der Job läuft täglich auf `main` und per
> Handstart, nicht mehr bei PRs (Factory-ADR-067 Nachtrag 2026-12-28). AK-H3 und AK-H4 gelten weiter.

- [ ] **AK-H1 – Job:** GIVEN ein PR, der mindestens eine Datei unter `scripts/` oder eine `*.sh`-Datei ändert WHEN CI läuft THEN führt ein Job auf `macos-latest` mit der dort vorinstallierten bash 3.2 die volle ausgelieferte Suite aus.
- [ ] **AK-H2 – Nicht bei anderen PRs:** GIVEN ein PR ohne solche Änderungen WHEN CI läuft THEN startet der macOS-Job nicht.
- [ ] **AK-H3 – Nur Hinweis:** GIVEN der macOS-Job ist rot WHEN der PR gemergt werden soll THEN blockiert er den Merge nicht. Er steht nicht im Ruleset `protect-main`.
- [ ] **AK-H4 – Nur dieses Repo:** GIVEN ein Konsument WHEN er die Factory übernimmt THEN bekommt er den macOS-Job nicht.

### I · Dokumentation und Pflege

- [ ] **AK-I1 – ADR:** GIVEN der neue Erweiterungspunkt WHEN `/architecture` abgeschlossen ist THEN ist er als ADR oder als Nachtrag zum `pre-*.d`-Muster festgehalten. Darin ist auch geklärt, ob `preflight.d/` in `scripts/checks/customization-points.txt` gehört; der arm64-Pin ist erwähnt.
- [ ] **AK-I2 – Ownership:** GIVEN der PR WHEN `bash scripts/checks/ownership-check.sh` läuft THEN hat jede neue getrackte Datei genau eine Seite: Wrapper, Prüfskript und Image-Definition `project`, Erweiterungspunkt-Logik `factory`.
- [ ] **AK-I3 – Bedienhinweis:** GIVEN die Projekt-Doku (`PROJECT-CONTEXT.md` → „Build, Test, Lint" bzw. die Kommentare in `factory.config.yml`) WHEN man sie liest THEN steht dort, dass lokal Docker/colima erwartet wird, was ohne Docker passiert und wie man den Host-Lauf erzwingt.
- [ ] **AK-I4 – Keine Herkunftsbegriffe:** GIVEN die neuen und geänderten Dateien WHEN man sie nach den Begriffen aus `PROJECT-CONTEXT.md` → „Konventionen" durchsucht THEN gibt es keinen Treffer außerhalb der erlaubten Stellen.

## Fehlerszenarien

- [ ] **`docker info` hängt** (VM halb gestartet): Die Prüfung beim Start und das Test-Kommando brechen nach der kurzen Zeitgrenze ab und werten das als „läuft nicht". Das gilt auch auf macOS ohne `timeout`-Befehl.
- [ ] **Image-Neubau ohne Netz:** AK-A8 greift: rot mit Hinweis auf den gescheiterten Bau. Es gibt keinen stillen Rückfall auf „übersprungen", weil Docker ja läuft.
- [ ] **Startbefehl schlägt fehl oder fehlt** (z. B. `colima` nicht installiert): Es erscheint eine Warnung, der Ablauf geht weiter (AK-D8).
- [ ] **Abbruch mit Strg-C während des Container-Laufs:** Der Container wird entfernt, es bleiben keine laufenden Container zurück, und der Exit-Code ist ungleich 0.
- [ ] **Docker läuft, aber der Benutzer hat keine Rechte am Socket:** Das gilt als „läuft nicht", also Rückfall mit Warnung.
- [ ] **Arbeitsstand mit Dateinamen, die Leerzeichen oder Nicht-ASCII enthalten:** Sie kommen unverändert in den Container.
- [ ] **Mehrere Worktrees pushen gleichzeitig:** Die Container-Läufe stören sich nicht, und das Image wird nicht doppelt kaputt gebaut.

## Offene Fragen

Keine – beantwortet durch Factory-ADR-067 und die Technischen Notizen in `tasks/task-55-suite-im-linux-container.md` (`/architecture`, 2026-12-01).
