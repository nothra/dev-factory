# Spec: GitHub-Actions auf Node-24-Majors heben – `actions/checkout@v7`, Artifact-Actions im selben Zug (#43)

## Kontext

Jeder CI-Lauf zeigt die Warnung „Node.js 20 is deprecated … actions/checkout@v4". Die Factory selbst braucht kein Node;
die Laufzeit gehört allein zu den JavaScript-Actions, die die Workflows einbinden. Die Analyse (Stand 2026-11-30, per
`gh api` gegen die `action.yml` der Tags) ergibt **drei** betroffene Actions, nicht nur `checkout`:

| Action | heute | `runs.using` heute | Ziel | `runs.using` Ziel | Fundstellen |
|--------|-------|--------------------|------|-------------------|-------------|
| `actions/checkout` | `@v4` | `node20` | `@v7` (v7.0.1) | `node24` | 15 in 5 Workflows |
| `actions/upload-artifact` | `@v4` | `node20` | `@v7` (v7.0.2) | `node24` | 1 (`factory-update.yml`, Job `fetch`) |
| `actions/download-artifact` | `@v4` | `node20` | `@v8` (v8.0.2) | `node24` | 1 (`factory-update.yml`, Job `publish`) |

Die Artifact-Actions erscheinen in der PR-CI nicht als Warnung, weil `factory-update.yml` nur über Release/Zeitplan
läuft. Sie gehören trotzdem in diesen Zug: Release v0.8.1 liefert `factory-update.yml` als ersten echten automatischen
Update-PR an Konsumenten aus – dort träfe die Node-20-Warnung (und später der Abbruch) genau diesen Workflow.

Fundstellen `actions/checkout@v4` je Workflow (Issue nannte 12, inzwischen 15 durch #41/#66):

- Seite `factory` (ausgeliefert): `factory-ci.yml` (7×), `factory-update.yml` (4×), `factory-poll.yml` (1×)
- Seite `project`: `ci.yml` (2×), `release.yml` (1×)

### Verhaltensänderungen v4 → Ziel (geprüft)

- **checkout v5:** nur Laufzeit `node24`, Mindest-Runner 2.327.1 (GitHub-gehostet erfüllt das).
- **checkout v6:** Credentials stehen in einer separaten Datei unter `$RUNNER_TEMP`, eingebunden per
  `includeIf.gitdir:<workspace>/.git.path` **und** `includeIf.gitdir:<workspace>/.git/worktrees/*.path`
  (`src/git-auth-helper.ts`, v7.0.1, Z. 370–379). Relevant für `factory-poll.yml`: `factory-poll.sh` ruft
  `run-pipeline.sh` direkt im Checkout-Workspace auf (kein `start-work.sh`, kein Worktree) und pusht von dort
  (`git -C "$FACTORY_DIR" push`) mit dem ausgecheckten Token – das deckt der Eintrag `<workspace>/.git` ab; der
  Worktree-Eintrag deckt zusätzlich einen Push aus einem Worktree unter `.git/worktrees/<name>` ab. Kein Skript der Factory liest oder ändert `http.*.extraheader` oder
  `.git/config`-Credentials direkt (`git grep` über `scripts/`, Stand Analyse). Jobs mit `persist-credentials: false`
  (alle `factory-update.yml`-Jobs, `fetch-container-smoke`) sind nicht betroffen.
- **checkout v7:** blockiert Fork-PR-Checkout unter `pull_request_target`/`workflow_run`; ESM-Umstellung. Kein
  Workflow nutzt diese Trigger.
- **upload-artifact v5–v7:** `node24`; v7 kann „direct upload" (`archive: false`), Default bleibt gezippt. Genutzte
  Eingaben (`name`, `path`, `if-no-files-found`, `overwrite`, `retention-days`) bestehen unverändert.
- **download-artifact v5–v8:** `node24`; v8 bricht bei Digest-Mismatch per Default ab (`digest-mismatch: error`) und
  entpackt nur noch gezippte Downloads. Der Upload zippt per Default, der Download per `name` – Verhalten gleich;
  der strengere Digest-Default ist ein Sicherheitsgewinn für die Übergabe `fetch` → `publish`.

## Scope

**Inbegriffen:**

- Alle `uses: actions/checkout@v4` in `.github/workflows/*.yml` → `actions/checkout@v7`.
- `actions/upload-artifact@v4` → `@v7`, `actions/download-artifact@v4` → `@v8` in `factory-update.yml`.
- Bestehende Verdrahtungs-Tests nachziehen, die die Schrittliste wörtlich prüfen
  (`scripts/checks/tests/factory-lock-41-tests.sh`, `wf_fetch_ok_41`, `ci_smoke_ok_41`).
- Ein Guard, der eine Rückkehr auf Node-20-Majors in den Workflows verhindert (siehe AK6).
- Prosa nachziehen, die die **aktuelle** Version nennt: `docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md`
  (Z. 567), `docs/factory/lessons/factory-workflow.md` (Z. 28). Historische Vorfall-Narrative und abgeschlossene
  Task-/Security-Berichte (`tasks/security-22.md`, `tasks/security-37.md`) bleiben unverändert.
- CHANGELOG-Eintrag unter „Unreleased" (ausgelieferte Workflows ändern sich für Konsumenten).

**Nicht inbegriffen:**

- Pinning der Actions per Commit-SHA (Supply-Chain-Fund aus `tasks/security-22.md`) – eigenes Thema.
- Ersatz einer Action durch eigene `git clone`-/Upload-Schritte.
- Neue Eingaben der Ziel-Versionen nutzen (`archive: false`, `skip-decompress`, explizites `digest-mismatch`) – der
  Default reicht; kein Gold-Plating.
- Selbst gehostete Runner älter als 2.327.1: wird im CHANGELOG als Voraussetzung genannt, nicht technisch geprüft.
- Weitere Drittanbieter-Actions: keine vorhanden (alle `uses:` sind die drei obigen).

## Akzeptanzkriterien

- [ ] **AK1 – checkout v7:** GIVEN `.github/workflows/*.yml`, WHEN man nach `actions/checkout@` sucht, THEN steht jede
  Fundstelle auf `actions/checkout@v7` und keine mehr auf `@v4` (15 Stellen in 5 Workflows); `with:`-Eingaben
  (`fetch-depth`, `persist-credentials`, `ref`) bleiben unverändert.
- [ ] **AK2 – Artifact-Actions auf node24:** GIVEN `factory-update.yml`, WHEN man die Artifact-Schritte liest, THEN steht
  der Upload auf `actions/upload-artifact@v7` und der Download auf `actions/download-artifact@v8`, Eingaben unverändert.
- [ ] **AK3 – Keine Node-20-Warnung in CI:** GIVEN der PR zu #43, WHEN seine CI-Läufe (`ci.yml`, `factory-ci.yml`)
  durchlaufen, THEN zeigen sie grün und ohne Annotation „Node.js 20 is deprecated" (Beleg: `gh run view` /
  Check-Annotationen des PR-Laufs in der Task-Datei, Technische Notizen). Für `factory-update.yml` und
  `factory-poll.yml`, die in der PR-CI nicht laufen, gilt als Beleg `runs.using: node24` der gewählten Majors
  (Tabelle im Kontext).
- [ ] **AK4 – Push-Pfad `factory-poll.yml` begründet:** GIVEN `factory-poll.yml` mit `actions/checkout@v7` ohne
  `persist-credentials: false`, WHEN die Pipeline aus einem Worktree pusht, THEN ist in der Task-Datei begründet, dass
  die v6-Credential-Ablage greift (includeIf für `.git` und `.git/worktrees/*`, Quelle `git-auth-helper.ts` v7.0.1)
  und kein Factory-Skript die Credentials in `.git/config` erwartet.
- [ ] **AK5 – Verdrahtungs-Tests grün:** GIVEN `scripts/checks/tests/factory-lock-41-tests.sh`, WHEN die ausgelieferte
  Suite läuft, THEN prüfen `wf_fetch_ok_41` und `ci_smoke_ok_41` die neuen Versionen und sind grün; die bestehenden
  Mutationen bleiben rot.
- [ ] **AK6 – Guard gegen Node-20-Majors (TDD):** GIVEN die Workflows, WHEN die Suite läuft, THEN schlägt ein Guard
  „#43" fehl, sobald `actions/checkout` unter v5, `actions/upload-artifact` unter v5 oder `actions/download-artifact`
  unter v5 eingebunden ist (Major-Vergleich, nicht Textgleichheit auf `@v7`, damit spätere Hebungen den Guard nicht
  brechen). Ausgelieferte Workflows (`factory-*.yml`) prüft die **ausgelieferte** Suite (konsumenten-neutral);
  `ci.yml`/`release.yml` prüft die **Projekt-Suite** (`scripts/project/tests/run-tests.sh`, Factory-ADR-064 D6).
  Mutationsbeleg: der Guard war gegen den Stand vor der Änderung rot, und ein Mutant mit `@v4` macht ihn wieder rot
  (Beleg in der Task-Datei).
- [ ] **AK7 – Prosa nachgezogen:** GIVEN `docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md` und
  `docs/factory/lessons/factory-workflow.md`, WHEN man nach `actions/checkout@v4` sucht, THEN steht dort die neue
  Version bzw. eine versionsneutrale Formulierung; `tasks/security-*.md` bleiben unverändert.
- [ ] **AK8 – CHANGELOG:** GIVEN `CHANGELOG.md`, WHEN man „Unreleased" liest, THEN beschreibt ein Eintrag die Hebung
  der drei Actions in den ausgelieferten Workflows, nennt den Mindest-Runner 2.327.1 für selbst gehostete Runner und
  den strengeren Digest-Default von `download-artifact@v8`; für GitHub-gehostete Runner ist nichts zu tun.

## Fehlerszenarien

- [ ] Selbst gehosteter Runner < 2.327.1: Job scheitert beim Laden der Action – dokumentiert (AK8), nicht abgefangen.
- [ ] Digest-Mismatch zwischen `fetch` und `publish`: `publish` endet rot statt mit Warnung – gewollt (fail-closed).
- [ ] Ein späterer PR fügt einen Workflow mit `actions/checkout@v4` hinzu: Guard AK6 wird rot.

## Offene Fragen

- [x] Artifact-Actions im selben Zug? – **Ja** (Begründung im Kontext: Release v0.8.1 liefert `factory-update.yml` an
  Konsumenten aus). Ralf kann das bei der Phase-2-Freigabe zurückstellen.
- [x] SHA-Pinning? – **Nein**, bleibt eigenes Thema (Issue „Nicht im Scope", `tasks/security-22.md`).
- [x] ADR nötig? – **Nein:** reine Versionshebung ohne neue Entscheidung; die Verdrahtung aus Factory-ADR-063 bleibt.
