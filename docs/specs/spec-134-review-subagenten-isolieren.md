# Spec: Skills führen ihre Agenten-Rollen in echten Sub-Agenten aus

## Kontext

Sieben Skills beginnen mit „Spawne einen spezialisierten …-Agenten mit der Persona aus
`docs/factory/agents/…`" (`requirements`, `architecture`, `implement`, `bug-fix`, `test`, `refactor`,
`security-review`), `/review` mit „Spawne drei spezialisierte Review-Sub-Agenten sequenziell". In der Praxis
startet keiner davon einen Sub-Agenten: Der Agent der Session übernimmt die Rolle selbst, im eigenen Kontext.

Bei den beiden Review-Skills ist das ein fachlicher Fehler (#134):

- **`/review`:** Die drei Perspektiven (Logik, Code-Qualität, Architektur) laufen nacheinander in einem Kontext.
  Spätere Perspektiven kennen die Findings der früheren und bestätigen eher, als unabhängig zu prüfen
  (Anchoring). Die Persona `docs/factory/agents/review-agent.md` widerspricht dem Skill sogar direkt („ein
  Code-Reviewer, der drei Perspektiven einnimmt").
- **`/security-review`:** Der Prüfkatalog läuft im Kontext der Session. In Stage 2 ist das oft die Session, die
  vorher `/implement` gefahren hat. Der Reviewer prüft dann durch die Brille des Autors.
- Damit greifen auch die Persona-Trennung und die Tool-Einschränkung aus `FACTORY.md` → „Agent-Rollen" nicht.

Bei `implement`, `bug-fix`, `test` und `refactor` bringt ein echter Sub-Agent vor allem Kontext-Hygiene und
Persona-Treue. Bei den interaktiven Skills `requirements` und `architecture` ist ein Sub-Agent nicht möglich,
weil er dem Menschen keine Rückfragen stellen kann. Dort ist der Skill-Text schlicht falsch.

## Scope

**Inbegriffen:**
- `/review`: je Perspektive ein eigener, isolierter Sub-Agent; Zusammenführung durch den aufrufenden Agenten.
- `/security-review`: Prüfung in einem eigenen, isolierten Sub-Agenten.
- Fail-closed-Verhalten und Isolations-Nachweis im Report – **nur** für `/review` und `/security-review`
  (Entscheidung Entwickler 2026-12-19).
- `/implement`, `/bug-fix`, `/test`, `/refactor`: Arbeit in einem Sub-Agenten mit der jeweiligen Persona, ohne
  Abbruch und ohne Nachweispflicht, wenn das nicht geht (Entscheidung Entwickler 2026-12-19).
- `/requirements`, `/architecture`: kein Sub-Agent; der Skill-Text sagt ehrlich, dass der Agent der Session die
  Rolle selbst einnimmt (Entscheidung Entwickler 2026-12-19).
- Angleichung der Personas (`review-agent.md`) und der Tabelle „Agent-Rollen" in `FACTORY.md` an das neue
  Modell, soweit sie ihm widersprechen.
- Guard-Tests, die die Anforderungen an die Skill- und Persona-Texte festhalten, mit Mutationsbeleg.

**Nicht inbegriffen:**
- Skills ohne Agenten-Rolle (`codify`, `pr-shepherd`, `pipeline`, `post-merge-verify`, `daily-metrics`,
  `release-notes`, `setup-project`, `configure-factory`).
- Neue Review-Perspektiven oder ein geänderter Prüfkatalog.
- Änderung der verbindlichen Abschnitts-Überschriften in `tasks/review-<id>.md` und
  `tasks/security-review-<id>.md`, die `run-pipeline.sh` auswertet (Pipeline Summary, Verdict).
- Eine Auswertung des Isolations-Nachweises durch `run-pipeline.sh` (Offene Frage 2).

## Akzeptanzkriterien

### `/review`

- [ ] AK1 – GIVEN ein Branch mit Diff gegen `origin/main` WHEN `/review <id>` läuft THEN prüft jede der drei
  Perspektiven (Logik & Korrektheit, Code-Qualität, Architektur & Konsistenz) in einem **eigenen** Sub-Agenten,
  der als Eingabe nur die eigene Perspektive der Persona, den Diff, die Spec, die Task-Datei und
  `PROJECT-CONTEXT.md` erhält – keine Findings oder Bewertungen einer anderen Perspektive und keinen
  Gesprächsverlauf der aufrufenden Session.
- [ ] AK2 – GIVEN die drei Perspektiven haben ihre Findings geliefert WHEN der aufrufende Agent den Report
  schreibt THEN führt er sie in `tasks/review-<id>.md` zusammen (Dubletten zusammengelegt, jede Fundstelle einmal,
  Priorität je Finding begründet) – im bestehenden, von `run-pipeline.sh` ausgewerteten Format.
- [ ] AK3 – GIVEN ein fertiger Review-Report WHEN man ihn liest THEN trägt er je Perspektive einen
  Isolations-Nachweis (welche Perspektive, in eigenem Sub-Agenten gelaufen), dessen Fehlen sich maschinell
  feststellen lässt.
- [ ] AK4 – GIVEN eine Umgebung, in der kein Sub-Agent gestartet werden kann WHEN `/review` läuft THEN bricht der
  Skill ab, ohne einen Review-Report mit Empfehlung zu schreiben: unter `FACTORY_STAGE=3` über
  `scripts/raise-interrupt.sh` mit Grund und Aktion des Menschen, interaktiv mit klarer Meldung.
- [ ] AK5 – GIVEN `docs/factory/agents/review-agent.md` WHEN man sie liest THEN beschreibt sie drei getrennt
  einsetzbare Perspektiven, nicht mehr einen Reviewer, der alle drei einnimmt, und widerspricht `review.md` nicht.

### `/security-review`

- [ ] AK6 – GIVEN ein Branch mit Diff WHEN `/security-review <id>` läuft THEN prüft ein eigener Sub-Agent mit der
  Persona `security-agent.md`, der nur Diff, Task-Datei, Spec und `PROJECT-CONTEXT.md` erhält und keinen
  Gesprächsverlauf der aufrufenden Session.
- [ ] AK7 – GIVEN ein fertiger Security-Report WHEN man ihn liest THEN trägt er einen maschinell prüfbaren
  Isolations-Nachweis wie in AK3.
- [ ] AK8 – GIVEN eine Umgebung ohne Sub-Agenten WHEN `/security-review` läuft THEN bricht er wie in AK4 ab,
  ohne einen Report mit Verdict zu schreiben.

### `/implement`, `/bug-fix`, `/test`, `/refactor`

- [ ] AK9 – GIVEN einer dieser vier Skills WHEN er läuft THEN delegiert er die Arbeit an einen Sub-Agenten mit
  der im Skill genannten Persona, und der Skill-Text beschreibt das so, dass Skill und tatsächliches Verhalten
  übereinstimmen.
- [ ] AK10 – GIVEN eine Umgebung ohne Sub-Agenten WHEN einer dieser vier Skills läuft THEN arbeitet der Agent der
  Session die Aufgabe selbst ab (kein Abbruch, kein Nachweis gefordert).

### `/requirements`, `/architecture`

- [ ] AK11 – GIVEN `requirements.md` und `architecture.md` WHEN man sie liest THEN steht dort kein „Spawne …"
  mehr, sondern dass der Agent der Session die Rolle der Persona selbst einnimmt, weil der Schritt den Dialog mit
  dem Menschen braucht.

### Konsistenz und Absicherung

- [ ] AK12 – GIVEN `FACTORY.md` → „Agent-Rollen" WHEN man sie neben die Skills legt THEN widerspricht sie dem
  neuen Modell nicht (welche Rollen als Sub-Agent laufen, welche in der Session). Der `@import`-Dauerkontext bleibt
  unter seiner Grenze.
- [ ] AK13 – GIVEN die ausgelieferte Self-Test-Suite WHEN `run-tests.sh` läuft THEN prüfen Guard-Tests AK1, AK3,
  AK4, AK5, AK6, AK7, AK8, AK9 und AK11 an den Skill- und Persona-Texten. Jeder Guard ist mit einem Mutationsbeleg
  versehen (entfernte Anforderung → Test rot).
- [ ] AK14 – GIVEN ein Lauf über `run-pipeline.sh` (Stage 3) WHEN `/review` und `/security-review` mit
  Sub-Agenten laufen THEN reicht das Turn-Budget je Skill für die zusätzlichen Sub-Agenten-Aufrufe; ein
  Budget-Engpass wird nicht stillschweigend durch einen nicht isolierten Review ersetzt.

## Fehlerszenarien

- [ ] Ein Perspektiven-Sub-Agent scheitert oder liefert nichts: kein Report mit APPROVED. Der Skill bricht wie
  in AK4 ab; ein Report aus nur zwei Perspektiven wird nicht als vollständig ausgegeben.
- [ ] Der Sub-Agent liefert Findings in einem Format, das nicht zum Report-Schema passt: Der aufrufende Agent
  übersetzt es beim Zusammenführen; die verbindlichen Überschriften bleiben unverändert.
- [ ] Sub-Agent will Dateien ändern: Review- und Security-Sub-Agenten schreiben keine Produktions- oder
  Testdateien; nur der aufrufende Agent schreibt den Report.
- [ ] Das Turn-Budget läuft im Stage-3-Lauf aus, bevor alle Perspektiven fertig sind: Der Lauf endet ohne
  APPROVED-Report (bestehende Pipeline-Fehlerbehandlung), nicht mit einem Teil-Review.

## Offene Fragen

- [ ] 1. **ADR-Trigger?** Ändert die Factory damit ihr Modell, wie Skills Agenten ausführen? Dann gehört das
  Modell (welche Skills isoliert, parallel oder nacheinander, Form des Nachweises) in ein ADR → `/architecture`
  vor `/implement`.
- [ ] 2. Soll `run-pipeline.sh` den Isolations-Nachweis später selbst prüfen (Gate)? In dieser Task nur
  „maschinell feststellbar" (AK3/AK7), die Prüfung selbst ist ein möglicher Folge-Schritt.
- [ ] 3. Laufen die drei Review-Perspektiven parallel oder nacheinander? Fachlich ist beides zulässig, solange
  AK1 gilt; die Entscheidung trifft `/architecture`.
