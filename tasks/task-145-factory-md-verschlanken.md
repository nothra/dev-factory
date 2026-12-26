# Task 145: factory-md-verschlanken

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
`docs/factory/FACTORY.md` (v0.12.0: 184 Zeilen, 13.363 Bytes) wird in jeder Session und jedem Pipeline-Schritt geladen und enthält Doppelungen und Details, die anderswo kanonisch stehen. v0.12.0 hat gegenüber v0.11.0 rund 0,9 KB hinzugefügt.

Der Deckel aus Factory-ADR-047 §4 (38.000 Bytes) gilt für den gesamten `@import`-Kontext. In diesem Repo sind 31.320 Bytes belegt, in einem Konsumenten mit größerer `PROJECT-CONTEXT.md` 37.399 Bytes. Dort bleiben rund 600 Bytes: Wächst der ausgelieferte Teil beim nächsten Update stärker, wird der Pre-Push-Check rot.

Nicht Teil:

- Wiederverwendungs-Stufe in `/implement` (#42)
- Deckel als CI-Required-Check (#119)
- `CLAUDE.md` und `PROJECT-CONTEXT.md` bestehender Konsumenten (gehören dem jeweiligen Projekt)

## Akzeptanzkriterien
Volltext (GIVEN/WHEN/THEN): [`spec-145`](../docs/specs/spec-145-factory-md-verschlanken.md)

- [ ] **AK1** Regel-Inventar vollständig, jeder neue Ort belegt
- [ ] **AK2** Ausgelagerte Regeln sind per Verweis oder „Laden bei"-Trigger auffindbar
- [ ] **AK3** Agent-Rollen: Tabelle unverändert, Klassen nur knapp erklärt, Verweis auf ADR-071/072
- [ ] **AK4** Guardrails ohne Doppelungen; `install-hooks.sh`, `commit-msg`-Hook und `install-yq.sh` bleiben genannt
- [ ] **AK5** „Self-Improvement Loop" entfernt, Prinzip 6 trägt `/codify`
- [ ] **AK6** Alle „Laden bei"-Trigger erhalten
- [ ] **AK7** `clean-code.md`: TypeScript-Regel auf höchstens zwei Sätze plus Verweis
- [ ] **AK8** Volltext in `lessons/code-style.md`, Zeile in `INDEX.md`, Trigger um `/implement` ergänzt
- [ ] **AK9** Referenz-, Begriffs- und Ownership-Regel nur in einer der beiden Projektdateien
- [ ] **AK10** Container-Lauf in `PROJECT-CONTEXT.md` gekürzt, `colima` und `FACTORY_FORCE_FULL_SUITE=1` bleiben
- [ ] **AK11** Vorlagen geprüft, Ergebnis je Vorlage festgehalten
- [ ] **AK12** Alle vier Dateien kleiner; Werte vorher/nachher in Task-Datei und PR-Body
- [ ] **AK13** Deckel-Grenzen unverändert, im Kommentar begründet, Check grün
- [ ] **AK14** Nachtrag Factory-ADR-047 und CHANGELOG-Eintrag
- [ ] **AK15** Betroffene Guards angepasst statt abgeschwächt
- [ ] **AK16** Lint, beide Suiten und Pre-Push grün

## Technische Notizen
Kürzungskandidaten (Einsparungen geschätzt):

| Stelle | Kürzung | ca. |
|---|---|---|
| Agent-Rollen | Tabelle behalten, Erklärung der Ausführungsklassen auf Factory-ADR-071/072 verweisen | 0,7 KB |
| Guardrails | Doppelungen mit Prinzip 7 und den Kern-Kurzregeln streichen, `yq`-Regel kürzen (muss geladen bleiben) | 0,7 KB |
| Pipeline-Übersicht | Messen/Telemetrie auf einen Verweis nach `OPERATING.md` kürzen | 0,2 KB |
| „Laden bei"-Trigger | Beschreibungen straffen, Trigger erhalten | 0,5 KB |
| Self-Improvement Loop | streichen (steht in Prinzip 6) | 0,3 KB |
| `guidelines/clean-code.md` | TypeScript-Abschnitt zu Fallbacks als Lesson auslagern, Kernsatz bleibt | 1,0 KB |

Zusätzlich zu prüfen (die ersten beiden gehören zum Dauerkontext dieses Repos, zusammen 7.291 Bytes, und entlasten bestehende Konsumenten nicht):

| Datei | Prüfpunkte |
|---|---|
| `CLAUDE.md` (1.159 Bytes) | Referenz- und Begriffsregel stehen auch in `PROJECT-CONTEXT.md` → „Konventionen", Ruleset `protect-main` und `start-work.sh` auch in `FACTORY.md`: je Regel einen Ort festlegen |
| `docs/factory/PROJECT-CONTEXT.md` (6.132 Bytes) | „Build, Test, Lint" (größter Abschnitt, rund 1,8 KB): Details zum Container-Lauf auslagern; „Konventionen" und „Architektur": Doppelungen mit `CLAUDE.md`, `OWNERSHIP.md` und ADRs; Abschnitte ohne Inhalt (Projekt-Labels, Stolpersteine) kürzen |
| `templates/CLAUDE.md`, `templates/docs/factory/PROJECT-CONTEXT.md` | schon schlank (zusammen 3.256 Bytes); nur kleine Überschneidungen: Ruleset/`start-work.sh` mit `FACTORY.md`, Anpassungsstellen mit `customization-points.txt`. Betrifft neue Konsumenten |

- Keine geltende Regel geht verloren: Beleg über ein Regel-Inventar vorher/nachher.
- Mehrere Tests in `scripts/checks/tests/run-tests.sh` prüfen Abschnitte und Formulierungen der `FACTORY.md`; betroffene Guards werden bewusst angepasst, nicht entfernt.
- Tests in `scripts/project/tests/run-tests.sh` setzen Teile von `CLAUDE.md` und `PROJECT-CONTEXT.md` voraus (beide Imports, Liste der Anpassungsstellen, Label-Tabelle, erlaubte Stellen für Herkunftsbegriffe).
- Kriterium für das Auslagern bleibt Factory-ADR-047 §1.

## Offene Fragen
Keine. Entscheidungen E1–E5 (2026-12-26) stehen in der Spec: Deckel bleibt bei 38.000 Bytes, kein festes Größenziel,
TypeScript-Kernsatz bleibt geladen, Projektdateien dieses Repos werden gekürzt.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `docs/145-factory-md-verschlanken`
Erstellt: 2026-12-26 10:39
