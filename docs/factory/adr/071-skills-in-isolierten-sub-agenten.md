# ADR 071: Skills führen ihre Agenten-Rollen in isolierten Sub-Agenten aus

## Status

Accepted (2026-12-19, Spec #134; Turn-Budget mit Stage-3-Lauf belegt, AK14). Ergänzt die Tabelle „Agent-Rollen" in `FACTORY.md` und Factory-ADR-004
(Interrupt statt Rückfrage); die Report-Formate, die `run-pipeline.sh` und `scripts/lib/report-verdict.sh` auswerten,
bleiben unverändert.

> **Teilweise geändert durch [Factory-ADR-072](072-ausfuehrungsklasse-unabhaengig-fuer-test.md) (2026-12-24, #138):**
> neue Zuordnung von `test`, `implement` und `bug-fix` (D1), Agent-Definition `factory-test` (zu D2), Perspektive je
> Finding (zu D4). Gilt mit dessen Status `Accepted`.

## Kontext

Sieben Skills beginnen mit „Spawne einen spezialisierten …-Agenten", `/review` mit „Spawne drei spezialisierte
Review-Sub-Agenten sequenziell". Kein Skill startet tatsächlich einen Sub-Agenten; der Agent der Session übernimmt
die Rolle im eigenen Kontext. Die Persona `review-agent.md` beschreibt sogar ausdrücklich einen Reviewer, der alle
drei Perspektiven einnimmt.

Für `/review` und `/security-review` kostet das den Zweck des Schritts: Spätere Perspektiven sehen die Findings der
früheren (Anchoring), und in Stage 2 prüft oft dieselbe Session, die vorher implementiert hat. Die Regel aus
`FACTORY.md` „Jeder Agent bekommt nur die Tools, die er braucht" (so bis zu diesem ADR) war ohne eigenen Agenten
nicht umsetzbar.

Randbedingungen:

- **Interaktive Skills.** Ein Sub-Agent kann dem Menschen keine Rückfrage stellen. `/requirements` und
  `/architecture` brauchen aber genau diesen Dialog (Phase 1, immer interaktiv).
- **Stage 3.** `run-pipeline.sh` ruft jeden Skill als `claude --print … --max-turns <n>` auf. `review` und
  `security-review` haben je `max_turns: 30` (`factory.defaults.yml`), validiert an nothra/tch-gastro-services#241.
- **Agent-Definitionen sind Harness-Dateien.** Claude Code lädt Projekt-Sub-Agenten aus `.claude/agents/*.md`;
  das Frontmatter legt Name, Beschreibung und erlaubte Tools fest. `.claude/**` ist für Agenten per
  `Edit(.claude/**)` gesperrt; Änderungen laufen über den Patch-Workflow (Lesson „`.claude/**`-Änderungen erfordern
  Patch-Workflow").
- **Auslieferung.** Was die Factory ausliefert, steht als Seite `factory` in `OWNERSHIP.md`; `factory-sync.sh`
  arbeitet allein über das Manifest, ohne fest verdrahtete Pfadlisten.

## Entscheidung

**D1 · Drei Ausführungsklassen.** Jeder Skill mit Persona gehört genau einer Klasse an:

| Klasse | Skills | Ausführung | Ohne Sub-Agent |
|--------|--------|------------|----------------|
| **isoliert** | `review`, `security-review` | eigene Sub-Agenten, ohne Sitzungsverlauf | Abbruch (D5) |
| **delegiert** | `implement`, `bug-fix`, `test`, `refactor` | ein Sub-Agent mit der Persona | die Session arbeitet selbst weiter |
| **in der Session** | `requirements`, `architecture` | der Agent der Session nimmt die Rolle ein | – |

> Zuordnung abgelöst durch [Factory-ADR-072](072-ausfuehrungsklasse-unabhaengig-fuer-test.md) E1: `implement` und
> `bug-fix` in der Session, `test` in der neuen Klasse „unabhängig", nur `refactor` bleibt „delegiert".

Der Skill-Text sagt in jeder Klasse genau, was passiert: „Starte" bzw. „Delegiere" in den Klassen „isoliert" und
„delegiert", „Nimm die Rolle … selbst ein" in der Klasse „in der Session". „Spawne …" steht in keinem Skill mehr.

**D2 · Eigene Agent-Definitionen für die Klasse „isoliert".** Die Factory liefert unter `.claude/agents/` vier
Definitionen aus:

| Datei | Rolle | Persona-Quelle |
|-------|-------|----------------|
| `factory-review-logik.md` | Perspektive 1: Logik & Korrektheit | `review-agent.md`, Abschnitt Perspektive 1 |
| `factory-review-qualitaet.md` | Perspektive 2: Code-Qualität | `review-agent.md`, Abschnitt Perspektive 2 |
| `factory-review-architektur.md` | Perspektive 3: Architektur & Konsistenz | `review-agent.md`, Abschnitt Perspektive 3 |
| `factory-security.md` | Security-Prüfung | `security-agent.md` |

> Ergänzt durch [Factory-ADR-072](072-ausfuehrungsklasse-unabhaengig-fuer-test.md) E2: eine fünfte Definition,
> `factory-test.md`, mit Schreibwerkzeugen für die Klasse „unabhängig".

- **Erlaubte Tools** im Frontmatter: lesende Werkzeuge und `Bash` (für `git diff` und lokale Testläufe); kein
  `Edit`, kein `Write`, kein Agent-Tool. `Edit`, `Write` und das Starten weiterer Agenten sperrt so der Harness;
  `Bash` begrenzt allein die Anweisung, nur lesend zu arbeiten. Was ein Agent über `Bash` dennoch ausführen könnte,
  begrenzen nur die Allow-Liste und die Hooks in `.claude/settings.json` – und die geben etwa `bash scripts/*`,
  `gh pr merge`, `gh pr ready`, `gh pr update-branch` und `gh run rerun` ohne Rückfrage frei.
  Diese Restlücke steht unter Konsequenzen.
- **Inhalt** ist ein schlanker Rahmen: Rolle, Eingaben, Rückgabe-Format und der Verweis auf den Persona-Abschnitt.
  Die Prüffragen stehen weiter nur in `docs/factory/agents/` (eine Quelle, kein Drift). Eine Review-Perspektive liest
  die ganze `review-agent.md`, prüft aber nur nach ihrem Abschnitt; das ist bewusst so, denn die übrigen Abschnitte
  enthalten Prüffragen, keine Findings, und bringen kein Anchoring. Ausnahme: `factory-security`
  arbeitet den Prüfkatalog aus `.claude/commands/security-review.md` ab, weil er dort schon vor diesem ADR stand.
- **Präfix `factory-`** hält die Namen von Agent-Definitionen eines Konsumenten getrennt.
- **Ownership:** neue Zeile `factory | .claude/agents/factory-*.md` in `OWNERSHIP.md`; damit sind die Dateien im
  Release-Manifest und kommen per `factory-sync.sh` zum Konsumenten.

Die Klasse „delegiert" nutzt den Standard-Sub-Agenten mit der Persona im Prompt. Diese Skills schreiben Code und
brauchen den vollen Werkzeugsatz; eine eigene Definition brächte keine Grenze, die es heute nicht gibt (YAGNI).

**D3 · Perspektiven parallel.** `/review` startet die drei Perspektiven in **einer** Nachricht. Sie hängen nicht
voneinander ab, keine sieht das Ergebnis einer anderen (Spec AK1), und der Lauf ist so schneller. Jede bekommt als
Eingabe nur: Task-ID, den Befehl für den Diff, Pfade von Spec, Task-Datei und `PROJECT-CONTEXT.md`. Findings oder
Einschätzungen der Session gibt der Skill nicht mit. Den Report der Vorrunde (`tasks/review-<id>.md` bzw.
`tasks/security-<id>.md`), der in einer Rework-Runde im Repo liegt, lesen die Sub-Agenten nicht: er enthielte die
Findings aller Perspektiven und brächte das Anchoring zurück. Aus demselben Grund lesen die Sub-Agenten den Abschnitt
`## Review-Findings` der Task-Datei nicht, in dem Rework-Runden die Findings der Vorrunde zusammenfassen. Weil
committete Reports und die Task-Datei sonst auch im Diff stünden, schließt der Diff-Befehl beide aus (die Task-Datei
kommt als Pfad mit):
`git diff origin/main...HEAD -- . ':(exclude)tasks/review-*.md' ':(exclude)tasks/security-*.md' ':(exclude)tasks/task-*.md'`. Testläufe führen sie nur in einem eigenen Verzeichnis aus, weil die drei Perspektiven
gleichzeitig im selben Arbeitsbaum laufen (Lesson „Review-Sub-Agenten bekommen eigene Arbeitsverzeichnisse").
Gibt die Allow-Liste `mktemp` nicht frei (so unter Stage 3, `claude --print`), entfallen eigene Testläufe der
Perspektiven; sie prüfen dann lesend und nennen eine nicht ausgeführte Prüfung als solche. Der Koordinator prüft
Kritisch-/Wichtig-Behauptungen nach der Rückgabe selbst nach (D4).

**D4 · Zusammenführung und Nachweis im Report.** Der aufrufende Agent führt die Rückgaben zusammen (Dubletten
zusammengelegt, Priorität je Finding begründet) und schreibt allein den Report. Vor dem Start bildet er sich keine
eigene Einschätzung (kein Anchoring); **nach** der Rückgabe prüft er jede Kritisch-/Wichtig-Behauptung über Shell- oder
Sprachverhalten mit einem eigenen Repro nach und fährt im Security-Review die Gegenprobe für die Angriffsfläche der
Task selbst. Gestrichen wird nur ein Fund, den der Repro widerlegt; lässt er sich nicht nachprüfen (unter Stage 3 oft
mangels freigegebener Befehle), bleibt er in seiner Stufe mit dem Vermerk „nicht nachgeprüft“ – sonst kippte ein
fehlender Repro das Ergebnis auf APPROVED bzw. PASSED (Lesson „Review-Sub-Agent kann eine falsche Bash-/Shell-Verhaltensbehauptung als ‚empirisch geprüft'
ausgeben"). Direkt unter der Titelzeile steht ein
fester Abschnitt:

```markdown
## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur
```

Der Security-Report trägt denselben Abschnitt mit einer Zeile `- Perspektive security: Sub-Agent factory-security`.
Die Zeilen sind maschinell prüfbar (`grep -c '^- Perspektive [a-z]*: Sub-Agent factory-'`). Der Abschnitt liegt
**vor** `## Kritische Findings` und damit außerhalb der Bereiche, die `count_section_items` und `report_verdict`
auswerten; deren Überschriften bleiben unverändert.

Der Nachweis ist eine Erklärung des aufrufenden Agenten, kein Beleg aus dem Harness. Eine harte Prüfung (Gate in
`run-pipeline.sh`, Abgleich mit Telemetrie-Daten zu tatsächlichen Sub-Agent-Aufrufen) ist Folgearbeit (#137) und nicht Teil
dieses ADR.

**D5 · Fail-closed für die Klasse „isoliert".** Kann der Skill einen Sub-Agenten nicht starten oder liefert einer
nichts Verwertbares, schreibt er **keinen** Report mit Empfehlung/Ergebnis und auch keinen Teil-Review:

- unter `FACTORY_STAGE=3`: `bash scripts/raise-interrupt.sh <id> SUBAGENT_UNAVAILABLE "<Grund>" "<Aktion des
  Menschen>"`; die Pipeline stoppt nach Factory-ADR-004,
- interaktiv: klare Meldung an den Menschen, welcher Sub-Agent fehlte.

Ein Rückfall auf einen Review im Sitzungskontext ist ausgeschlossen, auch bei knappem Turn-Budget.

**D6 · Turn-Budget unverändert, mit Messpunkt.** `max_turns: 30` bleibt für `review` und `security-review`. Die
Sub-Agenten laufen in einem Turn des aufrufenden Agenten (D3), und der Sitzungs-Agent liest den Diff nicht mehr selbst
durch. Die Umsetzung belegt mit einem echten Stage-3-Lauf, dass das Budget reicht (Spec AK14). Reicht es nicht, wird
der Wert mit `@reason` angehoben, nie die Isolation aufgeweicht.

## Alternativen

### Option A: Generischer Sub-Agent mit Persona im Prompt

Vorteile: keine neuen Dateien, keine Ownership-Zeile, kein zusätzlicher Patch-Anteil unter `.claude/`.
Nachteile: Die Tool-Grenze steht nur im Prompt; ein Review-Sub-Agent könnte Dateien ändern. Das Prinzip „nur die
Tools, die er braucht" bleibt eine Bitte.

### Option B: Eigene Agent-Definitionen unter `.claude/agents/` (gewählt)

Vorteile: Der Harness sperrt `Edit`, `Write` und weitere Agenten; die Rollen sind benannt und im Nachweis eindeutig
referenzierbar.
Nachteile: vier neue ausgelieferte Dateien, Änderungen nur über den Patch-Workflow, Namensraum beim Konsumenten
(gelöst durch das Präfix).

### Option C: Perspektiven nacheinander, jede in eigenem Sub-Agenten

Vorteile: kleinere Spitzenlast, einfachere Fehlerzuordnung.
Nachteile: langsamer, kein Gewinn an Unabhängigkeit gegenüber D3; die Versuchung, die Findings der Vorgänger
mitzugeben, bleibt im Text.

### Option D: Weiter in der Session, nur Text korrigieren

Vorteile: kein Aufwand, keine Budget-Frage.
Nachteile: löst das Problem aus #134 nicht; Unabhängigkeit und Tool-Grenze fehlen weiter.

## Begründung

B mit D3 erfüllt die Spec vollständig und macht die Sperre von `Edit` und `Write` zu einer Eigenschaft des Systems
statt einer Anweisung; für `Bash` bleibt sie eine Anweisung (D2). Die Mehrkosten (vier kleine Dateien, Patch-Workflow) sind einmalig. Die Klassen aus D1 begrenzen den
strengen Teil auf die Skills, bei denen Unabhängigkeit der Zweck ist; die übrigen bekommen ehrliche Texte ohne
Abbruch-Risiko.

## Konsequenzen

- `review.md`, `security-review.md` starten die Agenten aus D2 und schreiben den Abschnitt `## Isolation`;
  `implement.md`, `bug-fix.md`, `test.md`, `refactor.md` delegieren an den Standard-Sub-Agenten;
  `requirements.md`, `architecture.md` sagen „Nimm die Rolle … ein". (Für `implement.md`, `bug-fix.md` und
  `test.md` abgelöst durch [Factory-ADR-072](072-ausfuehrungsklasse-unabhaengig-fuer-test.md) E1.)
- `review-agent.md` beschreibt drei getrennt einsetzbare Perspektiven.
- `FACTORY.md` → „Agent-Rollen" bekommt die Klasse je Rolle (Dauerkontext-Deckel beachten).
- `OWNERSHIP.md` bekommt die Zeile für `.claude/agents/factory-*.md`.
- Konsumenten erhalten die Agent-Definitionen mit dem nächsten Factory-Update. Ein Konsument, dessen Umgebung keine
  Sub-Agenten zulässt, kann `/review` und `/security-review` nicht mehr ausführen (gewollt, D5).
- Guard-Tests in der ausgelieferten Suite halten D1–D5 an den Texten fest (Spec AK13).
- **Restlücke `Bash`:** Ein isolierter Sub-Agent könnte über `Bash` Skripte mit Nebenwirkungen starten, soweit die
  Allow-Liste sie freigibt; davon hält ihn nur die Anweisung ab. Eine harte Grenze (etwa ein Hook, der für
  `factory-*`-Agenten nur lesende Befehle zulässt) ist Folgearbeit (#136) und nicht Teil dieses ADR.

## Implementierungs-Hinweise

- **Patch-Workflow:** Alle Änderungen unter `.claude/` (Skills, Agent-Definitionen) als Patch
  `tasks/patch-134.diff`, mit `git apply --check` geprüft, vom Menschen angewendet. Dateien außerhalb (`docs/`,
  `scripts/`) direkt.
- **Interrupt-Typ** `SUBAGENT_UNAVAILABLE` ist ein freier String; `raise-interrupt.sh` braucht keine Änderung.
- **Guards** gehören in die ausgelieferte Suite (konsumenten-neutral), z. B. als eigene Testgruppe nach
  Factory-ADR-066; jeder mit Mutationsbeleg.
