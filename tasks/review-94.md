# Review: Task 94

Runde 2, Stand `e21f138`. Die beiden wichtigen Findings aus Runde 1 sind behoben.

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

Keine.

## Wichtige Findings (sollten behoben werden)

Keine.

## Nitpicks (optional)
- [ ] [logik, qualitaet] `scripts/checks/tests/factory-lock-94-tests.sh:122` – Die Mutation zu AK94.4 setzt `${WORDING_94[1]}` in „Im Fund stehen %s." ein. Index 1 ist `gilt auch für Lessons`, gemeint war offenbar `keine Fachinhalte` (Index 2). Die Probe schlägt trotzdem an, hängt aber an der Array-Reihenfolge. Fix: das Literal ausschreiben.
- [ ] [logik, qualitaet] `scripts/checks/tests/factory-lock-94-tests.sh:114` – `repeats_rule_94` nutzt auch allgemeine Fragmente wie `gilt auch für Lessons` (Zeile 41) und `abstrahiertes Beispiel` (Zeile 46) als Verbotsliste für die Skills. Ein harmloser Satz, etwa in `/codify`, würde AK94.4 fälschlich rot machen. Heute kommt keines der beiden Fragmente in `.claude/commands` vor. Fix: spezifischere Aussagen oder für diese Prüfung eine Teilmenge eindeutiger Aussagen.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-94-tests.sh:108` – `repeats_rule_94` erkennt nur wörtliche Wiederholungen, eine umformulierte Kopie der Regel bleibt grün. Das ist vertretbar, der Kommentar sollte die Grenze aber nennen.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-94-tests.sh:63` – `rule_section_94` schneidet denselben Abschnitt aus wie `fund_rule_flat_91` (`scripts/checks/tests/run-tests.sh:8341`). Schon in Runde 1 genannt und in der Task-Datei mit Begründung (AK94.8) nicht umgesetzt; kein erneuter Handlungsbedarf in diesem PR.
- [ ] [architektur] `docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:1144` und `:1161` – E43 und E45 verweisen nicht auf den Nachtrag, der sie ergänzt; bei E46 (Zeile 1180) gibt es einen solchen Verweis. Fix: „Ergänzt im Nachtrag 2026-12-27 (E75/E76)".

## Positives
- `assert_guarded_94` prüft Realstand und Mutation in einem Helfer und verlangt, dass nach dem Entfernen des Absatzes jede Aussage als fehlend gemeldet wird. So fällt auch eine Aussage auf, die anderer Text zufällig erfüllt.
- Eine eigene Probe deckt ab, dass der Hinweis in `INSTALL.md` erst hinter den Einbindungsschritten steht (AK94.5).
- Die Regel steht nur in „Fund-Ablage: Factory oder Projekt"; `INSTALL.md` fasst kurz zusammen und verweist, die fünf Skills bleiben unverändert (AK94.4).
- Die Doku-Aussagen zu sichtbaren Feldern und Prüfkategorien stimmen mit `_cri_herkunft` und `content_guard_check` überein.
- FS94.1 hat einen klaren Ausgang und passt zu Skills ohne eigenen Report („im Report bzw. in der Task-Datei").
- E75 und E76 schließen ohne Nummernkollision an E74 an und nennen Alternativen, Konsequenzen und den Anlass für eine neue Entscheidung.

## Testnachweis
- Vom Koordinator ausgeführt: `factory-lock-94-tests.sh` 19 grün, `factory-lock-91-tests.sh` 110 grün, `factory-lock-104-tests.sh` 213 grün, jeweils 0 rot. `ownership-check.sh`: Zuordnung vollständig und eindeutig.
- AK94.8: `create-issue.sh`, `content-guard.sh` und die bestehenden Testdateien sind nicht im Diff.
- Nicht ausgeführt: die vollständige Self-Test-Suite und die Projekt-Suite.

## Out-of-Scope
- `QUICKSTART.md:40` und `:66` (Perspektive architektur, dort als Wichtig eingestuft): Der Quickstart führt vollständig durch die Einbindung, auch mit `gh repo create … --private`, nennt die öffentliche Sichtbarkeit von Factory-Funden aber nicht und verlinkt `INSTALL.md` erst danach (Schritt 6). Wer ihm folgt, sieht den Hinweis erst nach dem Einbinden. Am Text nachgeprüft. Der Spec-Scope nennt nur `INSTALL.md`, AK94.5 ist erfüllt; deshalb zählt der Fund nicht für die Empfehlung. Fix: ein Satz mit Verweis neben „Privates Repo?" (Zeile 40), etwa zwei Zeilen.
  - Ablage: Kleinfund (Doku-Lücke, unter zehn Zeilen) auf der Seite `project`. Die Zieldatei `docs/project/kleinfunde.md` existiert nicht, deshalb steht er nach der Regel im Kopf von `docs/factory/kleinfunde.md` hier im Report.
- `docs/factory/OPERATING.md:202`: seit Runde 1 in `docs/factory/kleinfunde.md` abgelegt.

## Empfehlung
APPROVED
