# Task 156: begriffe-klaeren-und-pipeline-doku-angleichen

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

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
- [x] AK156.5 · Einbindung
- [x] AK156.6 · Kein „Stage" als Betriebsart
- [x] AK156.7 · „Phase" eindeutig
- [x] AK156.8 · Übrige Begriffe
- [x] AK156.9 · Verhalten unverändert
- [x] AK156.14 · `FACTORY_RUN_MODE`
- [x] AK156.15 · Nachtrag und Konsumenten-Hinweis
- [x] AK156.10 · Drei Workflows
- [x] AK156.11 · Zwei Diagramme
- [x] AK156.12 · Keine Doppelung
- [x] AK117.1 · Verhalten bei Stopp
- [x] AK117.2 · Verweis statt Kopie
- [x] AK117.3 · Bestehende Reihenfolge-Prüfung
- [x] AK117.4 · Reste
- [x] AK156.13 · Bug-Fix-Hinweis
- [x] FS156.1 · Text-Anker
- [x] FS156.2 · Verweise
- [x] FS156.3 · Patch-Weg
- [x] FS156.4 · Halber Stand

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
Suiten grün (4368 und 685 Tests, 0 rot), die Patch-Datei ist gelöscht.

### Prüfung in `/implement` (2026-12-28)
- Beide Suiten erneut grün (4368 und 685 Tests, 0 rot), ebenso `ownership-check.sh` und `import-context-limit-check.sh`.
- AK156.8: `README.md` beschrieb `/requirements` als Pipeline-Schritt und die Skills als „Slash-Commands"; an das Glossar
  angepasst.
- AK156.15: Der Text von PR #162 enthält den Abschnitt „Für Konsumenten zu tun".

### AK156.11 (erledigt)
Der Mensch hat beide Diagramme in `OPERATING.md` auf dem Branch in GitHub angesehen und bestätigt (2026-12-28). Der
dazu ausgelöste Interrupt `MISSING_INFO` ist damit aufgelöst.

### Rework nach `/review` (2026-12-28)
- Wichtiges Finding behoben: `CHANGELOG.md` nennt die Umbenennung, die Schrittnamen und „Für Konsumenten zu tun".
- Nitpicks behoben: Grenze des Circuit Breakers in `OPERATING.md`, Bug-Fix-Weg in `GLOSSAR.md` und `README.md`, Umbruch in
  `OPERATING.md`, Grammatik in `run-tests.sh`; in `factory-lock-156-tests.sh` Existenzprüfung je Pfad, weitere Suche nach
  „Phase" mit Kontrollprobe und ermittelte statt fester Skill-Anzahl.
- Bewusst offen (alle optional): Texte unter `.claude/**` (Patch-Weg), Kante ohne `/pr-shepherd` im Diagramm (die Diagramme
  sind nach Sichtprüfung abgenommen, AK156.11), Überschrift „Pipeline-Übersicht" (Verweisziel und Test-Anker), eigene
  Einträge für „Betriebsart" und „Interrupt" (nicht verlangt), gemeinsamer Test-Helfer mit `run-tests.sh`, Trennlinie in
  `factory-lock-157-tests.sh`.

### Refactoring (`/refactor`)
- Die beiden Kopien der Skill-Ermittlung aus `run-pipeline.sh` (#81-Guard und Testgruppe 156) sind jetzt der Helfer
  `pipeline_skills` in `scripts/checks/tests/lib/assert-helpers.sh`. Damit ist der oben offene Punkt „gemeinsamer
  Test-Helfer" erledigt.
- Kosmetik aus dem Review: Testname in `factory-lock-118-tests.sh` (feste Soll-Reihenfolge), zwei Umbrüche in
  `run-tests.sh` und `OPERATING.md`.
- Nicht zusammengelegt: die Suchmuster für alte Begriffe (Testgruppe 156 und Projekt-Suite). In `lib/` träfe sie der
  Guard „AK14: auch die Test-Suite nutzt den früheren Variablennamen nicht mehr".
- Die übrigen „bewusst offen"-Punkte bleiben unverändert; keine neuen Funde außerhalb des Diffs.

### PR-Shepherd
PR-Shepherd 2026-12-29: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

## Testunabhängigkeit
- Tests: Sub-Agent factory-test

## Offene Fragen
Keine; geklärt in `/requirements` (Spec, D1 bis D6).

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
Siehe `tasks/codify-156.md`: Nachträge zu den Lessons „CHANGELOG-Eintrag" und „AK mit Binär-Artefakt".

---
Branch: `docs/156-begriffe-klaeren-und-pipeline-doku-angleichen`
Erstellt: 2026-12-28 20:43
