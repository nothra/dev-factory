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
Volltext: `docs/specs/spec-156-begriffe-klaeren-und-pipeline-doku-angleichen.md`

- [ ] AK156.1 · Begriffe
- [ ] AK156.2 · Beziehungen
- [ ] AK156.3 · Stage
- [ ] AK156.4 · Schritt
- [ ] AK156.5 · Einbindung
- [ ] AK156.6 · Kein „Stage" als Betriebsart
- [ ] AK156.7 · „Phase" eindeutig
- [ ] AK156.8 · Übrige Begriffe
- [ ] AK156.9 · Verhalten unverändert
- [ ] AK156.14 · `FACTORY_RUN_MODE`
- [ ] AK156.15 · Nachtrag und Konsumenten-Hinweis
- [ ] AK156.10 · Drei Workflows
- [ ] AK156.11 · Zwei Diagramme
- [ ] AK156.12 · Keine Doppelung
- [ ] AK117.1 · Verhalten bei Stopp
- [ ] AK117.2 · Verweis statt Kopie
- [ ] AK117.3 · Bestehende Reihenfolge-Prüfung
- [ ] AK117.4 · Reste
- [ ] AK156.13 · Bug-Fix-Hinweis
- [ ] FS156.1 · Text-Anker
- [ ] FS156.2 · Verweise
- [ ] FS156.3 · Patch-Weg
- [ ] FS156.4 · Halber Stand

## Technische Notizen
- Änderungen unter `.claude/**` laufen über den Patch-Weg.
- Kein geändertes Verhalten; in `scripts/run-pipeline.sh` nur Ausgabetexte, Kommentare (D3) und
  `FACTORY_STAGE=3` → `FACTORY_RUN_MODE=AUTOMATIC` (D1a). ADRs bleiben unverändert, außer dem Nachtrag in Factory-ADR-004.
- Bis der `.claude/**`-Patch angewendet ist, auf diesem Branch keine Pipeline starten (FS156.4).
- Glossar nicht per `@import` laden; neue Datei braucht eine Zeile in `docs/factory/OWNERSHIP.md`.

## Offene Fragen
Keine; geklärt in `/requirements` (Spec, D1 bis D6).

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `docs/156-begriffe-klaeren-und-pipeline-doku-angleichen`
Erstellt: 2026-12-28 20:43
