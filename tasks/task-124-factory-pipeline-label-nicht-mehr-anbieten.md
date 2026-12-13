# Task 124: factory-pipeline-label-nicht-mehr-anbieten

## Status
- [x] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Spec: [`docs/specs/spec-124-factory-pipeline-label-nicht-mehr-anbieten.md`](../docs/specs/spec-124-factory-pipeline-label-nicht-mehr-anbieten.md)

`factory-pipeline` aus den Aspekt-Aufzählungen in `review.md`, `codify.md`, `security-review.md` (Patch-Workflow) und
`OPERATING.md` entfernen; Factory-Funde verweisen auf die Fund-Ablage. `start-work.sh` lehnt Aspekt-Labels außerhalb
von `labels.aspects ∪ labels.aspects_extra` hart ab (Seam bleibt fail-open, Entscheidung 2026-12-13, ADR-063 Q5-Nachtrag).

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] AK124.1 Kein ausgelieferter Anweisungstext (`.claude/commands`, `OPERATING.md`, `guidelines/`, `agents/`) nennt `factory-pipeline` – `OPERATING.md` erledigt; `.claude/commands/*` als Patch geliefert – Patch angewendet, Gate 3578 grün
- [x] AK124.2 `review.md`/`codify.md`/`OPERATING.md` nennen generische Aspekte + Verweis auf `labels.aspects_extra` – `OPERATING.md` erledigt; `review.md`/`codify.md` als Patch geliefert – Patch angewendet, Gate 3578 grün
- [x] AK124.3 `security-review.md` verweist für Harness-Funde auf die Fund-Ablage statt auf ein Label – als Patch geliefert – Patch angewendet, Gate 3578 grün
- [x] AK124.4 `start-work.sh --labels` mit erlaubten Labels (inkl. `aspects_extra`) passiert unverändert
- [x] AK124.5 `start-work.sh` lehnt unbekanntes Aspekt-Label vor jeder Aktion ab (Exit ≠ 0, Meldung, Mutationsbeleg)
- [x] AK124.6 Ohne Aspekt-Labels verhält sich `start-work.sh` wie bisher
- [x] AK124.7 ADR-063 Q5 trägt datierten Nachtrag (start-work.sh hart, Seam fail-open + Begründung)
- [x] AK124.8 CHANGELOG „Unreleased“ nennt Ablehnung und Text-Korrektur
- [ ] AK124.9 `pre-commit.sh` und `pre-push.sh` grün – Suite 3574 grün / 4 rot; rot sind nur AK124.1–3, die erst nach dem Patch grün werden
- [x] FS124.1–FS124.4 (leere CSV-Felder, Config unlesbar → fail-closed, beide Modi, keine Case-Normalisierung) mit Test belegt

## Technische Notizen
- `.claude/**` nur über `tasks/patch-124.diff` (Patch-Workflow); untracked Patch-Datei nach dem Apply entfernen.
- Label-Menge über `factory_cfg_list labels.aspects` / `labels.aspects_extra` (`scripts/lib/gate-config.sh`, schon gesourct).
- Prüfung direkt nach dem Argument-Parsing, vor Fetch/Issue/Worktree.
- Architektur: Factory-ADR-063, Nachtrag 2026-12-13 (E73 `start-work.sh` hart, E74 Seam fail-open).
- Der Guard `#431 AK-I3` verbot bisher jede Label-Prüfung in `start-work.sh` und im Seam; er prüft jetzt nur noch den
  Seam (bleibt fail-open), die Prüfung in `start-work.sh` belegen die #124-Tests.
- Patch-Erzeugung: geänderte Kopien im Scratchpad, Hunks wörtlich aus `git diff --no-index`, nur die Pfad-Kopfzeilen
  auf `a/.claude/commands/… b/.claude/commands/…` umgeschrieben. In dieser Session war `git apply --check` nicht
  freigegeben, die Prüfung steht deshalb noch aus.

Blocker 2026-12-13 (erledigt, Patch mit Freigabe angewendet, Gate 0 rot): `.claude/commands/{review,codify,security-review}.md` sind für Agenten gesperrt – Mensch prüft
und wendet an: `git apply --check tasks/patch-124.diff && git apply tasks/patch-124.diff`, danach
`bash scripts/project/checks/factory-suite-gate.sh` (erwartet 0 rot), `[~]` → `[x]`, Patch-Datei entfernen, committen.

## Offene Fragen
_Keine._ Entscheidung 2026-12-13: harte Ablehnung nur in `start-work.sh`, Seam bleibt fail-open.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/124-factory-pipeline-label-nicht-mehr-anbieten`
Erstellt: 2026-12-13 09:00
