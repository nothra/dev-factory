# Task 156: begriffe-klaeren-und-pipeline-doku-angleichen

## Status
- [x] In Bearbeitung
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

- [x] AK156.1 · Begriffe
- [x] AK156.2 · Beziehungen
- [x] AK156.3 · Stage
- [x] AK156.4 · Schritt
- [ ] AK156.5 · Einbindung
- [ ] AK156.6 · Kein „Stage" als Betriebsart
- [ ] AK156.7 · „Phase" eindeutig
- [ ] AK156.8 · Übrige Begriffe
- [ ] AK156.9 · Verhalten unverändert
- [ ] AK156.14 · `FACTORY_RUN_MODE`
- [ ] AK156.15 · Nachtrag und Konsumenten-Hinweis
- [x] AK156.10 · Drei Workflows
- [ ] AK156.11 · Zwei Diagramme
- [x] AK156.12 · Keine Doppelung
- [ ] AK117.1 · Verhalten bei Stopp
- [ ] AK117.2 · Verweis statt Kopie
- [x] AK117.3 · Bestehende Reihenfolge-Prüfung
- [x] AK117.4 · Reste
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
- Kein ADR-Trigger (Spec, „Offene Fragen").
- Die Tabelle in `OPERATING.md` §2.1 zählt jetzt wie die Pipeline (`/implement` = Schritt 1); Phase 1 hat keine Nummern.
- Kommentare mit „Stage-3" stehen noch in `scripts/raise-interrupt.sh`, `scripts/factory-commit.sh` und
  `scripts/checks/interrupt-check.sh`. Die Spec nennt diese Dateien nicht im Scope.
- **Für den PR-Text (AK156.15):** `Closes #156`, `Closes #117` und unter „Für Konsumenten zu tun": projekteigene Dateien auf
  `FACTORY_STAGE` prüfen und auf `FACTORY_RUN_MODE=AUTOMATIC` anpassen.

### Blocker (erledigt)
Blocker 2026-12-28, erledigt am selben Tag: Der Mensch hat den `.claude/**`-Patch angewendet. Danach waren beide
Suiten grün (4368 und 685 Tests, 0 rot), die Patch-Datei ist gelöscht. Die Darstellung der beiden Diagramme hat der
Mensch auf GitHub geprüft (AK156.11, anhand des Issues).

Noch abzuhaken, nach Prüfung im Lauf: AK156.5 bis AK156.9, AK156.11, AK156.13 bis AK156.15, AK117.1, AK117.2 und
FS156.1 bis FS156.4.

## Offene Fragen
Keine; geklärt in `/requirements` (Spec, D1 bis D6).

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `docs/156-begriffe-klaeren-und-pipeline-doku-angleichen`
Erstellt: 2026-12-28 20:43
