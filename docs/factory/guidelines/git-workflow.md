# Git-Workflow-Regeln

Diese Regeln gelten für jeden Agenten und Entwickler, der in diesem Projekt arbeitet.
Sie sind nicht verhandelbar – der pre-push Hook erzwingt einen Teil davon technisch.

---

## Branches

**Nie direkt auf `main` oder `master` committen oder pushen.**
Jede Änderung – auch kleine Fixes – kommt über einen Feature-Branch und einen Pull Request:

```
git checkout -b feature/<kurzbeschreibung>
# ... Arbeit ...
git push origin feature/<kurzbeschreibung>
# → PR erstellen (gh pr create), Body enthält "Closes #<id>"
```

**Der PR-Body muss das Issue mit einem Closing-Keyword schließen: `Closes #<id>`**
(alternativ `Fixes`/`Resolves`). Nur dann schließt GitHub das Issue beim Merge automatisch.
Eine bloße Referenz wie `(#<id>)` im Titel oder ein deutsches „Behebt #<id>" ist nur eine
Erwähnung – das Issue bleibt offen (beobachtet an nothra/tch-gastro-services#74/#71/#76, deren gemergte PRs die Issues
nicht schlossen). `start-work.sh` setzt die `Closes`-Zeile im Draft-PR bereits automatisch.
**Einzige Ausnahme:** der Update-PR des Workflows `factory-update.yml` (Head-Branch `chore/factory-update`
im selben Repo) hat kein Issue; das Gate `pr-closes-issue` lässt ihn ohne Keyword durch – ein Fork-PR mit
gleichem Branch-Namen bleibt geprüft (Factory-ADR-063 E14).

Branch-Konvention (aligned mit Conventional Commits):

| Präfix | Wann |
|--------|------|
| `feature/<beschreibung>` | Neue Funktionalität |
| `fix/<beschreibung>` | Bugfix |
| `improvement/<beschreibung>` | Refactoring, Docs, Tooling (kein neues Verhalten) |
| `hotfix/<beschreibung>` | Dringender Produktions-Fix |
| `refactor/<beschreibung>` | Refactoring ohne neues Verhalten |
| `docs/<beschreibung>` | Nur Dokumentation |
| `test/<beschreibung>` | Nur Tests |
| `chore/<beschreibung>` | Build, CI, Tooling, Dependencies |

`branch-name-check.sh` erzwingt diese Konvention automatisch.

Der pre-push Hook blockiert direkte Pushes auf `main`/`master` hart – maßgeblich ist der Ziel-Ref des Pushs, nicht der
aktuelle Branch: `HEAD:main` ist rot, ein reiner Tag-Push vom Checkout auf `main` grün (Factory-ADR-070). Dieser Hook ist jedoch
nur **lokales** Feedback und umgehbar (`--no-verify`, zweiter Clone, CI-Token). Die
kanonische, **server-seitige** Durchsetzung liefert das GitHub-Ruleset `protect-main`
(ADR-029): es unterbindet Direkt- und
Force-Pushes auf `main` fail-closed (auch für Admins), erzwingt den PR-Weg (0 Approvals,
damit der autonome Auto-Merge erhalten bleibt), `squash`-Merges und grüne required Checks.
Beide Ebenen ergänzen sich (defense in depth) – Hook = schnelles lokales Feedback, Ruleset =
verbindliche Grenze.

---

## Git-Hooks installieren (ADR-042)

**Kanonische Quelle für Inhalt und Umfang der lokalen Hooks ist `scripts/install-hooks.sh`.**
Das Skript ist idempotent und jederzeit erneut ausführbar – für einen frischen Clone, für ein
Repo, das vor Einführung eines Hooks initialisiert wurde (Retrofit), und für künftige
Hook-Änderungen:

```bash
bash scripts/install-hooks.sh
```

Installiert werden die Factory-Hooks – neben `pre-commit` und `pre-push` auch der neue
`commit-msg`-Hook (Flag-Guard, nothra/tch-gastro-services#262). Kanonisch ist jeweils das aufgerufene Check-Skript:

| Hook | Ruft auf | Zweck (Stand der Check-Skripte) |
|------|----------|---------------------------------|
| `pre-commit` | `scripts/checks/pre-commit.sh` | Merge-Konflikte, Debug-Statements, TODO-ohne-Ticket (Warnung), hardkodierte Credentials, Lint |
| `pre-push` | `scripts/checks/pre-push.sh` | Tests, Typecheck, Format, projekteigene Checks aus `pre-push.d/`, Git-Hooks-Installiert-Check (inkl. `core.hooksPath`, nothra/tch-gastro-services#265/#268), @import-Kontext-Deckel (ADR-047 §4, nothra/tch-gastro-services#319), Schutz gegen Push auf `main`/`master` (Ziel-Refs; reiner Tag-Push ohne Suiten, Factory-ADR-070) |
| `commit-msg` | `scripts/checks/commit-msg-check.sh` | Flag-Guard: lehnt `--help`/`-h` als Commit-Message ab (nothra/tch-gastro-services#262) |

- **Neue Projekte:** `factory-sync.sh --init <version>` ruft als letzten Schritt `install-hooks.sh` des
  neuen Repos auf (Factory-ADR-063 E56, Anleitung `docs/factory/INSTALL.md`) – die Hook-Inhalte stehen nur an
  dieser einen Stelle, kein zweiter Heredoc-Block. Scheitert der Installer, endet `--init` mit Exit ≠ 0 und dem
  Banner „Bootstrap unvollständig – keine Git-Hooks".
- **Alle Worktrees auf einmal:** Die Hooks landen im gemeinsamen Git-Verzeichnis
  (`git rev-parse --git-common-dir`), gelten also sofort repo-weit. Keine
  Pro-Worktree-Installation nötig.
- **`core.hooksPath`:** Ist die Option gesetzt (z. B. durch husky), bricht der Installer
  fail-closed ab, statt wirkungslos nach `.git/hooks` zu schreiben – dann bewusst entscheiden
  (Option entfernen oder die Factory-Checks dort einbinden). Das **wiederkehrende** Push-Gate
  (`scripts/checks/hooks-installed-check.sh`, nothra/tch-gastro-services#268) prüft dieselbe Option zusätzlich bei jedem
  Push – anders als der einmalige Installer kennt dieser Check keine „einbinden"-Alternative:
  er liest ausschließlich `$GIT_COMMON_DIR/hooks` und bleibt bei gesetztem `core.hooksPath`
  dauerhaft rot, bis die Option entfernt wird (kein Opt-out implementiert, s. ADR-042
  §Consequences).

---

## Jeder Task hat ein GitHub-Issue (ADR-013)

**Die Task-ID ist die GitHub-Issue-Nummer.** Jede `tasks/task-<id>-*.md` hat ein
Issue #`<id>` – so ist der Task auf GitHub sichtbar.

Am einfachsten **Issue-first** über `start-work.sh` (legt das Issue an und leitet die
Task-ID aus dessen Nummer ab):

```bash
bash scripts/start-work.sh "user-login implementieren"     # legt Issue an → Task-ID = Issue-Nr.
bash scripts/start-work.sh 42 user-login-implementieren     # bestehendes Issue nothra/tch-gastro-services#42 (wird validiert)
```

Prüfen/Reparieren:
```bash
bash scripts/sync-issues.sh --check      # exit 1, wenn ein Task kein Issue hat
bash scripts/sync-issues.sh --create     # fehlende Issues anlegen
```

Das CI-Gate `issue-sync` erzwingt die Invariante bei jedem Push/PR.

---

## GitHub-Labels

Issues und PRs werden mit den im Repo angebotenen Labels klassifiziert. Ein Issue kann
**mehrere** Labels tragen – das Projekt nutzt das Schema **„genau ein *Art*-Label + beliebig
viele *Aspekt*-Labels"**.

**1 · Art-Label – genau eines (welche Grundart?):**

| Label | Grundart |
|-------|----------|
| `bug` | Fehlverhalten / Defekt |
| `enhancement` | Neue Funktion, Verbesserung, Infra/Tooling |
| `documentation` | Doku-/Kommentar-/Beispiel-Änderungen |

**2 · Aspekt-Labels – null bis mehrere (welche Dimension bzw. welches Subsystem zusätzlich?):**

Generisch (`labels.aspects` in `factory.defaults.yml`):

| Label | Aspekt |
|-------|--------|
| `security` | Auth/RBAC, Secret-/Payment-Handling, PII-Anonymisierung, Härtung von Angriffsflächen |
| `tech-debt` | Aufräumen/Härtung **ohne neues Verhalten** |
| `test` | Tests / Test-Infrastruktur (Unit, E2E) |

> **`security` ist für tatsächliche Findings, nicht für RBAC als Feature-Eigenschaft**
> (aus nothra/tch-gastro-services#50): Dass ein Feature von mehreren Rollen mit unterschiedlichen Rechten genutzt
> wird (z. B. Verwalter vs. Veranstalter), ist für sich genommen **kein** Grund für das
> `security`-Label – RBAC-Rollentrennung ist normales Produktverhalten, keine Härtung.
> Das Label gehört auf ein Issue, wenn eine echte Schwachstelle, ein Auth-/Secret-/
> Payment-Handling-Risiko oder eine konkrete Härtungsmaßnahme vorliegt – nicht schon
> dadurch, dass eine Security-Review gelaufen ist oder mehrere Rollen existieren.

**Projekteigene Aspekt-Labels** (`labels.aspects_extra` in `factory.config.yml`) kommen on top; Bedeutung und
Zuordnungsregel je Label stehen in [`PROJECT-CONTEXT.md`](../PROJECT-CONTEXT.md) → „Projekt-Labels". Die
Label-**Menge** steht allein in der Konfiguration (`labels.kinds`, `labels.aspects`, `labels.aspects_extra`);
dieses Dokument beschreibt das Schema und die generischen Labels.

**3 · Triage-/Prozess-Labels** (nach Bedarf): `question`, `help wanted`, `good first issue`,
`duplicate`, `invalid`, `wontfix`.

**4 · Eingangs-Labels des Factory-Repos** (nur im Factory-Repo, d. h. in `upstream.repo` – Default `nothra/dev-factory`; nicht in `labels.aspects`): `kleinfund`
markiert einen Factory-Fund unterhalb der Schwelle, `lesson-vorschlag` ein Learning für die Factory-Lessons – beide
legen Konsumenten über `create_factory_issue` an (siehe „Fund-Ablage: Factory oder Projekt"). Sie werden dort als
Aspekt-CSV übergeben, das Art-Label wählt der Skill wie sonst. Fehlt eines im Factory-Repo, greift die
Label-Degradation des Seams.

Faustregel: **immer genau ein Art-Label**, dazu die zutreffenden Aspekt-Labels
(z. B. `enhancement` + `security` + `tech-debt` für eine Secret-Härtung, `enhancement` + `test`
für einen E2E-Task, oder `bug` + `tech-debt` + ein projekteigenes Aspekt-Label für einen Defekt im Projekt-Werkzeug).
Neue Labels nur bei echtem Bedarf – kein Wildwuchs.

`start-work.sh` setzt das **Art-Label** bei der Issue-Anlage automatisch aus dem Branch-Typ
(`fix`/`hotfix` → `bug`, `docs` → `documentation`, sonst `enhancement`; Override via
`FACTORY_ISSUE_LABEL`). **Aspekt-Labels** (`labels.aspects` + `labels.aspects_extra`, z. B. `security`/`tech-debt`/`test`) gibt
man ihm optional mit (`--labels security,test` oder `FACTORY_ASPECT_LABELS`) – sie hängen vom
Inhalt ab, nicht vom Branch-Typ. `start-work.sh` prüft sie vor jeder Aktion gegen diese Vereinigung: ein unbekanntes
Label (auch abweichende Groß-/Kleinschreibung) oder eine unlesbare Config bricht ab, bevor Issue, Branch oder Worktree
entstehen (Factory-ADR-063 Nachtrag 2026-12-13). Der Seam selbst bleibt fail-open (ADR-018 §3).

**Zentraler Anlage-Weg (ADR-018): `scripts/lib/create-issue.sh`.** Jede automatisierte
Issue-Anlage läuft durch den Seam `create_issue <title> <body> <art-label> [aspekt-csv]` –
`start-work.sh` und `sync-issues.sh --create` nutzen ihn; die fünf Skills aus „Fund-Ablage: Factory
oder Projekt" legen Out-of-Scope-Funde **oberhalb der Schwelle**
(siehe unten) autonom darüber an. Der Seam vergibt Art- + Aspekt-Labels einheitlich
(fail-open aufs Label, gestufte Degradation) und gibt die Issue-Nummer auf stdout zurück. Für
**Factory-Funde** gibt es im selben Seam `create_factory_issue` (gleiche Signatur, Factory-ADR-063
Nachtrag 2026-12-05): im Konsumenten legt er im Factory-Repo an (`upstream.repo`, mit Herkunftsblock und
Inhaltsprüfung), im Factory-Repo selbst nach der Inhaltsprüfung wie `create_issue_idempotent` – wann welcher Weg gilt, steht unter
„Fund-Ablage: Factory oder Projekt".
Kein eigenes `gh issue create` an neuen Stellen – immer den Seam sourcen. Die kanonische
Label-Menge steht allein in der Konfiguration (`labels.*`), ihre Beschreibung in diesem Abschnitt
(generisch) bzw. in `PROJECT-CONTEXT.md` (projekteigen).

**Schwelle: Issue oder Sammeldatei (ADR-043, nothra/tch-gastro-services#286).** Nicht jeder Out-of-Scope-Fund
rechtfertigt einen eigenen Pipeline-Lauf über sieben Skills. Die fünf Skills klassifizieren
jeden Fund gegen diese Tabelle:

| Fund-Art | Ablage |
|----------|--------|
| Merge-Blocker im aktuellen PR | sofort beheben – weder Issue noch Sammeldatei |
| Echtes Sicherheitsrisiko (ausnutzbar, Secret-/Auth-/Zahlungs-Pfad) | Factory-Fund: vertraulicher Weg, nie Issue (siehe „Fund-Ablage") · Projekt-Fund: Issue über den Seam (Aspekt-Label `security`) |
| Funktionaler Defekt mit reproduzierbarem Auslöser | Issue über den Seam |
| Alles andere (Nitpick, Doku-Drift, hypothetischer Zustand, „unter zehn Zeilen") | Kleinfund – Ziel nach „Fund-Ablage: Factory oder Projekt" (Sammeldatei oder Issue `kleinfund`) |

**Zweifelsregel:** Ist ein Fund nicht eindeutig zuzuordnen, gilt **„im Zweifel Issue"** – die
Schwelle ist einseitig fail-safe zugunsten des Trackers, damit kein echter Sicherheitsfund in
einer Textdatei verschwindet. Abgrenzungskriterium für die letzte Zeile: **„Ist der Auslöser
in diesem Repo herstellbar?"** – eine Prämisse, die hier nicht existiert (z. B. eine Config,
die in keinem Scope gesetzt ist), ist Kleinfund, kein eigenes Issue. Das Eintrags-Schema für
die Sammeldateien steht im Kopf von [`docs/factory/kleinfunde.md`](../kleinfunde.md), nicht hier.

**Ausnahme zur Zweifelsregel (Factory-ADR-043, Nachtrag 2026-12-28):** Ist unklar, ob eine Schwachstelle der Factory
ausnutzbar ist, gilt stattdessen **„im Zweifel vertraulich"**: Ein vertraulicher Bericht lässt sich später
veröffentlichen, ein öffentliches Issue nicht zurückholen. Klar nicht ausnutzbare Härtungen bleiben Issues.

### Fund-Ablage: Factory oder Projekt

Die **eine** Zuordnungsregel für alle Skills, die Funde oder Learnings ablegen (`/review`, `/security-review`,
`/test`, `/refactor`, `/codify`; Factory-ADR-063 Nachtrag 2026-12-05 E43). Die Skills verweisen hierher und
wiederholen keine Ziele.

1. **Seite bestimmen:** Ist die betroffene Datei Seite `factory`
   (`bash scripts/checks/ownership-check.sh --list factory` listet sie; im Konsumenten ist das die Pfadmenge aus
   `factory.lock`) → **Factory-Fund**. Pipeline- oder Skill-Verhalten ohne Dateibezug → im Zweifel Factory.
   Sonst → **Projekt-Fund**. Bei mehreren Dateien entscheidet die zuerst genannte (Ausnahme: „Vertraulicher Weg" unten).
   Ein Learning (`/codify`) ist
   Factory-Lesson, wenn es die Factory betrifft (Pipeline, Skills, Gates, generische Guidelines) und generisch ist.
2. **Betrieb bestimmen:** Liegt `factory.lock` im Repo-Wurzelverzeichnis, ist das Repo **Konsument**; sonst
   **Eigenbetrieb** (das Factory-Repo selbst oder ein Projekt vor der Einbindung).
3. **Ablage** (Schwelle wie oben):

| Fund | Konsument, Seite `factory` | Eigenbetrieb, Seite `factory` | Seite `project` |
|---|---|---|---|
| echtes oder mögliches Sicherheitsrisiko | vertraulicher Weg | vertraulicher Weg | wie oberhalb der Schwelle |
| oberhalb der Schwelle | `create_factory_issue` | `create_issue_idempotent` | `create_issue_idempotent` |
| Kleinfund | `create_factory_issue` mit Aspekt-Label `kleinfund` | Eintrag in [`docs/factory/kleinfunde.md`](../kleinfunde.md) | Eintrag in `docs/project/kleinfunde.md` |
| Lesson (`/codify`) | `create_factory_issue` mit Aspekt-Label `lesson-vorschlag` | `docs/factory/lessons/<thema>.md` + Index-Zeile | `docs/project/lessons/<thema>.md` + Index-Zeile |

Im Konsumenten ist jede Datei der Seite `factory` gesperrt (`factory-integrity`): ein Factory-Fund ändert dort
**keine** Datei, er wird Issue im Factory-Repo (Ausnahme: „Vertraulicher Weg" unten). Aufruf (Labels sind **feste Literale**, nie aus Fund-Inhalt):

```bash
. scripts/lib/create-issue.sh
create_factory_issue "<Titel im Imperativ>" "<Kontext>" enhancement "kleinfund"
```

**Vertraulicher Weg (Factory-ADR-043, Nachtrag 2026-12-28).** Er gilt im Konsumenten und im Eigenbetrieb für jeden
Factory-Fund (Regel 1), der ein echtes oder mögliches Sicherheitsrisiko ist und nicht im aktuellen PR behoben wird.
Abweichend von Regel 1 genügt bei mehreren Dateien eine der Seite `factory`, unabhängig von der Reihenfolge.
Das Factory-Repo ist öffentlich, ebenso jeder committete Report.

- **Nichts öffentlich ablegen:** `create_factory_issue`, `create_issue_idempotent`, ein Eintrag in `kleinfunde.md` und
  eine Lesson sind verboten. Der Skill legt nichts auf GitHub an.
- **Details nur lokal:** in `logs/vertraulich-<task-id>.md` im Arbeitsbaum der Task, weitere Funde werden angehängt.
  `logs/` ist von Git ignoriert, auch im Konsumenten. Hinein gehören Art, betroffene Datei und Factory-Version, Schritte
  zum Reproduzieren und mögliche Auswirkung.
- **Neutraler Vermerk:** Report, Task-Datei, Commit-Message und PR-Text nennen den Fund höchstens mit dieser Zeile,
  ohne Datei, Kategorie, Angriffsweg oder Auswirkung:
  `Vertraulicher Fund: bitte vor dem Entfernen des Worktrees melden.`
  In der Task-Datei steht sie immer. Sie ist überall eine eigene Zeile ohne `- [ ]`: im Report direkt unter der
  Titelzeile, vor der ersten `##`-Überschrift, in der Task-Datei außerhalb der Finding-Abschnitte. Sie zählt weder in
  die Empfehlung noch in das Ergebnis. Sie ist keine Checkbox, der Merge wartet nicht auf die Meldung.
- **Melden tut der Mensch,** der Skill weist ihn in seiner Ausgabe darauf hin: im Repo `upstream.repo`
  (`factory.config.yml`, sonst `factory.defaults.yml`; Standard `nothra/dev-factory`) über den Reiter „Security" → „Report a vulnerability".
- **Kein „Report a vulnerability" im Ziel-Repo:** die Maintainer ohne Details um einen vertraulichen Kanal bitten;
  ein Issue mit Details bleibt verboten.
- **Lokale Ablage scheitert:** die Details nur in der Ausgabe an den Menschen nennen, den Vermerk trotzdem setzen und
  nichts öffentlich ablegen.
- **`FACTORY_RUN_MODE=AUTOMATIC`:** keine Rückfrage und kein Interrupt. Lokal ablegen, Vermerk setzen, die übrigen Schritte
  laufen weiter.

**Sichtbarkeit (Factory-ADR-063 E75):** Ein Fund aus einem Konsumenten landet als Issue in `upstream.repo`. Das
Standardziel `nothra/dev-factory` ist öffentlich. Für alle sichtbar werden Projekt-Slug, Task-ID und PR-URL (der
Herkunftsblock), dazu Titel, Fund-Text und der GitHub-Account, der das Issue anlegt. Ein angelegtes Issue lässt sich
nicht verlässlich zurückholen, auch nicht durch Löschen. Der Herkunftsblock ist bewusst nicht abschaltbar; wer eine
Abschaltung braucht (z. B. für ein privates Projekt), meldet das als Issue im Factory-Repo.

**Formulierung eines Factory-Funds im Konsumenten (E76):** Titel und Body beschreiben das Factory-Verhalten: betroffene
Factory-Datei, beobachtetes und erwartetes Verhalten. Hinein gehören keine Fachinhalte, kein Projekt-Code und keine Namen
von Personen, Kunden oder internen Systemen. Das gilt auch für Lessons (`lesson-vorschlag`), deren Volltext im Issue
steht. Darauf achtest du selbst: Die Inhaltsprüfung (Exit-Code `3`, siehe unten) erkennt nur Credentials, E-Mail-Adressen
und Env-Werte. Ist der Fund ohne Projektinhalt nicht verständlich, nimm ein abstrahiertes Beispiel. Gelingt das nicht, leg
nichts an: Dann bleibt der Fund im Report bzw. in der Task-Datei, und der Mensch entscheidet über die Ablage.

**Ergebnis von `create_factory_issue` auswerten (Exit-Code):**

- `0` mit Nummer auf stdout → im Report bzw. in der Task-Datei qualifiziert vermerken (`<upstream.repo>#<nr>`,
  z. B. `nothra/dev-factory#123`; im Eigenbetrieb `#<nr>`).
- `0` mit leerem stdout → **F8**: das Ziel-Repo war nicht ermittelbar (`upstream.repo` fehlt oder ungültig, kein `yq`)
  oder nicht erreichbar (kein `gh`, kein Recht, kein Netz); der Fund
  steht samt Herkunftsblock im Abschnitt „Factory-Funde (nicht übertragen)" der Task-Datei. Nichts weiter tun.
- `1` → nichts angelegt. Im Konsumenten **F8b**: weder übertragen noch gesichert, der Fund steht vollständig auf
  stderr – in den Report übernehmen. Im Eigenbetrieb ist die Anlage gescheitert (wie bei `create_issue_idempotent`) –
  den Fund in den Report übernehmen.
- `3` → **Inhaltsprüfung lehnt ab** (Credential, E-Mail-Adresse oder Wert aus einer `.env`-Datei in Titel oder Body):
  nichts wurde gesendet oder gespeichert. Titel/Body ohne den sensiblen Inhalt neu formulieren und erneut ablegen; den
  Treffer selbst nie in Report oder Task-Datei kopieren. Nennt stderr die Kategorie `pruefung-fehlgeschlagen` oder
  „nicht ladbar", lief die Prüfung gar nicht – Umformulieren hilft dann nicht, den Fund (ohne sensible Inhalte) in den
  Report übernehmen. Ein abgelehntes Feld des **Herkunftsblocks** führt nicht zu `3`: es steht als `unbekannt` im
  Issue (stderr nennt das Feld).

---

## Vor dem Start: Immer pullen

Bevor ein neuer Feature-Branch angelegt wird:

```bash
git checkout main
git pull --rebase origin main
git checkout -b feature/<beschreibung>
```

Warum: Verhindert, dass auf einem veralteten Stand gearbeitet wird, und
minimiert Konflikte beim späteren Rebase.

---

## Vor dem Push: Nochmals pullen und rebasen

Bevor ein Branch gepusht (oder ein PR erstellt) wird:

```bash
git fetch origin
git rebase origin/main
```

Warum: Der eigene Branch soll auf dem aktuellen `main` aufsetzen,
damit der PR ohne Konflikte gemerged werden kann.

---

## Rebase statt Merge

**`git rebase`, nicht `git merge`** – für das Aktualisieren des Feature-Branches
gegenüber `main`.

```bash
# Richtig:
git rebase origin/main

# Falsch:
git merge origin/main
```

Warum: Rebase erzeugt eine lineare, lesbare Git-History.
Merge-Commits ("Merge branch 'main' into feature/xyz") haben keinen Informationswert
und erschweren `git log`, `git bisect` und Code-Reviews.

**Ausnahme:** Das Zusammenführen in `main` (der eigentliche PR-Merge) erfolgt
durch GitHub – dort ist ein Merge-Commit oder Squash
je nach Team-Konvention in Ordnung.

---

## Branch-Aufräumen

Gemergte Branches werden weitgehend automatisch entfernt – dreistufig:

- **Remote:** Das Repo hat *Automatically delete head branches* aktiv → GitHub löscht den
  Feature-Branch nach jedem PR-Merge.
- **Lokale Tracking-Refs:** `git config --global fetch.prune true` → jeder `fetch`/`pull`
  entfernt die Refs gelöschter Remote-Branches und markiert die zugehörigen lokalen Branches als `[gone]`.
- **Lokale Branches:** der globale Alias **`git gone`** löscht die als `[gone]` markierten lokalen Branches
  (prunt zuerst, verschont den aktuell ausgecheckten Branch):

  ```bash
  git config --global alias.gone '!git fetch -p -q && git for-each-ref --format "%(refname:short) %(upstream:track)" refs/heads | while read -r b t; do if [ "$t" = "[gone]" ] && [ "$b" != "$(git symbolic-ref --short HEAD 2>/dev/null)" ]; then git branch -D "$b"; fi; done'
  ```

  Aufruf: `git gone`.

> **`-D` (force) ist Absicht:** Bei **Squash-Merge** (unsere PR-Strategie) erkennt `git branch -d`
> die Branches nicht als merged (die lineare Ancestry fehlt) und würde die Löschung verweigern.
> `[gone]` bedeutet hier verlässlich „PR gemergt, Remote gelöscht". Nur wer einen Remote-Branch
> **ohne** Merge löscht, verlöre lokalen Stand – im PR-Workflow praktisch kein Thema.

> **Secret-Hygiene (seit nothra/tch-gastro-services#236, konfigurierbar seit #47):** Ein Worktree enthält eine eigene
> Kopie jeder in `start_work.copy_files` gelisteten lokalen Datei (siehe „Parallele Sessions" unten) – typischerweise
> lokale Konfiguration mit Secrets. `git worktree remove` löscht diese Kopien mit – ein von Hand
> abgehängter oder per `FACTORY_WORKTREE_BASE` in einen synchronisierten Ordner (iCloud/Dropbox/
> Backup) verlegter Worktree lässt sie dagegen zurück. Aufräumen nach dem Merge ist damit nicht
> nur Plattenplatz, sondern auch Secret-Hygiene.

---

## Eine Task = Eine Session

**Zwei unabhängige Maßnahmen, nicht dieselbe:**
- **Eigener Worktree je Task ist Pflicht** – strukturelle Git-Sicherheit gegen Session-
  Kollisionen (technisch erzwungen, siehe „Parallele Sessions: eigener Worktree" unten).
- **Neue Claude-Session ist Empfehlung** – Kontext-Hygiene, keine Git-Sicherheitsmaßnahme
  (wann genau, siehe Regelfall/Grenze unten). Dafür existiert **kein technisches Gate**: kein
  Hook, kein Check in `scripts/checks/`, kein Test verhindert eine Fortsetzung in derselben
  Session. Die Skills brauchen bewusst kein Gesprächsgedächtnis (Output in Dateien) – eine
  Fortsetzung funktioniert technisch, kostet aber Fokus und Token, nicht Korrektheit.

**Regelfall:** `start-work.sh` und das anschließende `/requirements` (ggf. `/architecture`)
sollen in derselben, noch task-freien Session laufen – die Anforderung wird hier interaktiv
geschärft, bevor die eigentliche Implementierungs-Task beginnt. Für den nachfolgenden
`/implement`-Schritt gilt dagegen die **dringende Empfehlung**: eine neue Claude-Session öffnen.

**Warum (für den `/implement`-Schritt):**
- Kleiner Kontext → KI bleibt fokussiert auf die aktuelle Task
- Kein Übersprechen von Entscheidungen oder Fehlern aus vorherigen Tasks
- Weniger Token-Verbrauch, da kein irrelevanter Verlauf mitgeschleppt wird

**Grenze:** Nach Abschluss einer Task **nicht** die nächste Task in derselben Session
beginnen – dort gilt die Empfehlung uneingeschränkt.

**Wie:**
```bash
bash scripts/start-work.sh "<beschreibung>"   # Issue-first: legt Issue an, Nr. = Task-ID
# → gibt den Pfad des angelegten Worktrees aus
# → dorthin wechseln, in dieser Session: /requirements <task-id> (ggf. /architecture)
# → für /implement <task-id>: neue Claude-Session öffnen (Empfehlung)
```

Das Skript gibt am Ende immer einen Hinweis dazu.

---

## Parallele Sessions: eigener Worktree (nicht verhandelbar)

**Das Repository hat genau einen geteilten Arbeitsbaum – aber `HEAD`, Index und Working
Tree sind darin geteilter Zustand.** Laufen zwei Sessions im selben Verzeichnis, verschiebt
ein `git checkout`/`commit` der einen den `HEAD` unter der anderen. Beobachteter Vorfall (nothra/tch-gastro-services#71):
ein Commit landete auf dem falschen Branch, und der pre-push-Hook las fälschlich „auf `main`".

**Regel:** Jede Task arbeitet in einem **eigenen git-Worktree**. `start-work.sh` erzwingt das
per Default – es legt den Feature-Branch **nicht** im geteilten Baum an, sondern in einem
isolierten Worktree (Geschwister-Ordner `…​.worktrees/<branch>`), und lässt den Haupt-Baum
unberührt:

```bash
bash scripts/start-work.sh "<beschreibung>"        # → legt Worktree an, Pfad wird ausgegeben
cd <ausgegebener-worktree-pfad>                    # dort arbeiten (eigene Session)
```

- **Env-Schalter:** `FACTORY_NO_WORKTREE=1` = altes In-Place-Verhalten (nur bewusst nutzen);
  `FACTORY_WORKTREE_BASE=<dir>` = Basisordner der Worktrees; `FACTORY_WT_SKIP_INSTALL=1` = kein
  Install-Schritt (`commands.install`) im neuen Worktree; `FACTORY_WT_SKIP_COPY=1` (Alias `FACTORY_WT_SKIP_ENV=1`) =
  die in `start_work.copy_files` gelisteten (gitignoreten) Dateien **nicht** in den neuen Worktree spiegeln. Die Liste
  ist per Default leer (`[]`); sie nennt einzelne Dateien relativ zur Repo-Wurzel (keine Ordner oder Muster), eine im
  Worktree vorhandene Datei wird nie überschrieben, fehlende Unterordner werden angelegt, und eine Datei, die im
  Worktree nicht gitignoret ist, wird mit Warnung übersprungen – sonst committete `git add -A` sie (Factory-ADR-063 E23–E27).
  **Quelle** ist der Baum, in dem `start-work.sh` liegt (`$FACTORY_DIR`) – üblicherweise, aber nicht zwingend der
  Haupt-Baum: startet man die Task aus einem Worktree, dem eine gelistete Datei fehlt, wird sie still übersprungen.
- **Aufräumen nach dem Merge:** `git worktree remove <pfad>` (dann `git worktree prune`), und den
  lokalen Branch via `git gone` (siehe [Branch-Aufräumen](#branch-aufräumen)).
- **Warum kein Hook das erzwingt:** Ein In-Repo-Hook kann einen zweiten Prozess nicht daran
  hindern, `git` im selben Verzeichnis auszuführen. Nur **physische Isolation** (eigener Worktree
  oder Clone) verhindert die Kollision strukturell – deshalb ist sie Default im Startskript.

---

## Commit-Nachrichten

Format: `<typ>: <kurze Beschreibung im Imperativ>`

| Typ | Bedeutung |
|-----|-----------|
| `feat` | Neue Funktionalität |
| `fix` | Bugfix |
| `docs` | Nur Dokumentation |
| `refactor` | Kein neues Verhalten, keine Bugfixes |
| `test` | Nur Tests |
| `chore` | Build, CI, Tooling |

Beispiele:
- `feat: add user authentication via OAuth2`
- `fix: return 404 when order not found`
- `docs: document rebase workflow`

Keine Commit-Messages wie "WIP", "fix", "asdf" – jeder Commit soll für sich verständlich sein.
