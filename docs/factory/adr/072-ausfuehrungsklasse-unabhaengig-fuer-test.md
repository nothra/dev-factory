# ADR 072: `/test` wird eigene Ausführungsklasse „unabhängig", `/implement` und `/bug-fix` laufen in der Session

## Status

Accepted (2026-12-24, Spec #138). Ändert die Zuordnung in Factory-ADR-071 D1 für `test`, `implement` und `bug-fix` und
ergänzt dort D2 und D4. Alle übrigen Entscheidungen aus Factory-ADR-071 gelten weiter, insbesondere fail-closed für
„isoliert" (D5).

## Kontext

[Factory-ADR-071](071-skills-in-isolierten-sub-agenten.md) D1 fasst `implement`, `bug-fix`, `test` und `refactor` in
der Klasse „delegiert" zusammen. Die Nachbetrachtung (#138) zeigt drei verschiedene Bedürfnisse:

- `/test` gewinnt fachlich durch Unabhängigkeit, garantiert und dokumentiert sie aber nicht.
- `/implement` und `/bug-fix` verlieren durch die Übergabe: die Session sieht nur eine Zusammenfassung, Rückfragen
  laufen über einen Umweg.
- `/refactor` braucht nur einen sauberen Kontext.

Randbedingungen:

- **„Isoliert" passt nicht auf `/test`.** Die Klasse schließt `Edit` und `Write` aus und bricht ohne Sub-Agent ab.
  `/test` muss Dateien schreiben und liefert kein Freigabe-Urteil, das ein Abbruch schützen müsste.
- **Stage 3.** Jeder Skill ist ein eigener `claude`-Prozess; `/test` kennt den Verlauf von `/implement` dort ohnehin
  nicht. `run_skill()` hängt aber die ganze Task-Datei an den Prompt des aufrufenden Agenten.
- **Turn-Budget.** Turns eines Sub-Agenten zählen nicht gegen `--max-turns` des Aufrufers (Beleg in Task #134, AK14).
  Eine Delegation von `/implement` umgeht damit das nach AK-Zahl gestaffelte Budget aus Factory-ADR-065.
- **Report-Auswertung.** `count_section_items` zählt jede Zeile, die mit `- [` beginnt; `report_verdict` liest nur den
  Anker `## Empfehlung`.

## Entscheidung

**E1 · Vier Ausführungsklassen.** Die Tabelle ersetzt die Zuordnung aus Factory-ADR-071 D1:

| Klasse | Skills | Ausführung | Ohne Sub-Agent |
|--------|--------|------------|----------------|
| **isoliert** | `review`, `security-review` | eigene Agent-Definitionen ohne `Edit`/`Write`, ohne Sitzungsverlauf | Abbruch |
| **unabhängig** | `test` | eigene Agent-Definition mit Schreibwerkzeugen, ohne Sitzungsverlauf | die Session arbeitet weiter und vermerkt es |
| **delegiert** | `refactor` | Standard-Sub-Agent mit der Persona | die Session arbeitet weiter |
| **in der Session** | `requirements`, `architecture`, `implement`, `bug-fix` | der Agent der Session nimmt die Rolle ein | – |

„In der Session" heißt: der aufrufende Agent arbeitet selbst. Bei `requirements` und `architecture` ist der Grund der
Dialog mit dem Menschen, bei `implement` und `bug-fix` die ungebrochene Sicht auf die TDD-Arbeit. Die Klasse setzt
keinen anwesenden Menschen voraus; unter `FACTORY_STAGE=3` gelten die Interrupt-Regeln der Skills unverändert.

**E2 · Agent-Definition `factory-test`.** Neue Datei `.claude/agents/factory-test.md`:

- **Tools:** `Read, Grep, Glob, Bash, Edit, Write`; kein Agent-Werkzeug. Dass der Agent keinen Produktionscode ändert,
  begrenzt allein die Anweisung; das Frontmatter kennt keine Pfadgrenze.
- **Inhalt:** schlanker Rahmen wie bei den übrigen `factory-*`-Definitionen: Rolle, Eingaben, Rückgabe. Die Regeln
  stehen in `testing-agent.md`, die Arbeitsschritte in `.claude/commands/test.md` ab „Kontext laden".
- **Ohne `model:`**, damit das Tier aus `factory.defaults.yml` weiter gilt.
- Das Präfix `factory-` deckt die Datei in `OWNERSHIP.md` und damit in der Auslieferung bereits ab. Es markiert
  **nur die Auslieferung**, keine Rechte: `factory-test` schreibt, die isolierten Agenten nicht. Die harte
  `Bash`-Grenze aus #136 macht sich deshalb an der Liste der isolierten Agenten fest (`factory-review-*`,
  `factory-security`), nicht am Präfix.

**E3 · Eingangskanäle des Test-Agenten.** Je Kanal entschieden (Lesson „Isolation eines Prüfers: alle Eingangskanäle
auf einmal aufzählen"):

| Kanal | Entscheidung |
|-------|--------------|
| Gesprächsverlauf der Session | nein; der Agent startet nie als Fork der Session |
| Einschätzung der Session (Prompt) | nein, auch nicht zusammengefasst: weder zur Implementierung noch zu Testlücken |
| Task-ID, Pfade von Spec, Task-Datei, `PROJECT-CONTEXT.md` | ja |
| Diff | ja, mit dem Diff-Befehl aus Factory-ADR-071 D3 |
| Task-Datei samt Notizen und `## Review-Findings` | ja, über den Pfad |
| `tasks/review-<id>.md` | nicht Teil der Eingaben, Lesen aber nicht untersagt |
| Beigaben des Harness (`CLAUDE.md` samt Imports, Git-Status beim Start) | ja, nicht abschaltbar; enthalten keinen Gesprächsverlauf |
| Rückfrage und Antwort des Menschen beim Neustart | ja, wörtlich, dazu Git-Stand und letzte Rückgabe |

Der Unterschied zu „isoliert" ist gewollt: Dort soll kein früheres Urteil ein neues Urteil färben. Hier soll nicht
derselbe Kopf Code und Tests verantworten; ein Review-Fund „Fehlerfall X ungetestet" ist nützliche Eingabe.

**E4 · Nachweis in der Task-Datei.** Nach der Rückgabe trägt der aufrufende Agent im Abschnitt `## Testunabhängigkeit`
eine Zeile je `/test`-Lauf ein und legt den Abschnitt an, falls er fehlt:

```markdown
## Testunabhängigkeit
- Tests: Sub-Agent factory-test
- Tests: nicht unabhängig – <Grund>
```

Genau eine der beiden Formen je Lauf. Prüfbar mit
`grep -cE '^- Tests: (Sub-Agent factory-test$|nicht unabhängig – [^<].*)'`; 0 Treffer heißt: Nachweis fehlt. Die
unverändert kopierte Vorlagenzeile mit `<Grund>` zählt nicht. Die Zeilen
sind keine Checkboxen und berühren das Merge-Gate `task-checkboxes` nicht. Frühere Zeilen bleiben stehen, weil Tests
aus mehreren Läufen nebeneinander im Branch liegen. Scheitert der Sub-Agent mittendrin und arbeitet die Session weiter,
gilt die zweite Form. Wie in Factory-ADR-071 D4 ist der Nachweis eine Erklärung, kein Beleg aus dem Harness.

Nachweis und Status-Haken `Tests vollständig` setzt der aufrufende Agent nach seiner Prüfung und committet sie über
`factory-commit.sh`; der Sub-Agent committet nur seine Tests. Den Haken setzt der aufrufende Agent nur bei grünen Tests ohne gemeldeten
Fehler im Produktionscode, offene Rückfrage oder Interrupt, mit erreichter Coverage-Schwelle und als abgeschlossen
gemeldeter Aufgabe. Fehler im Produktionscode, Rückfragen und Funde außerhalb
des Task-Scopes meldet der Sub-Agent nur zurück; vorlegen, ablegen und unter `FACTORY_STAGE=3` den Interrupt auslösen
tut der aufrufende Agent.

**E5 · Perspektive je Finding im Review-Report.** Jede Finding-Zeile trägt direkt nach der Checkbox ihre Quelle:

```markdown
- [ ] [logik] `Datei:Zeile` – Beschreibung – Begründung
- [ ] [logik, architektur] `Datei:Zeile` – Beschreibung – Begründung
- [ ] [koordinator] `Datei:Zeile` – Beschreibung – Begründung
```

Erlaubt sind `logik`, `qualitaet`, `architektur` (Namen aus `## Isolation`) und `koordinator` für einen Fund, den der
aufrufende Agent erst beim Nachprüfen gemacht hat. `koordinator` steht nie zusammen mit einer Perspektive; mehrere
Perspektiven stehen in der Reihenfolge `logik`, `qualitaet`, `architektur` ohne Wiederholung, damit #140 jede
Kombination in genau einer Schreibweise zählt. Die Angabe
gilt für alle drei Finding-Abschnitte. Weil die Zeile weiter mit `- [` beginnt, bleiben Zählung und Verdict
unverändert; `run-pipeline.sh` wird nicht angefasst. Die Sub-Agenten liefern die Angabe nicht selbst, der aufrufende
Agent kennt die Herkunft.

**E6 · Gleiche Modelle für alle Review-Perspektiven, vorerst.** Alle drei erben das Modell des Laufs, das
`run-pipeline.sh` nach Diff-Größe wählt (Factory-ADR-038). Ein festes `model:` in einer Definition umginge diese Wahl
und den Override `CLAUDE_MODEL`. Dem stehen mögliche gemeinsame blinde Flecken gegenüber, deren Größe unbekannt ist:
Seit #134 liegt noch keine Telemetrie eines vollständigen Pipeline-Laufs vor. Neu entschieden wird nach der Auswertung
in #140, für die E5 die Datengrundlage schafft.

Grenze der Kostendaten: Laut Doku weist die Telemetrie selbst definierte Agenten nur als `custom` aus; die Klarnamen
gibt es erst mit `OTEL_LOG_TOOL_DETAILS=1`. Bis dahin sind die Kosten aller Perspektiven zusammen messbar, nicht je
Perspektive. Die Variable erweitert den Umfang der exportierten Daten und berührt damit die Zusage „personenfrei" aus
Factory-ADR-049; ob sie gesetzt wird, entscheidet #140.

## Alternativen

### Option A: `/test` in die Klasse „isoliert" aufnehmen

Vorteile: keine neue Klasse.
Nachteile: „isoliert" verlöre seine zwei prägenden Eigenschaften (keine Schreibwerkzeuge, fail-closed) oder bekäme
Ausnahmen; die Guards aus #134 müssten aufgeweicht werden.

### Option B: `/test` bleibt „delegiert", nur mit Nachweis

Vorteile: keine neue Datei; ein Standard-Sub-Agent startet ebenfalls ohne Sitzungsverlauf.
Nachteile: Die Klasse „delegiert" hätte zwei Regelsätze. Im Nachweis stünde ein unspezifischer Agent-Name, die
Eingaben-Regeln stünden nur im Prompt des Aufrufers.

### Option C: Eigene Klasse „unabhängig" mit eigener Definition (gewählt)

Vorteile: Jede Klasse hat genau einen Regelsatz; der Nachweis nennt eine benannte Rolle, die Eingaben-Regeln stehen in
der Definition.
Nachteile: vierte Klasse, eine weitere ausgelieferte Datei.

### Option D: Perspektiven-Angabe am Zeilenende (`… (logik)`)

Vorteile: Reports aus #134 nutzen diese Form schon ungeregelt.
Nachteile: kollidiert mit `(out of scope)` und Klammern im Fließtext; bei umbrochenen Findings steht sie nicht auf der
Checkbox-Zeile und ist mit zeilenweisen Werkzeugen nicht auswertbar.

### Option E: Nachtrag in Factory-ADR-071 statt eigenem ADR

Vorteile: ein Dokument.
Nachteile: D1 würde überschrieben, obwohl die Entscheidung eine Woche galt und umgesetzt war. Abweichungen von einem
bestehenden ADR verlangen ein neues (`architect-agent.md`).

## Begründung

C hält die Klassen trennscharf: „isoliert" schützt ein Urteil, „unabhängig" trennt Autor und Tester, „delegiert" spart
Kontext, „in der Session" behält die Sicht. Der Verzicht auf fail-closed bei `/test` ist vertretbar, weil die Tests
danach weiter durch CI und menschliche Prüfung laufen und der Vermerk die fehlende Unabhängigkeit sichtbar macht.
`/implement` in der Session stellt außerdem die Wirkung des Turn-Budgets aus Factory-ADR-065 wieder her.

## Konsequenzen

- `/implement` und `/bug-fix` verbrauchen ihr Turn-Budget wieder selbst. Die Stufen aus Factory-ADR-065 wurden vor
  Factory-ADR-071 für genau diesen Fall kalibriert und bleiben unverändert.
- Der Kontext der Session wächst bei `/implement`. Dagegen hilft die bestehende Empfehlung einer neuen Session.
- `/test` in Stage 2 ist unabhängig, auch wenn dieselbe Session implementiert hat.
- `--max-turns` begrenzt bei `/test` unter Stage 3 nur noch den Koordinator, nicht die Turns von `factory-test` –
  dasselbe Argument, das gegen die Delegation von `/implement` spricht. Hingenommen, weil `/test` eng umrissen ist;
  zeigt die Telemetrie (#140) ausufernde Läufe, wird das Budget neu bewertet.
- Konsumenten erhalten `factory-test.md` mit dem nächsten Update. Fehlt die Definition, läuft `/test` mit Vermerk weiter.
- Factory-ADR-071 bekommt am Status und an D1 einen Verweis auf dieses ADR; der Text der Entscheidung bleibt stehen.
- Reports vor diesem ADR tragen keine geregelte Perspektiven-Angabe; #140 wertet nur neuere aus.

## Implementierungs-Hinweise

- **Patch-Workflow:** `.claude/agents/factory-test.md` (neu) und `.claude/commands/{test,implement,bug-fix,review}.md`
  als `tasks/patch-138.diff`, mit `git apply --check` geprüft, vom Menschen angewendet. Rest direkt.
- **`implement.md`, `bug-fix.md`:** den Delegations-Absatz durch „Nimm die Rolle der Persona aus
  `docs/factory/agents/coding-agent.md` selbst ein" ersetzen, mit Verweis auf dieses ADR.
- **`test.md`:** im Einleitungsabsatz den Platzhalter für die Task-ID nur umschreiben, nie wörtlich erklären
  (`run_skill()` ersetzt ihn vorab). Der Sub-Agent arbeitet den Skill ab „Kontext laden" ab; Nachweis, Status-Haken und
  Start des Sub-Agenten müssen klar an den aufrufenden Agenten adressiert sein, sonst startet er sich selbst.
- **`review.md`:** Report-Vorlage und „Zusammenführen" um E5 ergänzen.
- **Doku:** `FACTORY.md` → „Agent-Rollen" (Klassentext und Tabelle, Dauerkontext-Deckel beachten), Beschreibung der
  Zeile `.claude/agents/factory-*.md` in `OWNERSHIP.md`, `testing-agent.md`, `CHANGELOG.md`. Weitere Stellen per
  `grep -rnE 'delegiert|Delegiere|Ausführungsklasse'` suchen, nicht nach dieser Liste.
- **Guards:** Gruppe `factory-lock-134-tests.sh` anpassen: `DELEGATED_134` enthält nur noch `refactor`, die Referenz des
  Gleichlauf-Vergleichs (heute `implement.md`) entfällt, `ROLE_CLASSES_134` und `IN_SESSION_134` folgen E1. Der Guard
  „Dialog mit dem Menschen" gilt nur für `requirements` und `architecture`. AK8 als Verhaltenstest: derselbe
  Fixture-Report mit und ohne Angabe liefert gleiche Zählung und gleiches Verdict. Je Guard ein Mutationsbeleg.
- **Status:** dieses ADR und seine Zeile in `adr/README.md` beim Umsetzen auf `Accepted` setzen.
