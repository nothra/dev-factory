# OPERATING – Factory optimal nutzen: Issue → Production, maximal automatisiert

> **Zweck:** Ein Runbook für den Alltag. Es zeigt den kürzesten verlässlichen Weg von einer
> Idee/einem Issue bis in die Produktion.
>
> **Leitbild:** *Der Mensch schärft die Anforderung, die Automatik führt sie aus.* Dieser Schnitt
> in **zwei Phasen** (schärfen ↔ umsetzen) ist das Leitmotiv der Factory – als Rahmen erklärt unter
> [Die zwei Phasen der Factory](#die-zwei-phasen-der-factory). Der
> **Standardweg ist automatisiert** (Abschnitt 1): ein Kommando fährt die ganze Pipeline bis zum
> merge-reifen PR, das Deploy-Gate trägt sie nach Production. Von Hand macht der Mensch bewusst nur
> zwei Dinge: die **Anforderung interaktiv schärfen** (Requirements, ggf. ADR) und die klar
> markierten **Entscheidungs-Gates** halten (Abschnitt 4). Wer volle Kontrolle über jeden Schritt
> will, nutzt den manuellen Fallback (Abschnitt 2).
>
> **Verhältnis zu anderen Dokumenten:**
> - **Was** die Factory ist und **warum** (Prinzipien, Pipeline-Übersicht): [`CLAUDE.md`](../../CLAUDE.md)
> - **Betriebsumgebung** des Projekts (Werkzeuge, Stages, Deploy-Gate): `docs/project/betrieb.md`
> - **Entscheidungen** (mit Alternativen): `docs/adr/` (Projekt) und [`docs/factory/adr/`](adr/) (Factory)
> - **Dieses Dokument** ist das prozedurale Bindeglied: die Reihenfolge der Handgriffe.

---

## Inhalt

- [Die zwei Phasen der Factory](#die-zwei-phasen-der-factory)
- [0. Einmal-Setup](#0-einmal-setup-pro-repo--pro-maschine)
- [1. Der automatisierte Weg (Default)](#1-der-automatisierte-weg-default)
- [2. Manuell / mit voller Kontrolle (Fallback)](#2-manuell--mit-voller-kontrolle-fallback)
- [3. Interrupts – wenn die Pipeline hält](#3-interrupts--wenn-die-pipeline-hält)
- [4. Menschen-Gates (nicht automatisierbar)](#4-menschen-gates-nicht-automatisierbar)
- [5. Wartung: Codify, Metriken, Post-Merge](#5-wartung-codify-metriken-post-merge)
- [Anhang: Branch-Protection richtig einordnen](#anhang-branch-protection-richtig-einordnen)

---

## Die zwei Phasen der Factory

Unabhängig davon, ob du automatisiert (Abschnitt 1) oder manuell (Abschnitt 2) arbeitest, zerfällt
jedes Feature in **zwei wesentliche Phasen**. Sie unterscheiden sich grundlegend in der **Rolle des
Menschen**:

| | **Phase 1 · Anforderung schärfen** | **Phase 2 · Umsetzung** |
|---|---|---|
| **Umfang** | Requirements, bei ADR-Trigger auch Architecture | Implement → Review↺ → Test → Refactor → Security → Codify → PR |
| **Rolle des Menschen** | Interaktion **Mensch ↔ Claude** – menschliches Urteil (*was* gebaut wird, *welche* Architektur) | Fleißarbeit (*wie* gebaut/getestet/reviewt wird) |
| **Automatisierbar?** | **Nein** – bleibt immer Handarbeit | **Ja** – vollautomatisiert, oder wahlweise Skill für Skill |
| **Start-Skript** | `bash scripts/start-work.sh "<beschreibung>"` → dann `/requirements`, ggf. `/architecture` | `PR_SHEPHERD=true bash scripts/run-pipeline.sh <task-id>` |

```
[Mensch]    Phase 1 · Anforderung schärfen        ◄─ immer interaktiv, nie automatisiert
            start-work.sh → /requirements → (ggf.) /architecture
 ═══════════════════════ Phasengrenze ═══════════════════════   ◄─ hier übernimmt die Automatik
[Automatik] Phase 2 · Umsetzung                    ◄─ vollautomatisiert ODER Skill für Skill
            run-pipeline.sh → implement → review↺ → test → refactor → security → codify → PR
```

> **Warum das zählt:** Der größte Qualitäts-Hebel liegt in Phase 1 – je schärfer Spec und
> Akzeptanzkriterien, desto verlässlicher läuft Phase 2. Deshalb bleibt Phase 1 **bewusst
> Handarbeit**: menschliches Urteil ist nicht automatisierbar. Phase 2 dagegen ist Fleißarbeit,
> die die Automatik übernimmt.
>
> **Automatisiert vs. manuell ist eine Frage von Phase 2, nicht von Phase 1.** Die beiden Wege in
> diesem Dokument unterscheiden sich **nur** darin, wie Phase 2 abläuft – ein Kommando
> ([Abschnitt 1](#1-der-automatisierte-weg-default)) gegen Skill für Skill
> ([Abschnitt 2](#2-manuell--mit-voller-kontrolle-fallback)). **Phase 1 ist in beiden Wegen
> identisch** und immer interaktiv (`start-work.sh` → `/requirements`, ggf. `/architecture`).
>
> **Kosten:** Die vollautomatisierte Phase 2 ist bequem, aber **teurer** – sie fährt 6+
> Claude-Sessions pro Feature hintereinander (deutlich mehr Token als interaktive Nutzung, Details
> in [Abschnitt 1.2](#12-automatik-laufen-lassen--ein-kommando-bis-zum-merge)).

---

## 0. Einmal-Setup (pro Repo / pro Maschine)

Diese Schritte sind einmalig. Danach greift die Automatik.

### 0.1 Lokale Werkzeuge (pro Entwickler-Maschine)

| Werkzeug | Zweck | Prüfen |
|----------|-------|--------|
| Laufzeit + Paketmanager des Projekts | Build/Test | siehe `docs/project/betrieb.md` → 0.1 |
| `gh` (authentifiziert) | Issues, PRs, Auto-Merge | `gh auth status` |
| `yq` | Config-Merge in `run-pipeline.sh` (Prerequisite) | `yq --version` |
| `claude` CLI (authentifiziert) | Skills, Stage-3-Pipeline | `claude --version` |

Projekt aufsetzen (Install, `.env.local`, lokale DB, Dev-Server): siehe `docs/project/betrieb.md` → 0.1.

### 0.2 Secrets für das Deploy-Gate (projektspezifisch)

Ob und welche Repository-Secrets ein Deploy-Gate braucht, ist Sache des Projekts: siehe
`docs/project/betrieb.md` → 0.2.

### 0.3 Production-Branch scharfschalten (projektspezifisch)

Die Aktivierungsreihenfolge für die Production-Entkopplung steht in
`docs/project/betrieb.md` → 0.3.

### 0.4 Async-Trigger scharfschalten (unbeaufsichtigte Pipeline in CI)

Voraussetzung für den **vollständig unbeaufsichtigten** Pfad ([1.3](#13-vollautomatisch-unbeaufsichtigt-in-ci)) –
Issues, die die Factory eigenständig abarbeitet (`factory-poll.yml`, CI-Stage `orchestrate`, ADR-008):

- Repo-Secret `ANTHROPIC_API_KEY` (oder `ANTHROPIC_BASE_URL`).
- Labels existieren bereits (`factory::run/running/done/failed/interrupted`).
- Optional Repo-**Variablen**: `FACTORY_MAX_RUNS_PER_DAY` (Default 5), `FACTORY_RUN_TIMEOUT` (Default 3600s).
- **claude-CLI gepinnt und verifiziert installieren** – Vorbedingung, nicht optional: der Step
  „Runtime bereitstellen" holt sie heute ungepinnt per `npm install -g` in einen Job mit
  `contents: write` + `issues: write` (+ `pull-requests: read`/`actions: read` seit nothra/tch-gastro-services#314,
  ADR-045 §8, für die Prozess-Metriken). Seam analog `install-yq.sh` → Issue
  [nothra/tch-gastro-services#290](https://github.com/nothra/tch-gastro-services/issues/290).
- Steuerung erfolgt **ausschließlich** über das Label `factory::run` am Issue (bewusst per Hand).
- **`schedule`-Trigger in `.github/workflows/factory-poll.yml` wieder eintragen** – er ist seit
  nothra/tch-gastro-services#284 entfernt (siehe unten); ohne ihn läuft der Poll nur auf manuelles `workflow_dispatch`.
  Dieser Punkt kommt **zuletzt**: er schaltet die Automatik scharf.

> Default **aus**. Ohne `factory::run`-Label und ohne API-Key passiert nichts – und seit nothra/tch-gastro-services#284
> zusätzlich ohne `schedule`-Trigger: Der Poll passiert nicht mehr von selbst, bleibt aber per
> `workflow_dispatch` auf Knopfdruck verfügbar (ADR-008, Update 2026-08-12).

### 0.5 Telemetrie (Token/Kosten) – Default an, nichts einzurichten

Seit nothra/tch-gastro-services#334 ist die Telemetrie **Teil jedes `run-pipeline.sh`-Laufs** und standardmäßig
**eingeschaltet** ([ADR-049](adr/049-telemetrie-persistenz-je-pipeline-lauf.md)). Es ist
nichts zu konfigurieren: Der Lauf setzt `CLAUDE_CODE_ENABLE_TELEMETRY=1` und
`OTEL_METRICS_EXPORTER=console` selbst, erntet am Ende die **Ist-Werte der CLI** und legt sie ab.

| Was | Wo / Wie |
|-----|----------|
| **Abschalten** | `bash scripts/run-pipeline.sh <task-id> --no-telemetry` – dann wird nichts aktiviert und nichts geschrieben |
| **Ablage** | `tasks/telemetry-<task-id>-<zeitstempel>.csv`, **getrackt in Git** – je Lauf eine Datei, ältere bleiben erhalten |
| **Spalten** | `run_timestamp, task_id, step_seq, step, metric, model, query_source, agent_name, value_type, value` |
| **Commit** | Der Lauf committet und pusht die CSV selbst, zwischen `/codify` und `/pr-shepherd` (danach wäre der PR gemergt). **Jeder Task-PR trägt darum eine Telemetrie-CSV im Diff.** |
| **Personendaten** | Ausgeschlossen per **Whitelist**: nur die obigen Spalten wandern in die Datei, nie `user.email`, `user.id`, `user.account_id`, `user.account_uuid`, `organization.id`, `session.id`. Der personenbehaftete Roh-Output wird nach der Ernte gelöscht und nie getrackt. |
| **Wenn etwas schiefgeht** | Fail-open: Format-Drift, gescheiterter Commit oder Push ändern den **Exit-Code des Laufs nicht**. Ein gescheiterter Push nimmt den Commit zurück – entweder committet *und* gepusht, oder gar nichts. |
| **Nicht erkanntes Format** | Wird laut gemeldet („Keine auswertbaren OTEL-Messwerte"), es entsteht **keine** leere Datei. |

Wofür: Modell-/Tier-Entscheidungen (ADR-038 `tier_by_size`, ADR-009-Kalibrierung) auf gemessenen
Kosten statt auf Annahmen. Bekannte Lücke: die Kosten von `/pr-shepherd` selbst fehlen, weil der
Commit vor diesem Schritt liegen muss.

`config/otel.env.example` bleibt als Vorlage für den manuellen Weg bzw. eine Gateway-Anbindung
bestehen; `run-pipeline.sh` sourct sie **nicht**. Die **Prozess**-Kennzahlen (Abschnitt 5)
brauchen die Telemetrie **nicht** – die zwei Ebenen aus ADR-006 bleiben getrennt.

### 0.6 Update-Workflow: Token `FACTORY_SYNC_TOKEN` (je Konsumenten-Repo)

Der Workflow `factory-update.yml` läuft täglich (und per `workflow_dispatch`), erkennt eine neuere
Factory-Version in `upstream.repo` und pflegt dafür **einen** PR auf dem Branch `chore/factory-update`
(Factory-ADR-063, Nachtrag E10–E15). Er merged nie; über den PR entscheiden die Gates und der Mensch.
Ohne `factory.lock` (z. B. im Factory-Repo selbst) ist der Lauf ein grüner No-op ohne Token.

**Anlegen (menschlicher Schritt, einmalig):**

1. GitHub → *Settings* → *Developer settings* → *Fine-grained personal access tokens* → *Generate new token*.
2. *Repository access:* **nur** das Konsumenten-Repo.
3. *Permissions* (Repository): **Contents** read and write, **Pull requests** read and write,
   **Workflows** read and write (eine Version, die eine Datei unter `.github/workflows/` ändert, ließe
   sich sonst nicht pushen); *Metadata: read* setzt GitHub selbst. Das öffentliche Quell-Repo liest der
   Token ohne eigenes Recht.
4. *Expiration:* höchstens **1 Jahr**; Ablaufdatum im Team-Kalender notieren.
5. Im Konsumenten-Repo das **Environment `factory-update`** anlegen (*Settings* → *Environments* → *New environment*):
   *Deployment branches and tags* → *Selected branches and tags* → Regel **`main`**; keine Pflicht-Reviewer (der Lauf ist
   täglich und unbeaufsichtigt). Darin unter *Environment secrets* das Secret **`FACTORY_SYNC_TOKEN`** hinterlegen.
   **Kein** gleichnamiges Repository-Secret anlegen: jeder `pull_request`-Workflow des Update-PRs sähe es und ließe sich
   von einer Release-Version, die eine Workflow-Datei ändert, auslesen. Das Environment-Secret sieht nur ein Job mit diesem
   Environment auf `main` – PR-Workflows auf `chore/factory-update` nicht (Factory-ADR-063, Nachtrag 2026-10-31 E17–E19).
   Voraussetzung: Environments mit Branch-Regel – für private Repos plan-abhängig, **vor der Einbindung prüfen**; wo sie
   fehlen, bleibt nur die manuelle Abholung (`factory-sync.sh`), ein Ersatz per Organisations-Secret wäre für PR-Workflows
   weiter sichtbar.

**Bestand umziehen (Repo mit Secret aus der Zeit vor dieser Aufteilung):** Wert im Environment `factory-update` als Secret
`FACTORY_SYNC_TOKEN` anlegen, danach das Repository-Secret gleichen Namens **löschen**. Solange es existiert, endet der Job
`guard` rot (gewollt) – das Update läuft dann nicht. Ein Environment-Secret überstimmt das Repository-Secret nur im
Environment-Job; PR-Workflows sähen das Repository-Secret weiter.

**Test-Lauf:** nach der Einrichtung `workflow_dispatch` **auf `main`** auslösen (von einem anderen Branch lehnt das
Environment den Lauf ab); der Lauf muss grün sein. Ob GitHub die Branch-Regel wie beschrieben durchsetzt, belegt einmal ein
Test-PR am echten Repo, dessen Workflow `${{ secrets.FACTORY_SYNC_TOKEN }}` ausgibt: erwartet wird ein leerer (maskierter) Wert.

**Aufbau des Workflows:** vier Jobs. `guard` (ohne Environment) prüft Lock und Repository-Secret, `preflight` und `publish`
(Environment `factory-update`) tragen das Token und führen nur Code aus `main` aus, `fetch` (ohne Secret) holt die neue Version
ab – nur dort läuft Code des noch ungeprüften Release – und übergibt das Ergebnis als `git bundle`. `publish` prüft es
(ein Commit auf `main`, keine Symlinks, keine geschützten Stellen im Manifest, nur erwartete Pfade, `factory.lock` = Manifest, Datei-Hashes) und erzeugt den Commit
neu. Restrisiko: ein bösartiges Release, das der Mensch im Update-PR nicht bemerkt – siehe Factory-ADR-063, Nachtrag 2026-10-31.

`fetch` führt den Release-Code nicht direkt auf dem Runner aus, sondern über `factory-update.sh` im Modus `fetch-isolated` in
einem unprivilegierten Container (ohne Capabilities, als Runner-Benutzer, ohne Runner-Dateien und ohne Token-Variablen, Checkout
nur lesend; Basis-Image per Digest gepinnt). Zurück kommt nur die Datei `update.bundle`, und danach folgt nur noch ihr Upload.
So erreicht der Release-Code das Runtime-Token des Laufs nicht, weder über `$GITHUB_ENV` noch per `sudo` aus dem Runner-Prozess.
Deshalb braucht der Job `fetch` Docker auf dem Runner. GitHub-gehostete Runner haben es; auf selbst gehosteten ohne Docker endet
`fetch` rot, ohne Rückfall auf eine Ausführung ohne Container. **Restrisiko für Caches:** Das Runtime-Token darf Caches im
Scope von `main` schreiben, die `pull_request`-Workflows lesen. Ein Ausbruch aus dem Container (Kernel- oder Docker-Fehler)
öffnete diesen Weg wieder. Betroffen sind nur Repos mit Caches (`actions/cache`, `setup-*` mit `cache`). Details: Factory-ADR-063,
Nachtrag 2026-11-20 (E28–E34).

Das Netz des Containers ist vom Host und von den Link-Local-Diensten der Cloud abgeschottet: Er hängt in einem eigenen
Docker-Netz (`factory-fetch`, ohne IPv6), und Regeln auf dem Runner sperren für ihn den Host selbst (Bridge-Gateway und jede
andere Host-Adresse), `169.254.0.0/16` (Metadaten-Dienst) und den Azure-WireServer `168.63.129.16` außer DNS. Das öffentliche
Internet bleibt erreichbar, die Abholung läuft unverändert. Die Regeln setzt `fetch` vor dem Container und räumt sie danach
wieder ab; dafür braucht der Runner **passwortloses `sudo` und `iptables`** (GitHub-gehostete Runner haben beides). Fehlt das,
endet `fetch` rot, bevor ein Container startet – ohne Rückfall auf ein Netz ohne Sperre. Den Nachweis im echten Container führt
der Job `fetch-container-smoke` der Factory-CI. Netz und Regeln tragen feste Namen; deshalb läuft nur ein `fetch` je Docker-Host
gleichzeitig (Lock `/tmp/factory-fetch.lock` per `flock`, bis 900 s Wartezeit, sonst rot) – auf selbst gehosteten Runnern mit
mehreren Instanzen müssen alle dasselbe `/tmp` sehen und die Datei schreiben dürfen (laufen sie unter verschiedenen Benutzern,
die Datei einmal mit passenden Rechten anlegen, sonst endet jede andere Instanz rot). Teilen sich Instanzen in eigenen Containern
nur den Docker-Daemon, greift der Lock **nicht** und nichts erkennt es (getrenntes `/tmp`): dann die Lock-Datei aus einem
gemeinsamen Verzeichnis einbinden oder `fetch` je Daemon auf einer Instanz laufen lassen. Hängt nach einem Abbruch noch
ein Container an `factory-fetch`, entfernt ihn der nächste Lauf (und der Abbau) selbst, **bevor** er die Regeln abräumt; bis dahin bleibt die Sperre bestehen. Gelingt das nicht, bleiben die Regeln stehen und der Lauf endet rot (von Hand: `docker ps -aq --filter network=factory-fetch`, dann `docker rm -f`). Auf selbst gehosteten
Runnern sperrt die Regel auch einen DNS-Resolver auf dem Host selbst. **Restrisiko im Netz:** Der Container erreicht weiter das Internet (Datenabfluss
von Inhalten des Checkouts), DNS am WireServer und private Netze (RFC1918) außerhalb des Hosts; auf selbst gehosteten Runnern
kann dort mehr liegen. Details: Factory-ADR-063, Nachtrag 2026-11-21 (E35–E41, Restrisiken 1–6).

**Warum ein PAT und nicht `GITHUB_TOKEN`:** Pushes und PRs mit dem eingebauten Token lösen keine
`pull_request`-Workflows aus – die Gates am Update-PR liefen nie. Der eingebaute Token bleibt im
Workflow auf `contents: read`; das Skript liest ihn nie.

**Ablauf und Rotation:** Vor dem Ablauf einen neuen Token mit denselben Rechten anlegen, das Secret im
Environment `factory-update` überschreiben und den alten Token löschen. Danach einmal `workflow_dispatch` auf `main`
auslösen: der Lauf muss grün sein.

**Symptom „Lauf rot: Token"** – Meldung `FACTORY_SYNC_TOKEN fehlt …`, `… wird abgelehnt …` oder
`… hat kein Schreibrecht …`: Secret fehlt (oder liegt im falschen Kontext – als Repository-Secret statt im Environment
`factory-update`, oder der Lauf kam nicht von `main`), Token abgelaufen bzw. widerrufen oder Rechte zu knapp. Das
Skript prüft das Token bei vorhandenem Lock **bei jedem Lauf zuerst**, auch ohne neue Version – ein
abgelaufener Token fällt am nächsten Tag auf, nicht erst beim nächsten Release. Die Rechteprüfung liest
`permissions.push` des Repos; ob GitHub dort die Rechte eines Fine-grained-Tokens oder die Rolle seines
Besitzers meldet, ist noch nicht am echten Repo belegt. Fehlt dem Token nur *Contents: write* bzw.
*Pull requests: write*, kann der Lauf daher erst beim Push bzw. beim Anlegen des PRs rot werden – rot
bleibt er in jedem Fall. Abhilfe: Token wie oben neu anlegen bzw. rotieren.

**Branch-Besitz:** `chore/factory-update` gehört dem Workflow. Steht der PR schon auf der neuesten
Version, bleibt der Branch unberührt; bei einer neueren Version wird er von `main` neu aufgebaut, eigene
Commits entfallen dann. Ein ohne Merge geschlossener PR sperrt seine Version – erst eine neuere wird wieder
angeboten. Der Update-PR braucht kein Issue (Ausnahme im Gate `pr-closes-issue`, nur für diesen Branch im
selben Repo).

#### Zweites Token: `FACTORY_CREATE_ISSUE_TOKEN` (Factory-Funde aus CI, je Konsumenten-Repo, optional)

`create_factory_issue` legt einen Factory-Fund im Factory-Repo (`upstream.repo`) an. In CI läuft das im Job `factory-poll`
von `factory-poll.yml`, dessen eingebautes `GITHUB_TOKEN` auf das Factory-Repo kein Recht hat – ohne dieses zweite Token
landet jeder Fund aus CI per F8 in der Task-Datei. `FACTORY_SYNC_TOKEN` taugt dafür nicht: ein Fine-grained Token hat für alle
ausgewählten Repos dieselben Rechte und dürfte im Factory-Repo dann auch Code, PRs und Workflows schreiben. Ist das Token
gesetzt, nutzt der Seam es **nur** für Duplikat-Suche und Anlage im Factory-Repo; alle anderen `gh`-Aufrufe bleiben beim
eingebauten Token (Factory-ADR-063, Nachtrag 2026-12-08 E67–E72). Im Factory-Repo selbst (ohne `factory.lock`) wird es nie
gelesen.

**Anlegen (menschlicher Schritt, einmalig):**

1. GitHub → *Settings* → *Developer settings* → *Fine-grained personal access tokens* → *Generate new token*.
2. *Repository access:* **nur** das Factory-Repo (`upstream.repo`).
3. *Permissions* (Repository): **nur Issues: Read and write**; *Metadata: read* setzt GitHub selbst.
4. *Expiration:* höchstens **1 Jahr**. Das Ablaufdatum im Betriebsdokument des Projekts (`docs/project/betrieb.md`) und
   im Team-Kalender notieren.
5. Im Konsumenten-Repo das **Environment `factory-poll`** anlegen: *Deployment branches and tags* → *Selected branches and
   tags* → Regel **`main`**, keine Pflicht-Reviewer. Darin das Environment-Secret **`FACTORY_CREATE_ISSUE_TOKEN`** hinterlegen.
   **Kein** gleichnamiges Repository-Secret anlegen: jeder `pull_request`-Workflow sähe es. Nicht das Environment
   `factory-update` mitbenutzen: der Agent-Job liefe dann im Environment des Sync-Tokens. Existiert das Environment nicht, legt
   GitHub es beim ersten Lauf ohne Regel und ohne Secret an; der Wert ist dann leer und Funde gehen wie bisher per F8 in die
   Task-Datei. Mit Branch-Regel startet der Poll-Job nur noch von `main`.

**Restrisiko:** Der Agent der Pipeline sieht das Token in seiner Umgebung und könnte `gh` am Seam (und an dessen
Inhaltsprüfung) vorbei aufrufen. Der Wirkradius bleibt *Issues: Read and write* im Factory-Repo (E70); einen Guard-Job wie
`guard` in `factory-update.yml` gibt es dafür bewusst nicht (E71).

**Test-Lauf:** `workflow_dispatch` von `factory-poll.yml` **auf `main`** auslösen. Der Job muss im Environment `factory-poll`
starten; ein Lauf von einem anderen Branch wird abgelehnt.

**Ablauf und Rotation:** Vor dem Ablauf ein neues Token mit denselben Rechten anlegen, das Secret im Environment
`factory-poll` überschreiben, das alte Token löschen und das neue Ablaufdatum an beiden Stellen nachtragen (Betriebsdokument,
Team-Kalender).

**Symptom „Fund nicht übertragen"** – Meldung `create_factory_issue: Anlage im Factory-Repo … mit FACTORY_CREATE_ISSUE_TOKEN
gescheitert …` und ein Eintrag im Abschnitt „Factory-Funde (nicht übertragen)" der Task-Datei (F8): Token abgelaufen,
widerrufen oder Rechte zu knapp. Es gibt bewusst keinen Rückfall auf den Login (E69), damit ein abgelaufenes Token am ersten
Fund auffällt. Abhilfe: Token wie oben rotieren; den F8-Eintrag danach von Hand als Issue übertragen.

### 0.7 Required Check `factory-integrity` eintragen (je Konsumenten-Repo, nach dem ersten Merge)

Das Integritäts-Gate (Job `factory-integrity`, §5.5a) schützt erst, wenn das Ruleset `protect-main` den Merge davon abhängig
macht – lokale Hooks sind per `--no-verify` umgehbar (Factory-ADR-029, Nachtrag „ADR-063 / `factory-integrity`"). Im
Factory-Repo selbst entfällt der Schritt: dort ist der Job ein No-op und kein Required Check.

**Reihenfolge (menschlicher Schritt, einmalig):**

1. Erst die Erst-Einbindung (mit `factory-ci.yml` und dem Job `factory-integrity`) nach `main` mergen.
2. **Danach** im Ruleset `protect-main` (*Settings* → *Rules* → *Rulesets*) unter *Require status checks to pass*
   `factory-integrity` hinzufügen – zusätzlich zu den bestehenden Checks, sonst nichts ändern. Die UI schlägt nur kürzlich
   gelaufene Checks vor; der Name lässt sich auch eintippen.
3. Soll-Ist-Abgleich mit dem `gh api`-Befehl aus dem Nachtrag in Factory-ADR-029: `checks` = bisherige Liste plus
   `factory-integrity`, `enforcement`, `bypass`, `strict` und `merge` unverändert.
4. Offene PRs, deren Branch `factory-integrity` noch nicht enthält (vor der Einbindung abgezweigt), hängen danach auf
   „Expected – Waiting for status": gegen `origin/main` rebasen (bei Factory-PRs über `/pr-shepherd`).

Begründung der Reihenfolge, Abhilfe bei zu frühem Eintragen und das **Notfallverfahren** (Factory-Repo, Tag oder
Release-Manifest nicht erreichbar → Check blockiert fail-closed alle PRs) stehen kanonisch im Nachtrag in Factory-ADR-029.

### 0.8 Required Check `task-checkboxes` eintragen (jedes Repo, nach dem Merge des Workflows)

Das Task-Checkbox-Gate (Workflow `factory-task-checkboxes.yml`, Job `task-checkboxes`) lehnt einen Nicht-Draft-PR ab, solange
die Task-Datei eine offene Checkbox hat – blockierend aber erst als Required Check in `protect-main` (Factory-ADR-029,
Nachtrag „Task-Checkbox-Gate"). Gilt für Konsumenten **und** das Factory-Repo.

**Reihenfolge (menschlicher Schritt, einmalig):**

1. Erst den PR, der `factory-task-checkboxes.yml` einbringt (Update-PR bzw. Erst-Einbindung), nach `main` mergen.
2. **Danach** im Ruleset `protect-main` unter *Require status checks to pass* `task-checkboxes` hinzufügen – zusätzlich zu
   den bestehenden Checks, sonst nichts ändern.
3. Soll-Ist-Abgleich mit dem `gh api`-Befehl aus Factory-ADR-029: `checks` = bisherige Liste plus `task-checkboxes`.
4. Offene PRs, deren Branch den Workflow noch nicht enthält, hängen danach auf „Expected – Waiting for status": gegen
   `origin/main` rebasen (bei Factory-PRs über `/pr-shepherd`).

---

## 1. Der automatisierte Weg (Default)

So läuft ein Feature standardmäßig – **maximal automatisiert**. Der Mensch macht bewusst nur den
ersten Schritt (Anforderung schärfen) interaktiv; danach orchestriert **ein Kommando** die
komplette Pipeline bis zum merge-reifen PR, und das Deploy-Gate trägt den Merge nach Production.

```
[Mensch]  1.1  Anforderung interaktiv schärfen  (/requirements, ggf. /architecture)
   │
[Automatik] 1.2  run-pipeline.sh  → implement → review↺ → test → refactor → security → codify → PR
   │              (hält deterministisch an den Menschen-Gates aus Abschnitt 4)
   ▼
[Automatik] 1.4  Merge → Deploy-Gate → Production
```

### 1.1 Anforderung schärfen (Mensch, interaktiv) — bleibt Handarbeit

**Dieser Schritt wird bewusst *nicht* automatisiert.** Hier entsteht der größte Hebel für Qualität:
Je schärfer Spec und Akzeptanzkriterien, desto verlässlicher läuft die nachfolgende Automatik. Die
Empfehlung lautet daher unverändert – **interaktiv mit einem Menschen**:

```bash
bash scripts/start-work.sh "<kurzbeschreibung>" [branch-typ]   # Issue + eigener Worktree + Draft-PR
```

`start-work.sh` legt Issue, **eigenen git-Worktree** (Isolation, siehe git-workflow.md) und Draft-PR
an; **Task-ID = Issue-Nummer** (ADR-013). Der Worktree gehört der **Task, nicht der Session**:
`/requirements` und das spätere `/implement` laufen im **selben** Worktree (die geschärfte Spec liegt
als Commit auf genau diesem Branch) – eine *frische Claude-Session* für den Implement-Schritt ist gut
für die Kontext-Hygiene, ein *frischer Working Tree* wäre falsch. In den ausgegebenen Worktree
wechseln, dann:

1. **`/requirements <id>`** – Spec + Akzeptanzkriterien **interaktiv schärfen** (`docs/specs/spec-<id>-*.md`,
   Task-Datei befüllt). Rückfragen jetzt klären, nicht später.
2. **Bei ADR-Trigger** (Technologie-/Architektur-/Schnittstellen-/Irreversibel-Entscheidung, siehe
   [4.1](#41-architektur-entscheidung-adr-trigger)): **`/architecture <id>`** – die Entscheidung
   interaktiv treffen und als ADR festhalten, **bevor** die Automatik implementiert.
3. **Beschreibende Labels** ans Issue hängen – zwei Achsen, nicht eine Liste (kanonisch in
   [`git-workflow.md`](guidelines/git-workflow.md) → „GitHub-Labels"): **genau ein Art-Label**
   (`bug` · `enhancement` · `documentation`) plus **null bis mehrere Aspekt-Labels**
   (`security` · `tech-debt` · `test` · `factory-pipeline`).

> Faustregel: Alles, was menschliches Urteil braucht (was gebaut wird, welche Architektur), gehört
> vor die Automatik. Alles, was Fleißarbeit ist (wie es gebaut/getestet/reviewt wird), übernimmt sie.

### 1.2 Automatik laufen lassen — ein Kommando bis zum Merge

Wenn die Anforderung steht, orchestriert **ein** deterministisches Skript die restlichen Schritte
(Agenten werden aufgerufen – nicht umgekehrt):

```bash
PR_SHEPHERD=true bash scripts/run-pipeline.sh <task-id>   # implement→review↺→test→refactor→security→codify→PR-Lifecycle
bash scripts/run-pipeline.sh <task-id> --dry-run          # zeigt nur, was liefe (keine Claude-Aufrufe)
bash scripts/run-pipeline.sh <task-id> --no-telemetry     # ohne Telemetrie-Erhebung (Default: an, 0.5)
```

Ohne `PR_SHEPHERD=true` endet der Lauf am merge-reifen Stand; mit ihm fährt er zusätzlich den
PR-Lifecycle bis zum (Auto-)Merge. **Eigenschaften:**

- **Preflight:** PROJECT-CONTEXT ohne Platzhalter, sauberer Working Tree, Spec empfohlen (fehlt sie,
  Warnung → erst 1.1), stale Interrupt-Sentinel wird entfernt.
- **Review-Loop** mit **Circuit Breaker**: `MAX_REVIEW_ITERATIONS` (Default 2) – danach `exit 2`,
  Mensch übernimmt.
- **Security-Gate (fail-closed, nothra/tch-gastro-services#312):** Es passiert **nur ein eindeutiges `PASSED`** – alles
  andere (`NEEDS_FIXES`, fehlender Report, Report ohne auswertbaren Verdict-Anker) bricht vor dem
  Merge ab. Im `--dry-run` wird das Gate übersprungen (dort läuft kein Skill, also entsteht auch
  kein Report).
- **Hält an den Menschen-Gates** (`FACTORY_STAGE=3`): Erkennt ein Agent eine nicht automatisierbare
  Entscheidung, ruft er `raise-interrupt.sh` und die Pipeline **stoppt hart** (ADR-004, Abschnitt 3).
  Kein stiller Durchlauf.
- **Kosten-Hebel** (Env-Vars): `CLAUDE_MODEL_HEAVY`, `CLAUDE_MODEL_LIGHT`, `CLAUDE_MODEL` (globaler
  Override), `MAX_TURNS`. Tier/Turns pro Skill aus `factory.defaults.yml` (optional
  `factory.config.yml`, ADR-009). Das Turn-Budget von `/implement` ist nach der AK-Zahl der Spec
  gestaffelt (`skills.implement.max_turns_by_size`, Factory-ADR-065) – auch für die
  Rework-Iterationen nach `/review`; `MAX_TURNS` sticht die Staffelung.
- **Spec ist Vorbedingung (Factory-ADR-065):** Fehlt `docs/specs/spec-<id>-*.md`, fehlt dort der
  Abschnitt `## Akzeptanzkriterien` oder enthält er keine Checkbox-Zeile, bricht der Lauf im
  Preflight ab (Exit ≠ 0, auch mit `--dry-run` und `MAX_TURNS`) – vorher `/requirements <id>`.

> **Kosten:** Der Lauf fährt 6+ Claude-Sessions pro Feature hintereinander – deutlich mehr Token als
> interaktive Nutzung. Die **Task-Datei** wird von der Automatik abgeschlossen; die letzte Checkbox
> `Fertig / PR erstellt` muss **vor** dem Merge im Branch stehen (Guardrail aus nothra/tch-gastro-services#63) – bei
> `PR_SHEPHERD=true` setzt sie `/pr-shepherd` (Schritt 6), sonst setzt du sie selbst vor dem Merge ([2.2](#22-vor-dem-merge-task-datei-auf-dem-branch-abschließen-)).
> Der Required Check `task-checkboxes` (Workflow `factory-task-checkboxes.yml`, Factory-Issue #76) lehnt einen
> Nicht-Draft-PR ab, solange die Task-Datei eine offene Checkbox hat.

### 1.3 Vollautomatisch, unbeaufsichtigt in CI

Für Issues, die ganz ohne lokale Session laufen sollen: das Issue mit **`factory::run`** labeln.
`factory-poll` (ADR-008) nimmt das älteste solche Issue und fährt
`run-pipeline.sh` selbst – **fail-closed hinter dem Budget-Guard** (Label-Eintrittstür +
Concurrency=1 + Tageskappe). Voraussetzung: Async-Trigger scharfgeschaltet ([0.4](#04-async-trigger-scharfschalten-unbeaufsichtigte-pipeline-in-ci)).

> **Stand heute:** Der Poll läuft **nicht** von selbst – der `schedule`-Trigger ist seit nothra/tch-gastro-services#284
> entfernt, `workflow_dispatch` ist der einzige Auslöser. Ein gelabeltes Issue wird also erst
> abgearbeitet, wenn der Workflow von Hand gestartet oder der Schedule per [0.4](#04-async-trigger-scharfschalten-unbeaufsichtigte-pipeline-in-ci)
> wieder eingetragen wird.

> Auch hier gilt 1.1: Ohne lokale `/requirements`-Sitzung ist der **Issue-Text die Spec**. Der
> unbeaufsichtigte Pfad ist nur so gut wie die Anforderung im Issue – gut spezifizieren oder vorher
> interaktiv schärfen. `factory::run` bewusst nur an dafür vorbereitete Issues, nie an rohe
> Backlog-/Doku-Issues ([4.4](#44-auslöser-des-auto-triggers)).

### 1.4 Was nach dem Merge automatisch passiert

Kein Handgriff mehr – der Merge auf `main` löst die Kette nach Production aus: das **Deploy-Gate
des Projekts** prüft (Gate rot → **kein** Promote, Production bleibt auf dem letzten Stand).
Ablauf im Einzelnen im Projekt: `docs/project/betrieb.md` → 1.4.

---

## 2. Manuell / mit voller Kontrolle (Fallback)

Wenn du **jeden Schritt selbst fahren** willst (enger Blick auf ein heikles Feature, Lernen, oder
ein Schritt braucht durchgehend dein Urteil), fährst du **Phase 2** Skill für Skill – **Stage 2,
interaktiv**. **Phase 1** ([Die zwei Phasen](#die-zwei-phasen-der-factory)) bleibt identisch zu
Abschnitt 1: Der Einstieg (1.1: `start-work.sh` + `/requirements` + ggf. `/architecture`) ist
derselbe; nur danach fährst du statt `run-pipeline.sh` die Schritte von Hand.
**Empfohlen: eine Task = eine Claude-Session** (Kontext-Hygiene, kein technisches Gate –
Details und Ausnahmen in `docs/factory/guidelines/git-workflow.md` → „Eine Task = Eine Session").

### 2.1 Die Pipeline-Schritte einzeln

Reihenfolge wie in `CLAUDE.md`. Jeder Skill schreibt seinen Output in Dateien (kein
Gesprächsgedächtnis nötig).

| # | Skill | Wann nötig | Ergebnis / Gate |
|---|-------|-----------|-----------------|
| 1 | `/requirements <id>` | fast immer (siehe [1.1](#11-anforderung-schärfen-mensch-interaktiv--bleibt-handarbeit)) | Spec + Akzeptanzkriterien in `docs/specs/spec-<id>-*.md` |
| 2 | `/architecture <id>` | **nur bei ADR-Trigger** ([Abschnitt 4](#4-menschen-gates-nicht-automatisierbar)) | ADR in `docs/adr/` |
| 3 | `/implement <id>` | immer | TDD Red→Green→Refactor; Lint + Tests grün |
| 4 | `/review <id>` | immer | `tasks/review-<id>.md`, Verdict `APPROVED` / `NEEDS_REWORK` |
| ↺ | (bei `NEEDS_REWORK`) | zurück zu `/implement` | max. **3** Iterationen (Circuit Breaker), dann eskalieren |
| 5 | `/test <id>` | immer | Test-Suite vollständig, Coverage ≥ 80 % (neuer Code: 100 % erwartet) |
| 6 | `/refactor <id>` | immer | Clean-Code-Pass, **kein** neues Verhalten, Tests bleiben grün |
| 7 | `/security-review <id>` | immer (letztes Gate vor Merge) | `tasks/security-<id>.md`, `PASSED` / `NEEDS_FIXES` |
| 8 | `/codify <id>` | immer | `tasks/codify-<id>.md`; Learnings → Regeln in `CLAUDE.md`/Guidelines, Lessons + `lessons/INDEX.md` (Projekt: `PROJECT-CONTEXT.md`) |

Alternativer Einstieg statt 1: **`/bug-fix <id>`** – von Bug/Stacktrace statt Spec
(Reproduzieren → Isolieren → Beheben → Verifizieren).

### 2.2 Vor dem Merge: Task-Datei **auf dem Branch** abschließen ⚠️

**Guardrail (aus nothra/tch-gastro-services#63):** Die letzte Checkbox `Fertig / PR erstellt` und alle Abschluss-Notizen
müssen **im Feature-Branch** gesetzt sein, **bevor** der Merge läuft. Nach dem Merge liegt die
Datei auf `main` und ist nur noch über einen **neuen** PR änderbar (Direkt-Commit auf `main` ist
verboten) – für ein Häkchen unverhältnismäßig.

Konkret vor `/pr-shepherd` bzw. vor dem eigenen Merge:

- [ ] Alle Status-Checkboxen in `tasks/task-<id>-*.md` bis `Codify ausgeführt` abgehakt; `Fertig / PR erstellt`
      setzt `/pr-shepherd` in Schritt 6 – ohne Shepherd setzt du ihn selbst und pushst, bevor du den Draft auflöst.
      Das Merge-Gate `task-checkboxes` (Factory-Issue #76) prüft jede offene Checkbox der Datei, auch Akzeptanzkriterien.
- [ ] Review `APPROVED`, Security `PASSED`, Codify ausgeführt.
- [ ] Bewusst offen gelassene Nitpicks als Backlog notiert (nicht stillschweigend).
- [ ] Änderungen committet und gepusht.
- [ ] `docs/CHANGELOG.md` `[Unreleased]` ergänzt (Konvention des Repos).

### 2.3 Rebasen, PR grün, mergen

```bash
git fetch origin && git rebase origin/main       # linear halten, Rebase statt Merge
git push --force-with-lease                       # nach Rebase
```

Dann **`/pr-shepherd <id>`** – fährt den PR-Lifecycle bis Auto-Merge: Rebase, CI abwarten,
Approval, Merge. Läuft ein Schritt gegen eine menschliche Entscheidung, **hält** der Shepherd via
Interrupt ([Abschnitt 3](#3-interrupts--wenn-die-pipeline-hält)). Danach greift automatisch das
Deploy-Gate ([1.4](#14-was-nach-dem-merge-automatisch-passiert)).

---

## 3. Interrupts – wenn die Pipeline hält

Ein Interrupt ist **kein Fehler**, sondern ein deterministischer Stopp-Punkt: eine Entscheidung
liegt beim Menschen (ADR-004). Signal = Datei `tasks/INTERRUPT-<id>.md`; Audit-Spur =
`tasks/interrupt-log.jsonl` (Quelle der Autonomie-Rate, ADR-006). Nach Klärung: Ursache beheben,
Sentinel wird beim nächsten Lauf im Preflight entfernt, dann Pipeline neu starten.

| Typ | Ausgelöst von | Bedeutung | Was der Mensch tut |
|-----|---------------|-----------|--------------------|
| `ADR` | `/implement` (Stage 3) | ADR-Trigger erkannt (Technologiewahl / Architekturmuster / Schnittstellen-Vertrag / irreversible Folge) | `/architecture <id>` fahren, ADR schreiben, Pipeline neu starten |
| `MISSING_INFO` | `/bug-fix`; jeder Pipeline-Skill unter `FACTORY_STAGE=3` (`/implement`, `/review`, `/test`, `/refactor`, `/security-review`, `/codify` – Stage-3-Regel „Interrupt statt Rückfrage", #81) | Bug nicht reproduzierbar – Angaben fehlen; bzw. offener Punkt, den der Schritt nicht autonom auflösen kann (fehlende Information, offenes Akzeptanzkriterium, Entscheidung des Menschen) | fehlende Infos liefern bzw. die im Sentinel genannte Aktion ausführen, erneut starten |
| `REVIEW_CONFLICT` | `/pr-shepherd` | Review-Kommentare widersprüchlich / unklar | Review klären, dann fortsetzen |
| `MERGE_CONFLICT` | `/pr-shepherd` | Rebase/Merge-Konflikt | Konflikt lokal auflösen, pushen |
| `CI_FAILURE` | `/pr-shepherd` | CI rot, nicht selbst behebbar | Ursache fixen, CI grün, fortsetzen |
| `APPROVAL_PENDING` | `/pr-shepherd` | Review-Approval fehlt | menschliches Approval einholen |
| `POST_MERGE_FAIL` | `post-merge-verify.sh` | deployte Umgebung verhält sich falsch (CI-grün ≠ Prod-grün) | Deployment prüfen, ggf. Rollback, neu verifizieren |
| `INCOMPLETE_OUTCOME` | `run-pipeline.sh` (Endzustands-Verifikation, ADR-040); `/pr-shepherd` Schritt 6 (Merge-Gate rot oder Endzustand nach dem Merge-Befehl nicht erreicht, Factory-Issue #76) | Lauf würde Erfolg melden, aber der reale Endzustand stimmt nicht (uncommittet/ungepusht, oder PR Draft bzw. weder gemergt noch Auto-Merge scharf) | realen Endzustand herstellen (pushen / PR aus Draft holen / Merge freigeben; bei rotem Merge-Gate die offene Checkbox abhaken oder als eigene Task erfassen und die uncommittete Task-Datei committen), dann neu starten |
| `PUSH_GATE_BLOCKED` | `/pr-shepherd` | fremdes, den Push-Gate blockierendes getracktes Artefakt (z. B. versehentlich committete Coverage-Ausgaben) | Artefakt bewusst bereinigen/entfernen (kein autonomes `git rm --cached`), dann fortsetzen |

Manuell einen Interrupt setzen (z. B. um einen Stage-3-Lauf gezielt anzuhalten):

```bash
bash scripts/raise-interrupt.sh <task-id> <TYP> "<nachricht>" ["<empfohlene aktion>"]
```

Im **Async-Trigger** (0.4) unterscheidet `factory-poll.sh` sauber: Interrupt-Sentinel vorhanden →
Label `factory::interrupted` (menschliche Entscheidung); sonst `factory::failed` (echter Fehler).

---

## 4. Menschen-Gates (nicht automatisierbar)

Diese Entscheidungen darf die Automatik **nicht** allein treffen. Sie sind bewusste Halte-Punkte –
auch (und gerade) im automatisierten Weg aus Abschnitt 1.

### 4.1 Architektur-Entscheidung (ADR-Trigger)

`/implement` prüft als **Schritt 0** vier Trigger-Kategorien (Spec-002 / ADR-002). Feuert eine,
**stoppt** der Agent:

1. **Technologiewahl** – neue Library/Framework/Datenbank/externer Dienst.
2. **Architekturmuster** – z. B. Wechsel zu Event-Driven, neue Schicht, Query-Modell.
3. **Schnittstellen-Vertrag** – öffentliche API/DB-Schema-Vertrag mit Außenwirkung.
4. **Langfristige/irreversible Konsequenz** – teuer rückgängig zu machen.

→ **Aktion:** `/architecture <id>` → ADR in `docs/adr/` (mit Alternativen), dann weiter. Am besten
schon **vorab** interaktiv in [1.1](#11-anforderung-schärfen-mensch-interaktiv--bleibt-handarbeit)
klären. In Stage 2 fragt der Agent interaktiv; in Stage 3 löst er den `ADR`-Interrupt aus.

### 4.2 Security-Freigabe

`/security-review` ist das **letzte Gate vor Merge**. Ergebnis `NEEDS_FIXES` = **Stopp**:
kritische/wichtige Findings werden behoben (nicht wegdiskutiert). Allgemeiner gilt seit nothra/tch-gastro-services#312
fail-closed: weiter geht es nur mit einem eindeutigen `PASSED` – ein fehlender oder mehrdeutiger
Verdict stoppt genauso. Bewusst akzeptierte Rest-Punkte gehören **begründet** in den Report und
als Backlog-Issue heraus – nie stillschweigend.

### 4.3 Destruktive Produktions-Migrationen

Automatisch laufen nur **additive/geprüfte** Migrationen. Destruktive Migrationen mit echtem
Produktions-Datenbestand sind ein **Menschen-Gate**: eigene ADR, Datensicherung/Rücklaufplan,
manuell kontrolliert fahren. Die Regeln des Projekts dazu: `docs/project/betrieb.md` → 4.3.

### 4.4 Auslöser des Auto-Triggers

Das Label `factory::run` an ein Issue zu hängen ist eine **bewusste menschliche Handlung** – es
gibt das Issue zur unbeaufsichtigten Bearbeitung frei ([1.3](#13-vollautomatisch-unbeaufsichtigt-in-ci)).
Nie an reine Backlog-/Doku-Issues.

---

## 5. Wartung: Codify, Metriken, Post-Merge

### 5.1 Self-Improvement (`/codify` nach jedem Feature)

> „Jeder Bug, den die KI einführt, wird zur Regel, die den nächsten verhindert."

`/codify <id>` extrahiert Learnings → neue Regeln in `CLAUDE.md`, den Guidelines oder als
ausgelagertes Stolperstein-Learning mit Index-Zeile in `docs/factory/lessons/INDEX.md` (generisch) bzw.
`docs/factory/PROJECT-CONTEXT.md` (projektspezifisch; ADR-037, Nachtrag #44). Wohin ein Learning gehört – Factory- oder
Projekt-Lesson, im Konsumenten Issue `lesson-vorschlag` im Factory-Repo –, regelt allein
[`git-workflow.md` → „Fund-Ablage: Factory oder Projekt"](guidelines/git-workflow.md) (Factory-ADR-063 E43). **Achtung:** `CLAUDE.md` und die Guidelines liegen im
`@import`-Dauerkontext und stehen seit
[ADR-047](adr/047-import-kontext-guidelines-nach-erzwungenheit.md) §4 unter einem harten
Deckel – wächst die Summe über die Grenze, wird der Push rot. Faustregeln aus der Praxis:

- **Stack-spezifisch** (Framework-, Datenbank-, Test-Stack des Projekts …) → Volltext als Lesson am Ort nach
  „Fund-Ablage" (s. o.) + Index-Zeile, **nicht** die stack-agnostischen Guidelines.
- **Kanonische Quelle referenzieren:** taucht eine Regel mehrfach auf (Skill + Persona + Spec),
  jede Kopie auf die Quelle verweisen und beim Update **alle** synchronisieren.
- **Kein Check-Skript aus Reflex:** ein Gate nur, wenn der Fehler verlässlich grep-bar **und**
  wiederkehrend ist – sonst YAGNI (der laute Fehlschlag genügt). Umgekehrt gilt: ist der Defekt
  **eingetreten und gemessen**, schützt YAGNI ihn nicht mehr – so beim @import-Kontext, dessen
  Wachstum ADR-037 per Konvention begrenzen wollte und der daraufhin auf das Vierfache lief
  (ADR-047 §4).

### 5.2 Prozess-Kennzahlen

**Läuft automatisch (ADR-045, nothra/tch-gastro-services#314):** `scripts/metrics.sh --quiet --publish` ist ein
Abschluss-Schritt **jedes** `run-pipeline.sh`-Laufs – per EXIT-Trap, fail-open, auch bei
Abbruch, ohne den Exit-Code der Pipeline je zu verändern. Veröffentlicht wird an
`$GITHUB_STEP_SUMMARY` (in CI, wenn gesetzt) und als Kommentar an `FACTORY_METRICS_ISSUE`
(Repository-/Env-Variable mit einer Tracking-Issue-Nummer, wenn gesetzt – ohne Wert kein
Kommentar, kein Raten).

Manuell identisch erreichbar:

```bash
bash scripts/metrics.sh                       # Lead-Time, Autonomie-Rate, CI-Quote, Interrupts, Durchsatz
bash scripts/metrics.sh --no-api              # nur lokale Kennzahlen (ohne GitHub-API)
FACTORY_METRICS_ISSUE=<nr> bash scripts/metrics.sh --publish   # + Job-Summary/Issue-Kommentar
```

Quelle: Git/GitHub (ADR-006) – **kein** Token-Accounting (das ist die Telemetrie-Ebene, 0.5;
der `--publish`-Report bleibt frei von Telemetriedaten). Die Autonomie-Rate speist sich aus
`tasks/interrupt-log.jsonl`.

> **Aktueller Stand:** `FACTORY_METRICS_ISSUE` ist noch nicht gesetzt – die dedizierte
> Tracking-Issue („Metrik-Verlauf der Factory") existiert noch nicht (offene Frage aus
> Spec-314). Bis dahin läuft die Messung ohne Kommentar-Weg; Job-Summary (in CI) und die
> lokale Report-Datei sind davon unberührt.

### 5.3 Post-Merge-Verifikation

Das Deploy-Gate prüft nach dem Promote bereits `/api/health` (DB-Read). Für andere/zusätzliche
Smoke-Tests gibt es `post-merge-verify.sh` (CI-Stage `verify`, nur auf `main`, ADR-007):

- `FACTORY_HEALTHCHECK_CMD` – beliebiger Smoke-Test (Vorrang), **oder**
- `FACTORY_HEALTHCHECK_URL` (+ `_STATUS`/`_RETRIES`/`_INTERVAL`).

Fehlschlag → `POST_MERGE_FAIL`-Interrupt + roter Job (fail-closed).

> **Hinweis (aus nothra/tch-gastro-services#63):** `FACTORY_HEALTHCHECK_URL` **nicht** auf `/api/health` zeigen lassen –
> `post-merge-verify` läuft parallel/vor dem Promote und würde einen Fehlalarm erzeugen (Timing).

### 5.4 Invarianten laufend grün halten

- **Task = Issue** (ADR-013): `bash scripts/sync-issues.sh --check` (CI-Gate `issue-sync`
  erzwingt es); `--create` legt fehlende Issues an.
- **Nie direkt auf `main`** – der pre-push-Hook gibt lokales (umgehbares) Feedback, verbindlich
  ist das serverseitige Ruleset `protect-main` (ADR-029); immer über Feature-Branch + PR.
- **`@import`-Kontext unter dem Deckel halten** (ADR-047 §4):
  `bash scripts/checks/import-context-limit-check.sh` – summiert `CLAUDE.md` + alle
  `@`-eingebundenen Dateien gegen `MAX_IMPORT_LINES` (Zeilen) und `MAX_IMPORT_BYTES` (Bytes). Läuft im pre-push-Gate; neue Regeln
  verdichten oder als Lesson auslagern, statt anzuhängen.
- **Parallele Sessions in eigenen Worktrees** – `start-work.sh` legt jede Task in einem eigenen
  git-Worktree an; nach dem Merge `git worktree remove <pfad>` (siehe git-workflow.md).
- **Lokale Git-Hooks installiert halten** (ADR-042): `bash scripts/install-hooks.sh` ist die
  kanonische Quelle für `pre-commit`, `pre-push` und den `commit-msg`-Hook (Flag-Guard gegen
  `--help`/`-h` als Commit-Message, nothra/tch-gastro-services#262). Idempotent – in einem frischen Clone und in einem vor
  Einführung eines Hooks initialisierten Repo einmalig ausführen, sonst greift die lokale
  Gate-Ebene gar nicht.
- **`yq` in CI nur über den verifizierten Seam** (nothra/tch-gastro-services#258): `bash scripts/install-yq.sh` ist die
  kanonische Quelle der yq-Bereitstellung für alle Jobs (`config-validation`,
  `factory-self-test`, `factory-poll`). Das Skript pinnt Version **und** je Architektur einen SHA-256
  (Linux `amd64`, `arm64` – Factory-ADR-067 §5) und bricht fail-closed ab, bevor das Ausführbar-Bit fällt;
  eine andere Architektur oder ein anderes OS bricht ebenfalls ab. Ein neuer Job ruft den Seam auf statt einen
  eigenen Download-Block zu kopieren – ein Versions-Bump ändert genau drei Zeilen im Skript
  (`YQ_VERSION`, `YQ_SHA256_AMD64`, `YQ_SHA256_ARM64`) und die beiden Pin-Literale der ausgelieferten Suite
  (`YQ_PIN_AMD64_55`, `YQ_PIN_ARM64_55` in `scripts/checks/tests/run-tests.sh`), sonst nichts. Die einzige Ausnahme ist
  der Hinweis-Job `factory-self-test-macos` des Factory-Repos selbst (kein Required Check, Factory-ADR-067 §6): Er nimmt
  yq aus Homebrew und schreibt die Version ins Log. Das ist keine allgemeine Erlaubnis für andere Jobs.
- **Gates lokal vor dem Push:** `scripts/checks/pre-commit.sh` und `pre-push.sh` laufen bei
  installierten Hooks sowieso, aber Lint/Tests/Format vorab spart CI-Runden.

### 5.5 Zusammengesetzte Dateien: `.claude/settings.json` und `.gitignore`

Beide Dateien mischen Factory- und Projekt-Anteil und werden deshalb **nicht von Hand**
bearbeitet, sondern aus Fragmenten zusammengesetzt (Factory-ADR-063 D3):

| Ergebnis (committet) | Factory-Fragment | Projekt-Fragment |
|---|---|---|
| `.claude/settings.json` | `.claude/settings.factory.json` | `.claude/settings.project.json` |
| `.gitignore` | `docs/factory/gitignore.factory` | `.gitignore.project` |

**Projekt-Permission oder Ignore-Eintrag ergänzen:** Projekt-Fragment ändern →
`bash scripts/factory-sync.sh --compose` → Fragment **und** Ergebnis beide committen. Ein Eintrag im
Ergebnis ohne Fragment geht beim nächsten Zusammensetzen verloren; `--compose --check` (und
die lokale Stufe des Integritäts-Gates, §5.5a) schlagen bei jeder Abweichung fehl. `.claude/**` ist für Agenten gesperrt – dort
läuft die Änderung über den Patch-Workflow.

### 5.5a Factory-Version abholen und Integritäts-Gate

**Abholen** (Factory-ADR-063, Nachtrag E3/E4): `bash scripts/factory-sync.sh <version>` mit `<version>` der Form
`vX.Y.Z`. Das Skript klont den Tag aus `upstream.repo` (Default `nothra/dev-factory`, ohne Token), prüft jede Datei gegen das
Release-Manifest, übernimmt atomar (Backup + Rückbau bei Abbruch), löscht entfallene Dateien, setzt `settings.json`/`.gitignore`
neu zusammen und schreibt `factory.lock` zuletzt. Mit `factory.lock` bricht die Abholung ab, sobald eine übernommene Datei lokal
geändert ist (Dateiliste in der Meldung). Die **Erstabholung** ohne Lock bricht bei abweichenden Dateien ebenfalls ab; nur
`--adopt` überschreibt sie und gibt die Liste aus (mit Lock wird `--adopt` abgelehnt). Ein Manifest, das eine Anpassungsstelle
oder einen Projektbereich (`scripts/project/`, `docs/project/`, `docs/adr/`, `docs/specs/`, `tasks/`) liefern würde, wird abgelehnt.

**Neues Projekt** (Factory-ADR-063, Nachtrag E51–E58): `bash <kopie>/scripts/factory-sync.sh --init <version>` im
Wurzelverzeichnis eines leeren Repos (nur `.git`) – dieselben Phasen wie das Abholen, dazu die Vorlagen der
Anpassungsstellen aus `templates/` der aufrufenden Kopie und zuletzt `install-hooks.sh`. Anleitung Schritt für Schritt:
[`NEW-PROJECT.md`](NEW-PROJECT.md).

**pre-commit und übernommene Dateien** (E59): Die Inhalts-Checks von `pre-commit.sh` lassen übernommene Dateien aus, deren
Index- und Arbeitsbaum-Stand dem Hash im gestagten `factory.lock` entspricht; jede geänderte übernommene Datei wird
gescannt, und bei jedem Fehler der Prüfung wird alles gescannt.

**Automatisch abholen:** Der Workflow `factory-update.yml` ruft `factory-sync.sh` täglich für die neueste veröffentlichte Version
auf und legt das Ergebnis als Update-PR auf `chore/factory-update` vor (`scripts/factory-update.sh`). Einrichtung des Tokens und
Verhalten im Fehlerfall: [0.6](#06-update-workflow-token-factory_sync_token-je-konsumenten-repo).

**Gate:** `bash scripts/checks/factory-integrity-check.sh` (lokale Stufe, offline; fester Check in `pre-commit.sh` und
`pre-push.sh`) prüft Hashes gegen `factory.lock` und `--compose --check`; `--ci` (Job `factory-integrity`) vergleicht zusätzlich
den Lock mit dem Release-Manifest des Tags und schlägt fail-closed fehl, wenn dieses nicht erreichbar ist. Exit 0 = ok bzw.
No-op (kein `factory.lock`, z. B. im Factory-Repo), 1 = Abweichung (Datei + Hinweis „Änderung gehört nach `nothra/dev-factory`“),
2 = Umgebungs-/Netzfehler oder ungültiger Lock. Im Konsumenten ist `factory-integrity` Required Check von `protect-main`;
Einrichtung und Reihenfolge: [0.7](#07-required-check-factory-integrity-eintragen-je-konsumenten-repo-nach-dem-ersten-merge).

### 5.6 Gate-Kommandos und Projekt-Erweiterungspunkte

Die Git-Gates und die Pipeline kennen **keinen Paketmanager** (Factory-ADR-063 D3, nothra/tch-gastro-services#431):

- **Kommandos** stehen in `factory.config.yml` unter `commands.lint|test|typecheck|format|coverage`
  (dazu `commands.install` für `start-work.sh`). `factory.defaults.yml` trägt dafür bewusst
  **keinen Default**. Ein Env-Override `FACTORY_<LINT|TEST|TYPECHECK|FORMAT|COVERAGE>_COMMAND` hat
  Vorrang. Fehlt ein Pflicht-Kommando in Config **und** Env, bricht das Gate mit dem Schlüsselnamen
  ab (`commands.test fehlt …`) – kein stiller Fallback. Ein leerer Format-Wert
  (`commands.format: ""` oder `FACTORY_FORMAT_COMMAND=""`) überspringt das Format-Gate.
  `config-validation-check.sh` lehnt Werte ab, die keine Strings sind.
- **Projekt-Checks:** ausführbare Skripte in `scripts/project/checks/pre-commit.d/` bzw.
  `pre-push.d/` laufen lexikalisch nach den Factory-Checks (Beispiel: `routes-doc-check.sh`).
  Scheitert eines, ist das Gate rot und nennt den Skriptnamen; eine nicht ausführbare Datei ist
  ebenfalls rot (`chmod +x`). Fehlt das Verzeichnis oder ist es leer, läuft das Gate normal weiter;
  Punkt-Dateien (`.gitkeep`) zählen nicht.
- **Preflight-Checks (nur warnend, Factory-ADR-067):** ausführbare Skripte in `scripts/project/checks/preflight.d/`
  laufen lexikalisch beim Start von `start-work.sh` (vor Issue-Anlage und Worktree) und im Preflight von
  `run-pipeline.sh` (nach den blockierenden Prüfungen, vor dem ersten Agenten-Schritt, auch bei `--dry-run`).
  Anders als bei `pre-*.d` ist ein Fehlschlag oder ein fehlendes Ausführbar-Bit nur eine Warnung (`⚠`) mit
  Skriptname; Ablauf und Exit-Code des Aufrufers bleiben unverändert. Die Ausgabe erscheint direkt, stdin der
  Skripte ist `/dev/null`; eine Rückfrage öffnet `/dev/tty` selbst und nur, wenn es les- und schreibbar ist.
  Ein Skript begrenzt seine Wartezeiten selbst und verändert weder Branch noch Dateien im Repo.
  Fehlt das Verzeichnis, ändert sich nichts.
- **`start-work.sh`** liest den Install-Schritt aus `commands.install`, den Abschluss-Hinweis aus
  `start_work.hint` (in jedem Modus) und die in neue Worktrees zu spiegelnden lokalen Dateien aus
  `start_work.copy_files` (Liste relativer Dateipfade, Default `[]`; Opt-out `FACTORY_WT_SKIP_COPY=1`;
  kopiert wird nur, was im Worktree gitignoret ist, sonst Warnung und Überspringen);
  ohne Eintrag entfällt der jeweilige Schritt still. `config-validation-check.sh` lehnt absolute Pfade,
  `..`-Segmente, leere Einträge, abschließendes `/`, Steuerzeichen und Nicht-Strings in `copy_files` ab.
- **CI** liest `lint`/`test` weiter aus den Repo-Variablen `FACTORY_LINT_COMMAND` /
  `FACTORY_TEST_COMMAND` (`ci.yml`, Q7) – beide Quellen müssen denselben Befehl tragen.

---

## Anhang: Branch-Protection richtig einordnen

**Das Ruleset `protect-main` ist Voraussetzung für den Factory-Betrieb.** Es ist die einzige serverseitige,
fail-closed Durchsetzung der Regeln für `main` – auch für Admins, ohne Bypass-Actors. Der pre-push-Hook ist nur lokales
Feedback und umgehbar (`--no-verify`, zweiter Clone); er ersetzt das Ruleset nicht.

- **Was das Ruleset trägt:** PR-Pflicht mit 0 Approvals (der autonome Auto-Merge bleibt erhalten), Merge nur per Squash,
  Required Checks, Schutz vor Force-Push und Löschung. Definition, Check-Liste und `gh api`-Befehle stehen kanonisch in
  [Factory-ADR-029](adr/029-branch-protection-main-ruleset.md) – hier bewusst keine Kopie.
- **Im Konsumenten-Repo** wirkt das Integritäts-Gate nur mit `factory-integrity` als Required Check in `protect-main`:
  Einrichtung und Reihenfolge in [0.7](#07-required-check-factory-integrity-eintragen-je-konsumenten-repo-nach-dem-ersten-merge).
- **In jedem Repo** blockiert das Task-Checkbox-Gate erst mit `task-checkboxes` als Required Check: Einrichtung in
  [0.8](#08-required-check-task-checkboxes-eintragen-jedes-repo-nach-dem-merge-des-workflows).
  Ohne Ruleset gibt es keinen Required Check.
- **Ein Deploy-Gate** eines Projekts ist eine zusätzliche, nachgelagerte Sicherung nach dem Merge und ersetzt das Ruleset
  nicht. Projektspezifische Details dazu stehen in `docs/project/betrieb.md` des Projekts.
