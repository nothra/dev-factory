# ADR 068: Feature-Inventur der Pipeline-Zusatzfunktionen – was bleibt, was entfällt

## Status

Accepted (2026-12-12, Spec #46). Entscheidung je Funktion durch den Maintainer auf Grundlage der Belegtabelle unten.
Löst [ADR-008](008-async-trigger-mechanism.md) ab; umgesetzt mit Folge-Task A (#109, factory-poll entfernt, §2,
Entscheidungen E-A1 bis E-A3 im Nachtrag 2026-12-12). Mit A sind außerdem [ADR-013](013-task-issue-invariant.md) Entscheidung 4 (Issue → Task über `factory-poll.sh`) und
[ADR-045](045-prozess-messung-je-pipeline-lauf.md) Entscheidung 8 (Rechte von `factory-poll.yml`) gegenstandslos. Ergänzt
[ADR-063](063-factory-eigenes-repo-vendored-manifest.md) (Zeile `factory-ci.yml` der Mischdatei-Tabelle in D3, D6 und
Nachtrag E67–E72) und [ADR-064](064-konsumenten-vertrag-lock-als-ownership-quelle.md) D6 um den Grundsatz der
Konsumenten-Teilmenge (§2, §5). Die Umsetzung (Entfernen, Teilmenge herausschneiden) folgt in eigenen Tasks (§7).

## Kontext

Um den Kern „Bash orchestriert Skills“ sind acht Zusatzfunktionen gewachsen. Sie machen `scripts/run-pipeline.sh` und die
ausgelieferte Self-Test-Suite teuer. Am Messstand 2026-12-01 kosten sie zusammen ~475 von 2894 statisch gezählten Asserts
(~16 %), lokal ~1360 s (die Hälfte der Wanduhrzeit des Suite-Hauptteils, macOS) und in CI ~55 s (Kostentabelle in #46,
Messung in #55). Ihr Nutzen im Ein-Maintainer-Setup war nie belegt.

Mit nothra/tch-gastro-services#429 (T3) ziehen die offenen Issues des Ursprungs-Repos ins Factory-Repo um. Ohne diese
Inventur würden Issues für Funktionen übertragen, die danach gestrichen werden.

**Belegquellen:** `git log`, `tasks/` (Task-, Codify- und Telemetrie-Dateien, `interrupt-log.jsonl`) und Issues in beiden
Repos; `gh run list` und `gh variable list`. Stand 2026-12-12. Im Factory-Repo sind das 17 Pipeline-Läufe seit der
Herauslösung.

## Entscheidung

### §1 Entscheidung je Funktion

| Funktion | Nutzungsbeleg | Testkosten lokal / CI | Entscheidung |
|---|---|---|---|
| **Interrupt** ([ADR-004](004-stage3-interrupt-mechanism.md)) | 18 Auslösungen, davon 5 im Factory-Repo. Jede stoppte einen offenen Punkt, statt Erfolg zu melden (Merge-Konflikt, nicht angewendeter Patch, offene Security-Warnung). Ein Fehlalarm, behoben. | 115 s / 4,1 s | **bleibt** |
| **Stale-Verdict-Fingerprints** ([ADR-019](019-stage3-commit-seam-report-guard.md) §4) | Entstand aus einem echten Fehler: Ein veralteter `NEEDS_REWORK` löste nach einem Turn-Limit den Circuit Breaker aus (nothra/tch-gastro-services#310, nothra/tch-gastro-services#312). Danach griff der Guard mehrfach, jeweils mit hartem Abbruch statt falschem Weiterlaufen. | 331 s / 10,9 s | **bleibt** |
| **Turn-Budget** ([ADR-051](051-turn-limit-ceiling-implement-80.md), [ADR-065](065-turn-budget-nach-ak-zahl.md)) | Die meistbelegte Störung: Turn-Limit-Abbrüche in über 13 Tasks, daraus zwei ADRs. Bei `/implement` seit #49 kein Abbruch mehr belegt. | mit Tier zusammen 453 s / 22,1 s | **bleibt** |
| **Modell-Tier nach Größe** ([ADR-038](038-groessenabhaengige-modell-tier-wahl.md)) | Das Tier `light` lief bei 3 von 64 Aufrufen von `/implement` und `/review`, alle im Factory-Repo, ohne Qualitätsproblem. Die Schwellen (6 AK, 150 Diff-Zeilen) wurden nie nachkalibriert. | siehe Turn-Budget | **bleibt** |
| **Telemetrie-CSV** ([ADR-049](049-telemetrie-persistenz-je-pipeline-lauf.md)) | 19 CSVs in beiden Repos (17 davon im Factory-Repo) mit zusammen ~175 USD erfasst. Keine Auswertung, keine darauf gestützte Entscheidung. Gegenbelege: zwei Fehler der Funktion selbst und eine offene Datenschutz-Lücke in der Werte-Whitelist (nothra/tch-gastro-services#336). | 356 s / 12,4 s | **bleibt** (Default an, unverändert) |
| **Prozess-Metriken je Lauf** ([ADR-045](045-prozess-messung-je-pipeline-lauf.md)) | Läuft fail-open bei jedem Lauf. Nie veröffentlicht, weil `FACTORY_METRICS_ISSUE` in keinem Repo gesetzt ist. Die Reports sind gitignored und gehen mit dem Worktree verloren. | 83 s / 3,0 s | **bleibt** |
| **Post-Merge-Verify** ([ADR-007](007-post-merge-verification.md)) | Der CI-Job läuft bei jedem Push auf `main` und endet ohne konfigurierten Healthcheck mit „übersprungen“. Das Factory-Repo hat kein Deploy-Ziel. | 2 s / 0,5 s | **optional (Default aus)**, wie heute: Ohne `FACTORY_HEALTHCHECK_URL`/`_CMD` ist sie ein No-op. Keine Änderung. |
| **factory-poll / Label `factory::run`** ([ADR-008](008-async-trigger-mechanism.md)) | 444 Zeitplan-Läufe im Ursprungs-Repo, alle Leerläufe. Nie ein Issue mit `factory::run`, das nötige Secret fehlte. `schedule` ist stillgelegt seit nothra/tch-gastro-services#284. Das Design überspringt Phase 1 (nothra/tch-gastro-services#288). | 19 s / 1,8 s | **entfällt** (§2) |

**Bewusst gegen die Beleglage entschieden:** Bei Telemetrie, Modell-Tier und Prozess-Metriken fehlt eine belegte
Auswertung oder Entscheidungswirkung. Der Maintainer hat sie trotzdem beibehalten. Die Beleglage steht hier, damit eine
spätere Neubewertung daran anknüpfen kann. Kriterium dafür: Bis zur nächsten Inventur stützt sich keine Kalibrierung und
keine Entscheidung auf diese Daten.

### §2 factory-poll entfällt – Umfang

Entfernt werden in einer Folge-Task (§7, A):

- `scripts/factory-poll.sh` und `.github/workflows/factory-poll.yml` samt Tests und `OWNERSHIP.md`-Zeilen
- die Label-Zustandsmaschine `factory::run/running/done/failed/interrupted`: Doku in `git-workflow.md` („GitHub-Labels“),
  Labels in den Repos nur mit Freigabe
- `OPERATING.md`, damals §0.4 (Async-Start) und die Verweise darauf, die Zeile „Async-Start“ in `FACTORY.md`
- **der CI-Weg von `FACTORY_CREATE_ISSUE_TOKEN`:** Er lief im Job `factory-poll` (ADR-063, Nachtrag E67–E72, #103). Mit
  dem Job entfällt der einzige CI-Aufrufer. `create_factory_issue` bleibt für lokale Läufe unverändert. Ob das Token
  ganz entfällt oder für einen künftigen CI-Aufrufer dokumentiert bleibt, entscheidet die Folge-Task.
- **`OPERATING.md` „Zweites Token: `FACTORY_CREATE_ISSUE_TOKEN`“:** Anlegen mit dem Environment `factory-poll` beim
  Konsumenten, Test-Lauf per `workflow_dispatch` von `factory-poll.yml` und Rotation hängen am Poll-Job. Der Abschnitt
  entfällt oder wird auf den lokalen Weg umgeschrieben, je nach Entscheidung zum Token (Punkt davor).
- **Denylist für das Präfix `factory::` im Issue-Seam** (`scripts/lib/create-issue.sh`, `_cri_is_reserved_label`;
  [ADR-018](018-central-issue-seam.md)): Ihre einzige Begründung ist ein ungewollter Lauf über `factory::run`. Behalten
  (defense-in-depth für ein reserviertes Präfix) oder entfernen entscheidet die Folge-Task. Am Entscheid hängen der
  Haupttest „13. Security-Guard“ in `scripts/checks/tests/run-tests.sh`, der Nebentest in
  `scripts/checks/tests/factory-lock-91-tests.sh` und der Satz „Der `factory::`-Präfix ist der Pipeline vorbehalten und
  wird vom Seam verworfen“ in den Skills `.claude/commands/review.md`, `codify.md` und `security-review.md`.
- **Verweise, die mit der Entfernung veralten:** Kommentar in `scripts/run-pipeline.sh` (Poll-Aufruf von außen), Kopf von
  `scripts/install-yq.sh`, Projekt-Guard `#431 AK-F4` in `scripts/project/tests/run-tests.sh`, die Asserts AK103.6/103.7
  in `scripts/checks/tests/run-tests.sh` und `scripts/checks/tests/factory-lock-103-tests.sh`, die yq-Abnehmerliste in
  `OPERATING.md` (nennt den Job `factory-poll`), der ADR-013-Abschnitt in `git-workflow.md` („für den Auto-Trigger
  (`factory::run`) erreichbar“) und die zwei Kleinfunde zum Environment `factory-poll` in `docs/factory/kleinfunde.md`.
- **Entscheidungen anderer ADRs, die mit A gegenstandslos werden:** ADR-013 Entscheidung 4 (`factory-poll.sh`
  materialisiert die Task-Datei aus dem Issue) und ADR-045 Entscheidung 8 (`pull-requests: read`/`actions: read` für
  `factory-poll.yml`). Beide ADRs tragen dazu ab jetzt einen Hinweis nach dem Muster von ADR-008; A setzt den
  Nachtrag „gegenstandslos seit ADR-068“, sobald die Entfernung gemergt ist.
- **Release-Hinweis:** `CHANGELOG.md` „Unreleased“ leitet Konsumenten an, das Environment `factory-poll` samt Secret
  einzurichten (#103). Wird vor dem Merge von A released, steht dort der Hinweis auf diese Ablösung; A streicht den
  Eintrag oder ersetzt ihn durch die Entfernung.

**Die Aufzählung oben ist nicht abschließend.** A arbeitet alle Treffer von
`git grep -e factory-poll -e 'factory::'` ab, außer in der Historie (ältere ADR-Nachträge, Lessons, `tasks/`). Die Liste
benennt die Stellen, an denen A etwas zu entscheiden hat; die Grep-Regel deckt die übrigen ab.

ADR-008 erhält den Status „Superseded by ADR-068“, sobald die Entfernung gemergt ist.

### §3 Telemetrie, Modell-Tier, Prozess-Metriken: unverändert

Keine Config-Änderung, kein neuer Schalter. `--no-telemetry` bleibt der vorhandene Ausschalter je Lauf.

### §4 Post-Merge-Verify: optional, Default aus – Ist-Zustand

Die Funktion ist schon optional: Ohne `FACTORY_HEALTHCHECK_URL`/`FACTORY_HEALTHCHECK_CMD` tut sie nichts. Sie bleibt für
Konsumenten mit Deploy-Ziel erhalten. Es ist kein neuer Schalter nötig.

### §5 Grundsatz: Self-Test-Suite beim Konsumenten nur als Teilmenge

Beim Konsumenten sind die Factory-Dateien hash-gleich zum Release; das erzwingt `factory-integrity`. Die volle Suite ist
im Factory-Repo schon gegen genau diese Dateien gelaufen. Ihr Großteil prüft beim Konsumenten denselben Code ein zweites
Mal. Fehler im Factory-Testcode, den der Konsument nicht ändern darf, blockieren aber seinen Merge. Beispiel: #61 machte
beim ersten Einbinden 4 von 6 Läufen rot.

1. **Volle Suite nur im Factory-Repo.** `factory-self-test` bleibt dort Required Check, unverändert.
2. **Beim Konsumenten eine Teilmenge als Required Check.** Sie enthält nur Prüfungen, die beim Konsumenten ein anderes
   Ergebnis haben können als im Factory-Repo:
   - Config-Schichtung mit `factory.defaults.yml`
   - `commands.*` und die Gates mit der Konsumenten-Config
   - die `pre-*.d`-Erweiterungen und die Hook-Installation
   - bash-, yq- und Git-Version des Runners
3. **Die Teilmenge steht in einer eigenen Datei**, nicht in markierten Abschnitten der vollen Suite. So ist der Schnitt
   sichtbar und gegen Drift prüfbar, wie die Aufteilung in ADR-064 D6. Die volle Suite führt die Teilmenge mit aus.
   **Verhältnis zu ADR-064 D6:** D6 bleibt gültig. Die Teilmenge ist Teil der ausgelieferten, konsumenten-neutralen Suite
   und prüft Factory-Verhalten *unter* der Konsumenten-Config, nicht den Zustand projekteigener Dateien. Ob sie dafür die
   echte Config des Konsumenten liest oder eine Fixture, ist offen (B, unten); liest sie die echte, muss B das Kriterium
   „Factory-Repo-spezifisch“ aus D6 dafür ausdrücklich abgrenzen.
4. **Release-Bedingung ausdrücklich:** Ein Release-Tag entsteht nur von einem `main`-Stand mit grünem
   `factory-self-test`. Darauf stützt sich das gesenkte Gate-Niveau beim Konsumenten. Heute ist das nicht erzwungen:
   Weder `.github/workflows/release.yml` noch `scripts/factory-release-check.sh` prüfen einen Lauf (offen für B).
5. **Kein „Job, aber nicht required“** (vgl. [ADR-041](041-config-validation-ci-required-check.md) Option C, ADR-064).
   Der Konsumenten-Check ist Required Check oder existiert nicht.
6. **`commands.test` beim Konsumenten soll seine Produkt-Suite sein**, nicht die Factory-Suite. Heute steht das nur in
   Spec 51 und im Kopf von `scripts/project/checks/factory-suite-gate.sh`; `/setup-project` und `OPERATING.md` sagen es
   nicht ausdrücklich (offen für B).

**Offen für die Umsetzungs-Task (§7, B):**
- Name des Required Checks: `factory-self-test` mit kleinerem Umfang (kein Ruleset-Umbau) oder ein neuer Name
- Konkreter Schnitt der Teilmenge
- Migration im Ruleset der Konsumenten und Nachtrag in [ADR-029](029-branch-protection-main-ruleset.md) (Check-Liste der
  Konsumenten, Soll-Ist-Abgleich per `gh api`), falls Name oder Umfang des Checks sich ändern – ADR-029 verlangt für
  Ruleset-Änderungen einen ADR und den dokumentierten Befehl
- Erzwingen der Release-Bedingung (Punkt 4) in `release.yml` oder `factory-release-check.sh`
- Echte Konsumenten-Config oder Fixture – und damit die Abgrenzung zu ADR-064 D6 (Punkt 3)
- Abgrenzung des Teils „Config-Schichtung“ zum Required Check `config-validation` (ADR-041)
- Einbindung der Teilmengen-Datei in die Testgruppen und deren Parallellauf ([ADR-066](066-self-test-gruppen-parallel.md))
- Doku-Nachtrag zu Punkt 6 in `/setup-project` und `OPERATING.md`

### §6 Einordnung der offenen Issues für T3 (nothra/tch-gastro-services#429, T3-AK3.1)

| Issue | Funktion | Einordnung |
|---|---|---|
| nothra/tch-gastro-services#288 | factory-poll | **schließen statt übertragen**, Verweis auf ADR-068 §2 |
| nothra/tch-gastro-services#290 | factory-poll (CLI-Pin im Poll-Workflow) | **schließen statt übertragen**, Verweis auf ADR-068 §2 |
| nothra/tch-gastro-services#336 | Telemetrie | übertragen (Funktion bleibt; Datenschutz-Lücke offen) |
| nothra/tch-gastro-services#342 | Stale-Verdict | übertragen |
| nothra/tch-gastro-services#275 | Turn-Budget (Turn-Limit-Retry) | übertragen |
| nothra/tch-gastro-services#359 | Interrupt | übertragen |
| nothra/tch-gastro-services#178 | Deploy-Gate (`refs/factory/*`), nicht `post-merge-verify.sh` | von dieser ADR nicht betroffen, T3 ordnet regulär ein |
| nothra/tch-gastro-services#323 | Statusausgabe, keine der acht Funktionen | übertragen; von dieser ADR ebenfalls nicht betroffen, die Einordnung hat der Maintainer schon entschieden (2026-12-12) |

### §7 Folge-Tasks

- **A** – factory-poll entfernen (§2)
- **B** – Konsumenten-Teilmenge der Self-Test-Suite umsetzen (§5)

Beide werden erst nach Freigabe als Issue im Factory-Repo angelegt.

## Alternativen

- **„Optional (Default aus)“ für Telemetrie und Modell-Tier:** verworfen. Ein Schalter allein spart keine Testzeit, solange
  beide Zweige getestet werden (#46), und er fügt Config-Fläche hinzu.
- **„Entfällt“ für Telemetrie, Modell-Tier und Prozess-Metriken:** empfohlen, vom Maintainer verworfen. Er behält die
  Datenbasis (§1).
- **factory-poll auf Eis legen** (Code bleibt, keine Tests): verworfen. Ungetesteter, ausgelieferter Code verrottet, und
  das Design verletzt die Phasengrenze (nothra/tch-gastro-services#288).
- **Volle Suite weiter beim Konsumenten:** verworfen (§5). Das zweite Prüfen desselben Codes bringt keine Sicherheit,
  blockiert aber den Konsumenten-Merge bei Factory-Flakes.

## Konsequenzen

- Die Suite schrumpft lokal nur um ~19 s (factory-poll). Die großen Kostenblöcke (Telemetrie, Turn-Budget/Tier,
  Stale-Verdict) bleiben. Die Laufzeit-Antwort bleibt der Linux-Container aus #55. Weitere Einsparung ist dort
  möglich, z. B. durch das Streichen der Mutationsbelege für Stale-Verdict.
- `run-pipeline.sh` ändert sich durch diese ADR nicht; factory-poll ruft die Pipeline nur von außen auf.
- Die Prozess-Metriken (§1, bleibt) laufen nach A nur noch lokal: `factory-poll` war laut ADR-045 der einzige Ort, an
  dem die Pipeline in CI misst. Die Messreihe entsteht damit ausschließlich aus lokalen Läufen.
- Konsumenten verlieren mit §5 den Voll-Test als Pflicht-Check. Sie gewinnen Merges, die nicht mehr an
  Factory-Testcode-Fehlern hängen. Die Absicherung liegt dann bei `factory-integrity` und der Release-Bedingung.
- T3 kann die Issue-Einordnung aus §6 direkt übernehmen.

## Nachtrag 2026-12-12 – Entscheidungen der Folge-Task A (#109)

Die zwei in §2 offen gelassenen Punkte hat der Maintainer für Folge-Task A entschieden (Spec #109):

- **E-A1 · `FACTORY_CREATE_ISSUE_TOKEN` entfällt ganz.** Nicht nur der CI-Weg im Job `factory-poll`, sondern auch der
  Override in `create_factory_issue` (`scripts/lib/create-issue.sh`), seine Tests und der Abschnitt „Zweites Token“ in
  `OPERATING.md`. Begründung: Ohne CI-Aufrufer gibt es keinen belegten Nutzer; ein für einen künftigen Aufrufer
  vorgehaltener Pfad ist Code ohne Nutzungsbeleg, genau was diese Inventur abbaut. Lokal genügt das aktive `gh`-Login.
  Funde aus Konsumenten-CI landen wie vor #103 im Fallback F8. Damit ist der ADR-063-Nachtrag 2026-12-08 (E67–E72)
  gegenstandslos. Ein künftiger CI-Weg braucht eine eigene Entscheidung.
- **E-A2 · Die `factory::`-Denylist im Issue-Seam entfällt.** Ihre einzige Begründung (ADR-018, ungewollter Lauf über
  `factory::run`) fällt mit dem Label weg; ein Präfix ohne Bedeutung zu verwerfen ist toter Code. Mit ihr entfallen der
  Haupttest „13. Security-Guard“, der Nebentest in `factory-lock-91-tests.sh` und der Satz in den Skills `review.md`,
  `codify.md`, `security-review.md`. Die Ausnahme in ADR-018 ist damit gegenstandslos.
- **E-A3 · Aufräumen in den Repos ist ein menschlicher Schritt nach dem Merge.** Labels `factory::*`, Environment
  `factory-poll` und Secret werden nicht von der Pipeline gelöscht, sondern einzeln mit Freigabe des Maintainers;
  der Fine-grained PAT hinter dem Secret wird dabei widerrufen, nicht nur das Secret gelöscht.
  Konsumenten erhalten den Hinweis über `CHANGELOG.md`.

## Nachtrag 2026-12-13 – Entscheidungen der Folge-Task B (#110)

Die in §5 offen gelassenen Punkte hat der Maintainer für Folge-Task B entschieden (Spec #110):

- **E-B1 · Der Check behält den Namen `factory-self-test`.** Der Job im ausgelieferten `factory-ci.yml` ruft
  `scripts/checks/factory-self-test.sh` auf. Das Skript wählt den Umfang am selben Merkmal wie `factory-integrity`: ohne
  `factory.lock` (Factory-Repo) läuft die volle Suite, mit `factory.lock` (Konsument) die Teilmenge. Jobname und Trigger
  bleiben gleich, die Konsumenten migrieren ihr Ruleset nicht ([ADR-029](029-branch-protection-main-ruleset.md),
  Nachtrag 2026-12-13). *Verworfen:* ein neuer Jobname. Er hätte jeden Konsumenten zu einer Ruleset-Änderung gezwungen,
  und bis dahin hätte der fehlende alte Check jeden Merge blockiert.
- **E-B2 · Schnitt = Umzug vorhandener Abschnitte + neue Smoke-Tests.** Die Teilmengen-Datei
  `scripts/checks/tests/consumer-subset-tests.sh` ist eine Testgruppe nach [ADR-066](066-self-test-gruppen-parallel.md).
  Sie ist allein startbar, die volle Suite startet sie als Gruppe mit. Sie übernimmt unverändert sieben Abschnitte aus
  `run-tests.sh`: Config-Schichtung (nothra/tch-gastro-services#25, Phase 1b), Gate-Kommandos in `run-pipeline.sh`
  (nothra/tch-gastro-services#431 AK-H3/H4), `pre-*.d` (nothra/tch-gastro-services#431 Gruppe G), `commands.*`
  (nothra/tch-gastro-services#431 Gruppe H), Fail-closed bei unlesbarer Config (nothra/tch-gastro-services#431 /test),
  Hook-Installation (nothra/tch-gastro-services#262) und Hook-Umgebung (#6). Neu kommen Smoke-Tests hinzu
  (`scripts/checks/tests/lib/consumer-smoke.sh`): `git worktree`, `yq` = gepinnte Version aus `install-yq.sh` und die echte
  Config; die bash-Version wird protokolliert. Die yq-Prüfung ist nur beim Konsumenten (`factory.lock`) eine Assertion. In der
  vollen Suite des Factory-Repos ist sie ein Hinweis, weil der Hinweis-Job `factory-self-test-macos` yq nach
  [ADR-067](067-preflight-erweiterungspunkt-nur-warnend.md) §6 bewusst ungepinnt nimmt und die Suite ohne yq weiter mit
  `skip_yq` läuft. Ein Drift-Guard in der vollen Suite hält die Abschnittsliste fest. *Verworfen:* nur umziehen. Das fängt beim Konsumenten nur Abweichungen der Runner-Versionen, nicht seine Config.
  *Verworfen:* nur neue Smoke-Tests. Dann wären `pre-*.d` und die Hook-Installation beim Konsumenten kaum abgedeckt.
- **E-B3 · Die Teilmenge liest die echte Config.** Gelesen werden nur `factory.defaults.yml` (Factory-Datei) und
  `factory.config.yml` (Anpassungsstelle, die jedes Repo hat). Das ist dieselbe Ausnahme, die der Neutralitäts-Guard #28
  AK6 schon kennt. Damit ist das Kriterium „Factory-Repo-spezifisch“ aus ADR-064 D6 abgegrenzt: Die Teilmenge prüft
  Factory-Verhalten unter der Config des Repos, nicht den Zustand projekteigener Dateien wie `ci.yml` oder
  `OWNERSHIP.md`. **Abgrenzung zu `config-validation`** ([ADR-041](041-config-validation-ci-required-check.md)):
  `config-validation` prüft, ob die geschichtete Config gültig ist. Die Teilmenge prüft, wie die Gates sie verwenden,
  z. B. dass ein gesetztes `commands.<k>` genau so aufgelöst wird. Sie führt die Kommandos nicht aus, denn
  `commands.test` ist die Produkt-Suite des Konsumenten.
- **E-B4 · Die Release-Bedingung wartet mit Timeout.** `scripts/factory-release-check.sh --self-test <tag>` liest die
  Check-Runs `factory-self-test` der App `github-actions` auf dem Tag-Commit. Es zählt der neueste Lauf (höchste ID).
  `success` gibt frei. Jede andere Conclusion bricht sofort ab. Fehlt der Lauf, läuft er noch oder scheitert die
  Abfrage, wiederholt das Skript sie bis zum Timeout: Default 60 Versuche × 30 s, einstellbar über
  `FACTORY_RELEASE_WAIT_TRIES` und `FACTORY_RELEASE_WAIT_INTERVAL`. Danach endet es mit Exit 1. `release.yml` ruft die
  Stufe vor Manifest und Release auf und erhält `checks: read`. Der Filter auf die App verhindert, dass ein gleichnamiger
  Check einer anderen App den Release freigibt. Vor der ersten Abfrage muss der Tag-Commit auf `origin/main` liegen
  (`release.yml` checkt mit `fetch-depth: 0` aus) und darf keine `factory.lock` enthalten (Security-Review #110). Nur dann
  steht hinter dem grünen Lauf die volle Suite aus dem Workflow von `main`. Ein grüner PR-Lauf hängt an einem Head-SHA,
  dessen Workflow aus dem PR stammt, und dieser SHA landet beim Squash nie auf `main`. Sonst Exit 1, bei fehlendem
  `main`-Ref Exit 2. *Verworfen:* sofort abbrechen. Das ist einfacher, aber ein Tag direkt nach
  dem Merge wäre dann regelmäßig rot gewesen und hätte einen manuellen Re-run gebraucht.
  *Verworfen:* `pr-check-wait.sh` wiederverwenden. Das Skript liest den Rollup eines PRs, nicht einen Commit, und lässt
  einen roten Lauf auch neben einem späteren grünen Re-run gewinnen.
