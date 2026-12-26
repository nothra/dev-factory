# Spec: FACTORY.md, CLAUDE.md und PROJECT-CONTEXT.md verschlanken (#145)

## Kontext

`docs/factory/FACTORY.md` wird in jeder Session und jedem Pipeline-Schritt geladen, hier und in jedem Konsumenten. Sie
enthält Doppelungen und Details, die anderswo kanonisch stehen. Der Deckel aus Factory-ADR-047 §4 (38.000 Bytes) gilt
für den gesamten `@import`-Dauerkontext. Messung am Stand v0.12.0 (`fd158e2`):

| Datei | Bytes | Seite |
|-------|------:|-------|
| `docs/factory/FACTORY.md` | 13.363 | `factory` |
| `docs/factory/guidelines/clean-code.md` | 4.083 | `factory` |
| `docs/factory/guidelines/testing-standards.md` | 4.633 | `factory` |
| `docs/factory/guidelines/tdd-principles.md` | 1.950 | `factory` |
| `docs/factory/PROJECT-CONTEXT.md` | 6.132 | `project` |
| `CLAUDE.md` | 1.159 | `project` |
| **Summe** | **31.320** | |

Ein Konsument mit größerer `PROJECT-CONTEXT.md` liegt bei 37.399 Bytes. Wächst der ausgelieferte Teil beim nächsten
Update um mehr als 601 Bytes, wird dort der Pre-Push-Check rot.

## Entscheidungen (Mensch, 2026-12-26)

- **E1 – Deckel bleibt:** `MAX_IMPORT_LINES` (750) und `MAX_IMPORT_BYTES` (38.000) werden **nicht** neu hergeleitet.
  Eine Neuherleitung (Ist + 25 %) ergäbe rund 34.000 Bytes und nähme dem Konsumenten die gewonnene Luft wieder.
- **E2 – Kein festes Größenziel:** Doppelungen entfernen und das Ergebnis messen. Erwartet sind rund 2,4 KB weniger in
  `FACTORY.md` (Schätzung, kein Kriterium).
- **E3 – TypeScript-Regel:** In `clean-code.md` bleibt ein Kernsatz, der Volltext zieht nach `lessons/code-style.md`.
- **E4 – Projektdateien:** `CLAUDE.md` und `PROJECT-CONTEXT.md` dieses Repos werden gekürzt. Die Vorlagen unter
  `templates/` werden geprüft und nur bei echter Doppelung angepasst.
- **E5 – ADR (Vorschlag Requirements, `/architecture` darf abweichen):** kein neuer ADR, sondern ein datierter Nachtrag in
  Factory-ADR-047 zu E1 und E3. Die Mechanik des ADR bleibt unverändert.

## Scope

**Inbegriffen:**

1. `FACTORY.md`: Abschnitte Pipeline-Übersicht, „Bedarfsgesteuert laden", Agent-Rollen, Guardrails, Self-Improvement Loop.
2. `guidelines/clean-code.md`: Abschnitt „Keine Fallbacks für vom Typsystem bereits ausgeschlossene Fälle" (E3).
3. `CLAUDE.md` und `docs/factory/PROJECT-CONTEXT.md` dieses Repos; Prüfung ihrer Vorlagen (E4).
4. Anpassung der Tests, die geänderten Wortlaut prüfen; Nachtrag Factory-ADR-047; CHANGELOG.

**Nicht inbegriffen:**

- Regeln ändern, abschwächen oder streichen. Es ändern sich nur Ort und Wortlaut.
- Kern-Kurzregeln 1–8, `tdd-principles.md`, `testing-standards.md`.
- Grenzwerte und Erkennungsregeln von `import-context-limit-check.sh` (E1; nur der Kommentar wird ergänzt).
- Wiederverwendungs-Stufe in `/implement` (#42), Deckel als CI-Required-Check (#119).
- `CLAUDE.md` und `PROJECT-CONTEXT.md` bestehender Konsumenten (gehören dem jeweiligen Projekt).
- Versionszeile in `FACTORY.md` (setzt der Release-PR).

## Akzeptanzkriterien

### A – Keine Regel geht verloren

- [ ] **AK1** – GIVEN der Stand vor und nach der Änderung
  WHEN man das Regel-Inventar in der Task-Datei liest
  THEN führt es jede Regel der gekürzten Abschnitte mit altem Ort, neuem Ort und Ergebnis (behalten, verdichtet,
  verschoben, Doppelung entfernt), und jeder neue Ort enthält die Regel tatsächlich.
- [ ] **AK2** – GIVEN eine Regel, die nur noch außerhalb des Dauerkontexts steht
  WHEN man `FACTORY.md` bzw. `PROJECT-CONTEXT.md` liest
  THEN nennt dort ein Verweis oder „Laden bei"-Trigger ihren Ort.

### B – FACTORY.md

- [ ] **AK3** – GIVEN `FACTORY.md` nach der Änderung
  WHEN man den Abschnitt Agent-Rollen liest
  THEN steht dort die Rollen-Tabelle mit unveränderten Klassen und ein Verweis auf Factory-ADR-071 und -072; die
  Klassen sind höchstens in je einem Halbsatz erklärt.
- [ ] **AK4** – GIVEN der Abschnitt Guardrails
  WHEN man ihn mit den Prinzipien 1–7 und den Kern-Kurzregeln 1–8 vergleicht
  THEN wiederholt er keine dieser Regeln. `scripts/install-hooks.sh`, der `commit-msg`-Hook und `scripts/install-yq.sh`
  bleiben als kurze Regel genannt, weil sie im geladenen Kontext stehen müssen (Tests zu nothra/tch-gastro-services#258
  und nothra/tch-gastro-services#262).
- [ ] **AK5** – GIVEN der bisherige Abschnitt „Self-Improvement Loop"
  WHEN man `FACTORY.md` liest
  THEN ist er entfernt, und Prinzip 6 trägt weiterhin die Pflicht zu `/codify`.
- [ ] **AK6** – GIVEN der Block „Bedarfsgesteuert laden"
  WHEN die ausgelieferte Suite läuft
  THEN hat weiterhin jede ausgelagerte Guideline und jede Lesson-Datei eine Zeile mit `**Laden bei:**`, und kein Skill
  und keine Situation ist aus einem Trigger verschwunden.

### C – clean-code.md

- [ ] **AK7** – GIVEN `clean-code.md`
  WHEN man den bisherigen TypeScript-Abschnitt sucht
  THEN stehen dort höchstens zwei Sätze mit der Regel (Fallback oder Guard weglassen, wenn der Typ `undefined`
  ausschließt; bei echter Unsicherheitsquelle behalten) und ein Verweis auf die Lesson.
- [ ] **AK8** – GIVEN `lessons/code-style.md` und `lessons/INDEX.md`
  WHEN man sie liest
  THEN steht der bisherige Volltext in der Lesson, `INDEX.md` hat eine Zeile dazu, und die Übersichtszeile in
  `FACTORY.md` nennt auch `/implement` (TypeScript) als Trigger.

### D – Projektdateien dieses Repos

- [ ] **AK9** – GIVEN `CLAUDE.md` und `PROJECT-CONTEXT.md`
  WHEN man die Regeln zu Referenzen (`#<nr>`), Herkunftsbegriffen und Ownership sucht
  THEN steht jede in genau einer der beiden Dateien ausformuliert; die andere verweist höchstens darauf.
- [ ] **AK10** – GIVEN `PROJECT-CONTEXT.md` → „Build, Test, Lint"
  WHEN man den Punkt zum Container-Lauf liest
  THEN nennt er noch `colima` und `FACTORY_FORCE_FULL_SUITE=1`; Details, die auch in `factory.config.yml` stehen, sind
  durch einen Verweis ersetzt.
- [ ] **AK11** – GIVEN `templates/CLAUDE.md` und `templates/docs/factory/PROJECT-CONTEXT.md`
  WHEN man die Task-Datei liest
  THEN steht dort je Vorlage das Prüfergebnis: angepasst oder bewusst behalten, mit Grund. Alle Platzhalter der
  Vorlagen bleiben erhalten.

### E – Messung und Dokumentation

- [ ] **AK12** – GIVEN der Stand nach der Änderung
  WHEN man `wc -c` je Datei misst
  THEN sind `FACTORY.md`, `clean-code.md`, `CLAUDE.md` und `PROJECT-CONTEXT.md` jeweils kleiner als vorher. Die Werte
  vorher/nachher stehen in der Task-Datei und im PR-Body, dazu die Ersparnis der Seite `factory`, die beim Konsumenten
  ankommt.
- [ ] **AK13** – GIVEN `import-context-limit-check.sh`
  WHEN man ihn liest und ausführt
  THEN sind beide Grenzen unverändert, der Kommentar begründet das (E1), und der Check ist grün.
- [ ] **AK14** – GIVEN Factory-ADR-047 und `CHANGELOG.md`
  WHEN man sie liest
  THEN trägt der ADR einen datierten Nachtrag zu E1 und E3, und unter `## Unreleased` steht ein Eintrag zu #145.
- [ ] **AK15** – GIVEN Tests, die geänderten Wortlaut prüfen
  WHEN man den Diff der Suiten liest
  THEN ist jeder betroffene Guard an den neuen Wortlaut oder Ort angepasst. Entfallen darf nur die Prüfung auf die
  Überschrift `## Self-Improvement Loop`; sie wird durch eine Prüfung auf Prinzip 6 (`/codify`) ersetzt.
- [ ] **AK16** – GIVEN der fertige Stand
  WHEN Lint, Factory-Suite, Projekt-Suite und `scripts/checks/pre-push.sh` laufen
  THEN sind alle grün.

## Fehlerszenarien

- [ ] **F1** Eine Regel hat außerhalb des gekürzten Abschnitts keinen kanonischen Ort → sie bleibt stehen oder wird
  zuerst dorthin verschoben, nie ersatzlos gelöscht.
- [ ] **F2** Ein Verweis zeigt nach der Kürzung ins Leere (Link, Abschnittsname wie „FACTORY.md → Guardrails") → vor dem
  PR per `git grep` prüfen; bestehende Abschnittsnamen außer „Self-Improvement Loop" bleiben unverändert.
- [ ] **F3** Ein Guard lässt sich nur grün bekommen, indem er weniger prüft → Stopp und Rückfrage an den Menschen.

## Offene Fragen

Keine. E5 gilt, wenn `/architecture` nicht abweicht.
