# Spec: Eigenes Token für `create_factory_issue` (Seam und `factory-poll.yml`)

> Issue #103 · Herkunft: nothra/tch-gastro-services#441 (AK441.2, PR nothra/tch-gastro-services#458) ·
> Architektur: Factory-ADR-063, Nachtrag 2026-12-08 (E67–E72) · Vorgänger: Spec #91 (Seam, F8), Spec #104 (Inhaltsprüfung)

## Kontext

`create_factory_issue` (`scripts/lib/create-issue.sh`) legt einen Factory-Fund im Konsumenten im Factory-Repo
(`upstream.repo`) an, und zwar mit dem gerade aktiven `gh`-Login. Der einzige CI-Weg der Pipeline,
`.github/workflows/factory-poll.yml`, läuft mit dem eingebauten `GITHUB_TOKEN` und ohne Environment. Dieses Token hat
auf das Factory-Repo kein Recht. Ein Fund aus CI endet deshalb immer im Fallback F8 (Task-Datei).

`FACTORY_SYNC_TOKEN` kommt dafür nicht in Frage. Ein Fine-grained Token hat für alle ausgewählten Repos dieselben
Rechte, er dürfte im Factory-Repo also auch Code, PRs und Workflows schreiben. Der Konsument hat sich deshalb für ein
eigenes Fine-grained Token `FACTORY_CREATE_ISSUE_TOKEN` entschieden: nur das Factory-Repo, nur *Issues: Read and write*.

## Scope

**Inbegriffen:**
- Seam: Im Konsumenten-Zweig von `create_factory_issue` nutzen die `gh`-Aufrufe gegen das Factory-Repo (Duplikat-Suche
  und Anlage) `FACTORY_CREATE_ISSUE_TOKEN`, wenn es gesetzt und nicht leer ist. Ohne Token bleibt das heutige Verhalten.
- `factory-poll.yml`: Der Job `factory-poll` läuft im Environment `factory-poll` und reicht das Environment-Secret
  `FACTORY_CREATE_ISSUE_TOKEN` als gleichnamige Variable durch. `GH_TOKEN` bleibt das eingebaute `GITHUB_TOKEN`.
- `OPERATING.md` §0.6: zweites Token mit Anlegen, Rechten, Environment, Test-Lauf, Ablauf, Rotation und Symptom, dazu
  die Stelle, an der das Ablaufdatum dokumentiert wird.
- Kopfkommentare von `create-issue.sh` und `factory-poll.yml` (Einrichtungs-Checkliste) nachziehen.
- Tests in der ausgelieferten Suite (Seam-Verhalten mit `gh`-Stub, Workflow-Struktur).

**Nicht inbegriffen:**
- Secrets oder Environments in irgendeinem Repo anlegen, ändern oder umziehen (menschlicher Schritt; im Konsumenten
  nothra/tch-gastro-services liegt das Secret heute in `factory-update` und muss nach `factory-poll` umziehen, das ist
  ein Folgeschritt dort).
- Ein Guard-Job gegen ein gleichnamiges Repository-Secret (wie `guard` in `factory-update.yml`), Begründung in E71.
- Andere `gh`-Aufrufe der Pipeline (Labels, PRs, Kommentare im eigenen Repo) – sie bleiben beim aktiven Login bzw.
  `GH_TOKEN`.
- `create_issue` / `create_issue_idempotent` selbst und der Eigenbetrieb (kein `factory.lock`).
- Eine Prüfung des Token-Formats oder seiner Rechte vorab.

## Akzeptanzkriterien

- [ ] **AK103.1 · Token gesetzt (Konsument)** GIVEN ein Konsument (`factory.lock` mit gültigem `upstream.repo`) und
  `FACTORY_CREATE_ISSUE_TOKEN` ist nicht leer, `GH_TOKEN` hat einen anderen Wert WHEN `create_factory_issue` einen
  Fund anlegt THEN sehen **alle** `gh`-Aufrufe gegen das Factory-Repo (Duplikat-Suche `gh issue list --repo <upstream>`
  und jede Stufe von `gh issue create --repo <upstream>`) `GH_TOKEN=<Wert von FACTORY_CREATE_ISSUE_TOKEN>`, und die
  Issue-Nummer steht wie bisher allein auf stdout (Exit 0).
- [ ] **AK103.2 · Override nur für das Factory-Repo** GIVEN wie AK103.1 WHEN der Seam den Herkunftsblock baut (`gh pr
  view` im Konsumenten-Repo) THEN sieht dieser Aufruf das **ursprüngliche** `GH_TOKEN` (bzw. keins, wenn keins gesetzt
  war), und nach der Rückkehr hat die Aufrufer-Shell `GH_TOKEN` unverändert (Wert und Gesetzt-Zustand).
- [ ] **AK103.3 · Ohne Token unverändert** GIVEN ein Konsument und `FACTORY_CREATE_ISSUE_TOKEN` ist nicht gesetzt oder
  leer WHEN `create_factory_issue` aufgerufen wird THEN laufen die `gh`-Aufrufe mit dem unveränderten `GH_TOKEN` bzw.
  dem aktiven Login, und Ausgaben, Exit-Codes und F8/F8b-Verhalten gleichen dem Stand vor #103 (bestehende Tests aus
  `factory-lock-91-tests.sh` und `factory-lock-104-tests.sh` bleiben grün).
- [ ] **AK103.4 · Eigenbetrieb ignoriert das Token** GIVEN kein `factory.lock` und `FACTORY_CREATE_ISSUE_TOKEN` ist
  gesetzt WHEN `create_factory_issue` aufgerufen wird THEN läuft die Anlage im eigenen Repo mit unverändertem
  `GH_TOKEN` (das Token wird nicht verwendet).
- [ ] **AK103.5 · Inhaltsprüfung bleibt davor** GIVEN `FACTORY_CREATE_ISSUE_TOKEN` ist gesetzt und Titel oder Body
  verletzen die Inhaltsprüfung WHEN `create_factory_issue` aufgerufen wird THEN endet es mit Exit 3, **kein** `gh`-Aufruf
  findet statt und nichts wird geschrieben (E47 unverändert).
- [ ] **AK103.6 · Workflow verdrahtet** GIVEN `.github/workflows/factory-poll.yml` WHEN der Job `factory-poll` gelesen
  wird THEN trägt er `environment: factory-poll`, setzt `FACTORY_CREATE_ISSUE_TOKEN: ${{
  secrets.FACTORY_CREATE_ISSUE_TOKEN }}`, `GH_TOKEN` bleibt `${{ secrets.GITHUB_TOKEN }}`, und der Workflow referenziert
  kein Secret des Environments `factory-update` (`FACTORY_SYNC_TOKEN`). Ein Strukturtest in der ausgelieferten Suite
  belegt das.
- [ ] **AK103.7 · Doku** GIVEN `docs/factory/OPERATING.md` §0.6 WHEN ein Mensch das zweite Token einrichtet THEN findet er
  dort: Anlegen (nur Factory-Repo, nur *Issues: Read and write*, Ablauf höchstens 1 Jahr), Environment `factory-poll` mit
  Branch-Regel `main` und ohne gleichnamiges Repository-Secret, Test-Lauf, Ablauf und Rotation, das Symptom eines
  abgelaufenen Tokens (F8-Meldung) und die Stelle für das Ablaufdatum (Betriebsdokument des Projekts und Team-Kalender).
  Die Einrichtungs-Checkliste im Kopf von `factory-poll.yml` nennt das Environment und das Secret.

## Fehlerszenarien

- [ ] **FS103.1 · Token abgelehnt, kein Rückfall** GIVEN `FACTORY_CREATE_ISSUE_TOKEN` ist gesetzt und `gh issue create`
  scheitert damit (abgelaufen, widerrufen, Rechte zu knapp) WHEN `create_factory_issue` aufgerufen wird THEN folgt
  **kein** zweiter Versuch mit dem aktiven Login: der Fund geht über F8 in die Task-Datei (Exit 0, stdout leer) bzw.
  F8b (Exit 1), und die stderr-Meldung nennt `FACTORY_CREATE_ISSUE_TOKEN` als mögliche Ursache (Entscheidung Mensch
  2026-12-08).
- [ ] **FS103.2 · Wert tritt nie aus** GIVEN `FACTORY_CREATE_ISSUE_TOKEN` ist gesetzt WHEN `create_factory_issue` in
  einem beliebigen Ausgang endet (Anlage, Duplikat, F8, F8b, Exit 3) THEN steht der Token-**Wert** weder auf stdout
  noch auf stderr noch in der Task-Datei noch im Issue-Body (Herkunftsblock).
- [ ] **FS103.3 · Leerer Secret-Wert in CI** GIVEN das Environment `factory-poll` hat kein Secret (z. B. von GitHub
  automatisch angelegt) WHEN der Job läuft THEN ist `FACTORY_CREATE_ISSUE_TOKEN` leer und der Seam verhält sich nach
  AK103.3 (heute: F8).
- [ ] **FS103.4 · Aufrufer-Shell-Optionen** GIVEN der Seam ist in eine Shell mit `set -euo pipefail` gesourct WHEN
  `FACTORY_CREATE_ISSUE_TOKEN` oder `GH_TOKEN` ungesetzt sind THEN bricht nichts an `set -u` ab, und die Optionen der
  Aufrufer-Shell bleiben unverändert.

## Offene Fragen

- [x] Environment des Poll-Jobs: eigenes `factory-poll` statt `factory-update`, damit der Agent-Job nie im Environment
  des Sync-Tokens läuft (Entscheidung Mensch 2026-12-08, E68).
- [x] Token gesetzt, Anlage scheitert: direkt F8, kein Rückfall auf den Login (Entscheidung Mensch 2026-12-08, E69).
- [x] Guard gegen ein gleichnamiges Repository-Secret: nein, nur Doku-Regel (E71).
