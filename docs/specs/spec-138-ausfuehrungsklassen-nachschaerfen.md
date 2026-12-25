# Spec: Ausführungsklassen nachschärfen – `/test` unabhängig, `/implement` in der Session

## Kontext

[Factory-ADR-071](../factory/adr/071-skills-in-isolierten-sub-agenten.md) (#134) kennt drei Ausführungsklassen:
**isoliert** (`/review`, `/security-review`), **delegiert** (`/implement`, `/bug-fix`, `/test`, `/refactor`) und
**in der Session** (`/requirements`, `/architecture`). Die Klasse „delegiert" behandelt Skills gleich, die vom
Sub-Agenten sehr unterschiedlich profitieren (#138):

- **`/test`:** Unabhängigkeit bringt fachlichen Nutzen. Wer nicht selbst implementiert hat, findet eher Lücken in den
  Tests. Heute arbeitet die Session ohne Sub-Agent still selbst weiter; ob die Tests unabhängig entstanden sind, ist
  hinterher nicht erkennbar. Die Lücke betrifft vor allem Stage 2, wo oft dieselbe Session implementiert und testet.
  In Stage 3 ist jeder Schritt ein eigener `claude`-Prozess ohne den Verlauf von `/implement`.
- **`/implement` und `/bug-fix`:** Der Sub-Agent kostet vor allem Übergabeverlust. Die Session sieht von der
  TDD-Arbeit nur eine Zusammenfassung, Rückfragen an den Menschen laufen über einen Umweg. Kontext-Hygiene leistet
  bereits die Empfehlung, `/implement` in einer neuen Session zu starten.
- **`/refactor`:** Der Sub-Agent hält den Kontext sauber; „delegiert" bleibt angemessen.

Offen ist außerdem, ob die drei Review-Perspektiven ihren Mehrpreis wert sind. Die Token-Kosten der
Sub-Agenten erfasst die Telemetrie getrennt vom Haupt-Agenten (Factory-ADR-049), eigene Agenten aber nur gesammelt. Welche Perspektive ein Finding geliefert hat, steht nicht verlässlich im Report,
deshalb lässt sich der Nutzen nicht auswerten.

## Scope

**Inbegriffen** (Entscheidungen Entwickler 2026-12-24):
- `/test`: Arbeit in einem Sub-Agenten ohne Implementierungsverlauf, mit Nachweis in der Task-Datei. Ohne Sub-Agent
  kein Abbruch, sondern Weiterarbeit mit sichtbarem Vermerk.
- `/implement` und `/bug-fix`: Klasse „in der Session".
- `/review`: der Report nennt je Finding die Perspektive(n), die es geliefert haben (Datengrundlage der Messung).
- Nachziehen von Factory-ADR-071 (Nachtrag oder Folge-ADR), `FACTORY.md` → „Agent-Rollen" und weiteren Texten, die den
  neuen Klassen widersprechen.
- Guard-Tests an den geänderten Texten; bestehende Guards aus #134, die das alte Verhalten festhalten, werden ersetzt.

**Nicht inbegriffen:**
- Unterschiedliche Modelle je Review-Perspektive. Bewusst zurückgestellt, bis Messdaten vorliegen; die Entscheidung
  wird im ADR festgehalten.
- Auswertung von Nutzen und Kosten der Isolation (Skript oder Bericht): Folge-Issue #140.
- Bash-Zugriff der Sub-Agenten begrenzen (#136) und Gate für den Isolations-Nachweis (#137).
- Änderungen am Verhalten von `/refactor`, `/security-review`, `/requirements` und `/architecture`.
- Änderung der von `run-pipeline.sh` ausgewerteten Abschnitts-Überschriften in den Reports.

## Akzeptanzkriterien

### `/test`

- [ ] AK1 – GIVEN ein implementierter Stand WHEN `/test <id>` läuft THEN erledigt ein eigener Sub-Agent mit der Persona
  `testing-agent.md` die Arbeit; er erhält Task-ID, Diff-Befehl und die Pfade von Spec, Task-Datei und
  `PROJECT-CONTEXT.md`, aber keinen Gesprächsverlauf der aufrufenden Session und keine Einschätzung zur
  Implementierung oder zu vorhandenen Testlücken.
- [ ] AK2 – GIVEN der Sub-Agent hat die Tests vervollständigt WHEN `/test` endet THEN trägt die Task-Datei einen
  Nachweis, dass die Tests in einem eigenen Sub-Agenten entstanden sind; sein Fehlen lässt sich maschinell feststellen.
- [ ] AK3 – GIVEN eine Umgebung, in der kein Sub-Agent gestartet werden kann WHEN `/test` läuft THEN arbeitet die
  Session die Aufgabe selbst ab (kein Abbruch, kein Interrupt), und an der Stelle des Nachweises steht, dass die Tests
  nicht unabhängig entstanden sind, mit Grund.
- [ ] AK4 – GIVEN der Sub-Agent hat eine Rückfrage WHEN der Mensch sie beantwortet hat THEN startet der Skill ihn mit
  Frage, Antwort und bisherigem Stand neu, weiterhin ohne Implementierungsverlauf; unter `FACTORY_STAGE=3` gilt
  unverändert der Interrupt.

### `/implement` und `/bug-fix`

- [ ] AK5 – GIVEN `implement.md` und `bug-fix.md` WHEN man sie liest THEN steht dort, dass der Agent der Session die
  Rolle der Persona `coding-agent.md` selbst einnimmt, und keine Delegation an einen Sub-Agenten mehr.
- [ ] AK6 – GIVEN `/implement` oder `/bug-fix` läuft unter `FACTORY_STAGE=3` WHEN ein Punkt nicht autonom auflösbar ist
  THEN gilt unverändert der Interrupt; die Klasse „in der Session" setzt keinen anwesenden Menschen voraus.

### `/review`

- [ ] AK7 – GIVEN ein fertiger Review-Report WHEN man ein Finding liest THEN nennt es in fester, maschinell
  auswertbarer Form die Perspektive(n), die es geliefert haben; bei zusammengelegten Dubletten alle.
- [ ] AK8 – GIVEN ein Report mit Perspektiven-Angabe WHEN `run-pipeline.sh` ihn auswertet THEN bleiben Finding-Zählung
  und Verdict gegenüber demselben Report ohne diese Angabe unverändert.

### Konsistenz und Absicherung

- [ ] AK9 – GIVEN Factory-ADR-071 (samt Nachtrag oder Folge-ADR), `FACTORY.md` → „Agent-Rollen", Skills und Personas
  WHEN man sie nebeneinanderlegt THEN ordnen sie jeden Skill derselben Klasse zu; der `@import`-Dauerkontext bleibt
  unter seiner Grenze.
- [ ] AK10 – GIVEN das ADR WHEN man es liest THEN begründet es, warum die Review-Perspektiven vorerst auf demselben
  Modell laufen, und verweist auf ein angelegtes Folge-Issue zur Auswertung, nach der neu entschieden wird.
- [ ] AK11 – GIVEN die ausgelieferte Self-Test-Suite WHEN `run-tests.sh` läuft THEN halten Guard-Tests AK1 bis AK9 an
  den Texten bzw. am Auswertungsverhalten fest, jeder mit Mutationsbeleg; kein Guard verlangt mehr die Delegation von
  `/implement` oder `/bug-fix`.

## Fehlerszenarien

- [ ] Der Test-Sub-Agent scheitert mitten in der Arbeit oder liefert nichts Verwertbares: Der Skill meldet das und
  gibt den Teilstand nicht als vollständig aus. Arbeitet die Session weiter, gilt der Vermerk aus AK3.
- [ ] Der Test-Sub-Agent findet einen Fehler im Produktionscode: Er ändert ihn nicht, sondern meldet ihn (bestehende
  Regel des Skills).
- [ ] Die Session war selbst an der Implementierung beteiligt und fasst sie im Prompt zusammen: ausdrücklich
  untersagt (AK1).
- [ ] Ein Finding lässt sich keiner Perspektive zuordnen, weil der aufrufende Agent es bei der Nachprüfung selbst
  gefunden hat: Der Report weist es als solches aus, statt es einer Perspektive zuzuschreiben.

## Offene Fragen

Entschieden in [Factory-ADR-072](../factory/adr/072-ausfuehrungsklasse-unabhaengig-fuer-test.md):

- [x] 1. Agent-Definition und Klasse für `/test`? Eigene Definition `factory-test`, neue Klasse „unabhängig" (E1, E2).
- [x] 2. Form von Nachweis und Perspektiven-Angabe? Abschnitt `## Testunabhängigkeit` in der Task-Datei (E4), Angabe
  `[logik]` o. ä. direkt nach der Checkbox (E5).
- [x] 3. Nachtrag oder Folge-ADR? Folge-ADR; Factory-ADR-071 verweist darauf.
