# Task 156: begriffe-klaeren-und-pipeline-doku-angleichen

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Gemeinsame Umsetzung von #156 (führend, Task-ID) und #117; beide Issues schließt derselbe PR.

- **#156:** Glossar der Factory-Begriffe, einheitliche Verwendung in der Doku, Erklärung der drei Workflows mit zwei
  Mermaid-Diagrammen (Entwurf im Issue).
- **#117:** `.claude/commands/pipeline.md` an `scripts/run-pipeline.sh` angleichen. Maßgeblich ist der Abgleich im
  Issue-Kommentar vom 2026-12-28; ein Teil der ursprünglichen Funde ist bereits erledigt.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
> Vorläufig aus den Issues übernommen; `/requirements 156` schärft sie zur Spec.

**Aus #156**
- [ ] Glossar (Seite `factory`) definiert alle im Issue genannten Begriffe und ihre Beziehungen; Entscheidung zu „Stage" getroffen.
- [ ] `README.md`, `QUICKSTART.md`, `FACTORY.md`, `OPERATING.md`, Skills, Sub-Agenten und Personas verwenden die Begriffe entsprechend.
- [ ] `FACTORY.md` und `OPERATING.md` verweisen auf das Glossar.
- [ ] Die drei Workflows sind an einer Stelle erklärt, mit zwei Mermaid-Diagrammen, passend zu `scripts/run-pipeline.sh`.
- [ ] Bestehende Ablaufbeschreibungen sind abgestimmt oder verweisen darauf.

**Aus #117**
- [ ] `pipeline.md` beschreibt das Verhalten bei rotem Coverage-Gate, roten Tests nach dem Refactoring, Security-Verdict
  ungleich `PASSED` und Circuit Breaker wie das Skript; Phase 7 (`/pr-shepherd`) ist genannt.
- [ ] `pipeline.md` verweist für den Ablauf auf die kanonische Stelle, statt ihn erneut auszuschreiben.
- [ ] Zeile `tasks/pipeline-stuck-*.md` in `docs/factory/gitignore.factory` ist geprüft.
- [ ] Der zugehörige Eintrag in `docs/factory/kleinfunde.md` ist erledigt.

## Technische Notizen
- Änderungen unter `.claude/**` laufen über den Patch-Weg.
- Nur Doku, kein geändertes Verhalten; bestehende ADRs bleiben unverändert.
- Glossar nicht per `@import` laden; neue Datei braucht eine Zeile in `docs/factory/OWNERSHIP.md`.

## Offene Fragen
- Bleibt „Stage" (dann mit Definition von „Stage 1") oder wird der Begriff ersetzt?
- Gehört der in #117 vorgeschlagene Drift-Guard (Phasen-Nummer und Skill-Name) in diese Task? #156 ist auf Doku begrenzt.
- `.claude/commands/bug-fix.md`, „Hinweis für Stage 3", widerspricht laut #156 dem Skript: hier mit korrigieren?

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `docs/156-begriffe-klaeren-und-pipeline-doku-angleichen`
Erstellt: 2026-12-28 20:43
