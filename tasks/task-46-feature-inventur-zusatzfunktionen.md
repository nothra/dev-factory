# Task 46: feature-inventur-zusatzfunktionen

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Feature-Inventur der acht Pipeline-Zusatzfunktionen mit Nutzungsbeleg und Entscheidung je Funktion, als
ADR-068. Dazu der Grundsatz zur Self-Test-Suite beim Konsumenten (Teilmenge). Entscheidungs-Task: Entfernen und
Umsetzen folgen in eigenen Tasks. Spec: `docs/specs/spec-46-feature-inventur-zusatzfunktionen.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [x] AK1 · Entscheidung je Funktion mit Beleg und Testkosten in ADR-068 §1
- [x] AK2 · Beleglücke und Neubewertungs-Kriterium für Telemetrie, Modell-Tier, Prozess-Metriken (ADR-068 §1)
- [x] AK3 · Umfang „factory-poll entfällt“ inkl. CI-Weg `FACTORY_CREATE_ISSUE_TOKEN` (ADR-068 §2)
- [x] AK4 · Issue-Einordnung für T3 (ADR-068 §6), deckungsgleich mit §1
- [x] AK5 · Grundsatz Konsumenten-Teilmenge (ADR-068 §5)
- [x] AK6 · ADR-Index, Herkunftsbegriffe nur qualifiziert, ADR-Links gültig
- [x] AK7 · Folge-Tasks A und B benannt (ADR-068 §7); Anlage nur nach Freigabe

## Technische Notizen
- ADR-068 (neu), Zeile in `docs/factory/adr/README.md`. Für Spec und ADR greifen die vorhandenen Glob-Zeilen in
  `OWNERSHIP.md` (`docs/specs/**`, `docs/factory/adr/**`).
- ADR-008 bleibt bis zum Merge von Folge-Task A „Accepted“; erst dann „Superseded by ADR-068“.
- Guard `#426 AK-B1` (`scripts/checks/tests/run-tests.sh`, feste ADR-Nummernliste) um `068` ergänzt – wie bei ADR-067.
- Kein Produktionscode, keine Config. `run-pipeline.sh` bleibt unverändert.
- /implement (2026-12-12): Entscheidungs-Task ohne Produktionscode – der „Test“ sind die Guards `#426 AK-B1/B3/B4`
  (B1 mit `068` in der Nummernliste). AK1–AK5/AK7 per Abgleich ADR-068 ↔ Spec, AK4-Deckung §6↔§1 geprüft (nothra/tch-gastro-services#288 und
  nothra/tch-gastro-services#290 → schließen). Alle 15 relativen ADR-Links in ADR-068 (Stand Runde 2) zeigen auf vorhandene Dateien; Herkunftsbegriffe nur qualifiziert.
  Factory-Suite im Container: 3628 grün, 0 rot.

## Offene Fragen
- [x] Entscheidungen je Funktion – vom Maintainer bestätigt (2026-12-12)
- Randbefunde (Turn-Budget invertiert bei statischem Override; `/codify` mit 8 Turns zu knapp): als Issue nur nach Freigabe

## Review-Findings
<!-- Wird durch /review befüllt -->
- Runde 1 (`tasks/review-46.md`, NEEDS_REWORK): alle 8 wichtigen Findings behoben – ADR-068 §2 um „Zweites Token“,
  `factory::`-Denylist und veraltende Verweise ergänzt; §5 um Verhältnis zu ADR-064 D6, nicht erzwungene
  Release-Bedingung und weitere offene Punkte für B; Banner in ADR-008, Gegenverweise in ADR-063/064; Ursprungs-Referenzen
  qualifiziert; „Turn-Budget (Turn-Limit-Retry)“; Messherkunft angeglichen. 7 von 11 Nitpicks umgesetzt; offen: Auslöser
  der Neubewertung und Empfehlungs-Wortlaut (Maintainer-Entscheidung), Template-Abschnitt und README-Beziehung (bewusst).
  Suite im Container danach 3628 grün, 0 rot.
- Runde 2 (`tasks/review-46.md`, NEEDS_REWORK): alle 4 wichtigen Findings behoben – §2 nennt Haupttest „13. Security-Guard“
  und die drei Skill-Texte zur `factory::`-Denylist; §5.6 als Soll formuliert, Doku-Nachtrag und ADR-029-Nachtrag unter
  „Offen für B“; Banner in ADR-063 um §2 (E67–E72) und §5.4 (D6) erweitert, `CHANGELOG.md` „Unreleased“ mit
  Ablösungshinweis, §2 mit Release-Hinweis. Nitpicks umgesetzt: weitere veraltende Verweise (kleinfunde, OPERATING,
  git-workflow), Banner-Wortlaut, „Zeile `factory-ci.yml`“, Kontext-Satz, Anführungszeichen, ADR-041 Option C,
  Reihenfolge in ADR-064, Einordnung #323, Link-Zahl. Nicht umgesetzt: AK6-Trennung (Finding trifft nicht zu –
  Herkunftsbegriffe prüft Projekt-Guard C1), Tabellen-/Aufzählungsstil, `Factory-ADR-`-Präfix (uneinheitliche
  Präzedenz), Commit-Betreff (beim Squash kürzen). C1 war durch ein Zitat in `review-46.md` rot, behoben.
  Factory-Suite im Container 3628 grün, Projekt-Suite 496 grün, je 0 rot.
- Runde 3 (`tasks/review-46.md`, NEEDS_REWORK → Circuit Breaker): 1 wichtiges Finding (ADR-013 E4 und ADR-045 E8 fehlten,
  Konsequenz „Metriken nur lokal“, Liste in §2 nicht abschließend). Maintainer-Entscheidung: Text-Fix ohne vierten
  Durchgang. Umgesetzt (Status-Satz und §2 nennen beide Entscheidungen, Hinweise in ADR-013/045, Konsequenz-Satz,
  Grep-Regel in §2), Fix-Diff per Sichtprüfung abgenommen → APPROVED.

- /test (2026-12-12): Entscheidungs-Task ohne Produktionscode, keine neuen Tests nötig – die Guards `#426 AK-B1/B3/B4`
  decken ADR-Index und -Nummern ab. Factory-Suite 3628 grün, Projekt-Suite 496 grün, je 0 rot. Coverage-Schwelle entfällt (Doku-Diff).

- /refactor (2026-12-12): Entscheidungs-Task ohne Produktionscode – der Diff ändert nur Doku (ADR-068, Spec, Banner/Hinweise in
  ADR-008/013/045/063/064, CHANGELOG) und eine Zahl in der ADR-Nummernliste des Guards `#426 AK-B1`. Kein Code-Refactoring
  nötig, kein Verhalten geändert; Text-Feinschliff lief bereits in den Review-Runden 1–3. Funde außerhalb des Diffs: keine.

- /security-review (2026-12-12, `tasks/security-46.md`): PASSED, keine kritischen oder wichtigen Findings. Zwei Hinweise
  für den Umfang der Folge-Tasks: A – Aufräum-Anweisung für bestehende `FACTORY_CREATE_ISSUE_TOKEN`/Environment
  `factory-poll` beim Konsumenten; B – Konsumenten-Check erst verkleinern, wenn die Release-Bedingung erzwungen ist.

## Codify-Notizen
- /codify (2026-12-12, `tasks/codify-46.md`): 1 Lesson (Ablöse-ADR: Betroffenheit per Grep-Regel statt Liste) in
  `lessons/factory-workflow.md` + `INDEX.md`. Security-Hinweise bleiben Umfang von Folge-Task A/B.
- PR-Shepherd 2026-12-12: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `feature/46-feature-inventur-zusatzfunktionen`
Erstellt: 2026-12-12 14:34
