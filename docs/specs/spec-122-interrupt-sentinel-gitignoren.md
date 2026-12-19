# Spec: Interrupt-Sentinel `tasks/INTERRUPT-*.md` gitignoren

## Kontext

`scripts/raise-interrupt.sh` schreibt das Sentinel `tasks/INTERRUPT-<id>.md`. `scripts/checks/interrupt-check.sh` und
`scripts/run-pipeline.sh` werten es aus, und `run-pipeline.sh` entfernt ein veraltetes Sentinel im Pre-flight des
nächsten Laufs. Es ist ein **transientes Signal**, kein Historien-Artefakt (Factory-ADR-004).

Trotzdem steht es als einziges transientes `tasks/`-Artefakt nicht in der `.gitignore`. `tasks/pipeline-stuck-*.md`
und `tasks/metrics-*.md` sind ignoriert, `tasks/interrupt-log.jsonl` ist es bewusst nicht (append-only Audit-Spur).

**Beobachteter Auslöser** (nothra/tch-gastro-services#351): Ein Pipeline-Commit, der breit staged, nahm während eines
aktiven Interrupts das Sentinel mit in den Task-PR. Gelangt es nach `main`:

1. zählt `scripts/metrics.sh` in jedem Clone dauerhaft einen offenen Interrupt zu viel;
2. löscht `run-pipeline.sh` beim nächsten Lauf eine **getrackte** Datei – der Working Tree ist danach nicht sauber,
   und der Guard „Working Tree nicht sauber" schlägt an (selbstverstärkend);
3. liest ein Poller, der die Existenz des Sentinels prüft, einen Fehlschlag als Interrupt.

Die Konvention „Sentinel nie committen" gilt bereits (kein getracktes `INTERRUPT-*.md` auf `main`), wird aber
nicht erzwungen. Adoptierende Projekte erhalten den Factory-Anteil der `.gitignore` über
`docs/factory/gitignore.factory`; die Lücke besteht also auch bei ihnen.

## Scope

**Inbegriffen:**
- Das Muster für das Interrupt-Sentinel im **Factory-Anteil** der `.gitignore` (`docs/factory/gitignore.factory`),
  damit es an adoptierende Projekte ausgeliefert wird.
- Ein erklärender Kommentar, der Sentinel (transient, ignoriert) und `tasks/interrupt-log.jsonl` (Audit-Spur,
  bewusst getrackt) unterscheidbar hält.
- Die zusammengesetzte `.gitignore` dieses Repos auf demselben Stand (Erzeugung über `factory-sync.sh --compose`,
  nicht von Hand – `OWNERSHIP.md`).
- Tests, die die Ignore-Wirkung und die Nicht-Ignorierung der Nachbar-Artefakte belegen.
- CHANGELOG-Eintrag unter „Unreleased" mit Hinweis für Konsumenten.

**Nicht inbegriffen** (Entscheidung Entwickler 2026-12-19):
- Ein Push-/CI-Gate, das ein getracktes Sentinel ablehnt (fängt `git add -f` und Altbestände) – ggf. eigenes Issue.
- Aktives Entfernen bereits getrackter Sentinels in adoptierenden Projekten (`git rm --cached`); nur Hinweis im
  CHANGELOG.
- Änderungen an `raise-interrupt.sh`, `interrupt-check.sh`, `run-pipeline.sh` oder `metrics.sh`.
- Ein Poll-Skript (`factory-poll.sh`): existiert in diesem Repo nicht.

## Akzeptanzkriterien

- [ ] AK1 – GIVEN der Factory-Anteil `docs/factory/gitignore.factory` WHEN `git check-ignore` gegen ihn für
  `tasks/INTERRUPT-122.md` und `tasks/INTERRUPT-1.md` geprüft wird THEN sind beide Pfade ignoriert.
- [ ] AK2 – GIVEN die committete, zusammengesetzte `.gitignore` dieses Repos WHEN dieselben Pfade geprüft werden THEN
  sind sie ignoriert, UND `factory-sync.sh --compose --check` meldet keine Drift.
- [ ] AK3 – GIVEN beide `.gitignore`-Stände WHEN `tasks/interrupt-log.jsonl`, `tasks/task-122-interrupt-sentinel-gitignoren.md`
  und `tasks/interrupt-122.md` (Kleinschreibung, kein Sentinel-Name) geprüft werden THEN ist **keiner** dieser Pfade
  ignoriert – das Muster greift nur auf das Sentinel.
- [ ] AK4 – GIVEN `docs/factory/gitignore.factory` WHEN man den Block um das neue Muster liest THEN erklärt ein
  Kommentar, dass das Sentinel ein transientes Signal ist und sich vom bewusst getrackten
  `tasks/interrupt-log.jsonl` unterscheidet.
- [ ] AK5 – GIVEN ein Repo mit der neuen `.gitignore` und einem vorhandenen, ungetrackten `tasks/INTERRUPT-<id>.md`
  WHEN breit gestaged wird (`git add -A` bzw. `git add tasks/`) THEN landet das Sentinel nicht im Index.
- [ ] AK6 – GIVEN die Interrupt-Mechanik WHEN die bestehenden Tests zu `raise-interrupt.sh`, `interrupt-check.sh` und
  zum Pre-flight von `run-pipeline.sh` laufen THEN sind sie unverändert grün (Ignorieren ändert nichts am Dateisystem).
- [ ] AK7 – GIVEN `CHANGELOG.md` WHEN man „Unreleased" liest THEN steht dort ein Eintrag zu #122 mit „Für Konsumenten
  zu tun": ein bereits getracktes `tasks/INTERRUPT-*.md` per `git rm --cached` aus dem Index nehmen, weil `.gitignore`
  getrackte Dateien nicht erfasst.

## Fehlerszenarien

- [ ] Bereits getracktes Sentinel (Altbestand): `.gitignore` wirkt nicht – abgedeckt nur durch den CHANGELOG-Hinweis
  (AK7), kein Gate (Nicht-Scope).
- [ ] `git add -f tasks/INTERRUPT-<id>.md`: umgeht die Ignore-Regel bewusst – nicht abgefangen (Nicht-Scope).
- [ ] Projekt-Fragment `.gitignore.project` mit Negation (`!tasks/INTERRUPT-*.md`): Projekt-Entscheidung, die Factory
  greift nicht ein.

## Offene Fragen

- [ ] Push-Gate gegen getrackte Sentinels als Folge-Issue oder `kleinfunde.md`? Schwelle laut
  `docs/factory/guidelines/git-workflow.md` → „Zentraler Anlage-Weg" (Factory-ADR-043); Entscheidung bei `/codify`.
