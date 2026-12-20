# Task 134: review-subagenten-isolieren

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Skills, die laut Text „einen spezialisierten …-Agenten spawnen", führen ihre Rolle in echten Sub-Agenten aus.
`/review` prüft je Perspektive in einem eigenen, isolierten Sub-Agenten, `/security-review` in einem eigenen
Sub-Agenten – beide fail-closed und mit Isolations-Nachweis im Report. `/implement`, `/bug-fix`, `/test` und
`/refactor` delegieren an einen Sub-Agenten ohne Abbruchpflicht; `/requirements` und `/architecture` bleiben in
der Session (interaktiv), ihr Skill-Text wird ehrlich formuliert. Spec:
[`docs/specs/spec-134-review-subagenten-isolieren.md`](../docs/specs/spec-134-review-subagenten-isolieren.md).

## Akzeptanzkriterien
<!-- Volltext in der Spec -->
- [x] AK1 – `/review`: je Perspektive ein eigener Sub-Agent, ohne Findings anderer Perspektiven
- [x] AK2 – `/review`: Zusammenführung im bestehenden Report-Format
- [x] AK3 – `/review`: maschinell prüfbarer Isolations-Nachweis je Perspektive
- [x] AK4 – `/review`: ohne Sub-Agenten Abbruch (Stage 3: Interrupt), kein Report mit Empfehlung
- [x] AK5 – `review-agent.md`: drei getrennte Perspektiven, kein Widerspruch zu `review.md`
- [x] AK6 – `/security-review`: eigener, isolierter Sub-Agent
- [x] AK7 – `/security-review`: maschinell prüfbarer Isolations-Nachweis
- [x] AK8 – `/security-review`: ohne Sub-Agenten Abbruch, kein Report mit Verdict
- [x] AK9 – `/implement`, `/bug-fix`, `/test`, `/refactor`: Delegation an Persona-Sub-Agent, Text stimmt
- [x] AK10 – dieselben vier: ohne Sub-Agenten inline weiter, kein Abbruch
- [x] AK11 – `/requirements`, `/architecture`: kein „Spawne", Rolle in der Session
- [x] AK12 – `FACTORY.md` → „Agent-Rollen" konsistent, `@import`-Deckel eingehalten
- [x] AK13 – Guard-Tests mit Mutationsbeleg
- [x] AK14 – Turn-Budget in Stage 3 reicht, kein stiller Rückfall auf nicht isolierten Review

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->
Entscheidung: [Factory-ADR-071](../docs/factory/adr/071-skills-in-isolierten-sub-agenten.md).

- **Klassen (D1):** isoliert = `review`, `security-review`; delegiert = `implement`, `bug-fix`, `test`,
  `refactor`; in der Session = `requirements`, `architecture`.
- **Agent-Definitionen (D2):** `.claude/agents/factory-review-logik.md`, `factory-review-qualitaet.md`,
  `factory-review-architektur.md`, `factory-security.md` – Frontmatter-Tools nur lesend + `Bash`, Inhalt verweist
  auf die Persona-Abschnitte. `OWNERSHIP.md`-Zeile `factory | .claude/agents/factory-*.md`.
- **Parallel (D3):** drei Perspektiven in einer Nachricht; Eingabe nur Task-ID, Diff-Befehl, Pfade Spec/Task/
  `PROJECT-CONTEXT.md`.
- **Nachweis (D4):** Abschnitt `## Isolation` direkt unter dem Titel, Zeilen
  `- Perspektive <name>: Sub-Agent factory-…`; verbindliche Überschriften unverändert.
- **Fail-closed (D5):** kein Report mit Empfehlung/Ergebnis; Stage 3 `raise-interrupt.sh <id> SUBAGENT_UNAVAILABLE`.
- **Budget (D6):** `max_turns: 30` bleibt; AK14 mit echtem Stage-3-Lauf belegen, sonst Wert mit `@reason` anheben.
- **Patch-Workflow:** alles unter `.claude/` als `tasks/patch-134.diff` (`git apply --check`), Rest direkt.

### Umsetzung (/implement, 2026-12-19)

- **Patch** `tasks/patch-134.diff` (erzeugt programmatisch im Scratch-Repo, `git apply --check` grün): `review.md`,
  `security-review.md` (Sub-Agenten starten, Fail-closed mit `SUBAGENT_UNAVAILABLE`, Zusammenführen, `## Isolation` in der
  Report-Vorlage), `implement.md`, `bug-fix.md`, `test.md`, `refactor.md` („Delegiere die Arbeit …", Rückfragen laufen über
  den aufrufenden Agenten, ohne Sub-Agent arbeitet die Session selbst), `requirements.md`, `architecture.md` („Nimm die
  Rolle … selbst ein"), neu `.claude/agents/factory-review-{logik,qualitaet,architektur}.md` und `factory-security.md`
  (`tools: Read, Grep, Glob, Bash`, Verweis auf den Persona-Abschnitt, Rückgabe-Gerüst statt Report-Datei).
- **Direkt:** `review-agent.md` (drei getrennte Perspektiven; die zwei Prüffragen, die nur im alten Skill-Text standen –
  Akzeptanzkriterien erfüllt, projekteigene Zusatzregeln –, stehen jetzt in Perspektive 1 bzw. 3, damit die Prüffragen
  eine Quelle haben), `security-agent.md` (Rückgabe statt Report schreiben), `FACTORY.md` → „Agent-Rollen" (Spalte
  „Klasse", Verweis ADR-071; `@import`-Dauerkontext 581/750 Zeilen, 30967/38000 Bytes), `OWNERSHIP.md`
  (`factory | .claude/agents/factory-*.md`).
- **Guards:** neue Testgruppe `scripts/checks/tests/factory-lock-134-tests.sh` (76 Assertions, über den Glob der Suite).
  Gegen eine Repo-Kopie mit angewendetem Patch 76/0. **Mutationsbeleg:** 28 Mutationen (je eine entfernte Anforderung
  aus AK1, AK3–AK12 und D2: z. B. „in einer einzigen Nachricht" weg, Nachweiszeile weg, `## Isolation` hinter die
  Findings, Interrupt-Typ `MISSING_INFO`, Rückfall erlaubt, `Write`/`Agent` in `tools:`, `tools:` fehlt, falscher
  Persona-Abschnitt, Definition leer, Klasse in `FACTORY.md` falsch) – jede macht genau die zuständigen Tests rot,
  keine bleibt grün.
- **Gates mit angewendetem Patch** (Repo-Kopie): ausgelieferte Suite im Container 3861 grün / 0 rot, Projekt-Suite
  531 / 0, `ownership-check.sh` grün (factory: 153 Dateien inkl. der vier Agent-Definitionen), `git apply --check` grün.
- **Grenze der Guards:** sie prüfen die Texte (Anforderung steht im Skill); ob ein Agent sie im Lauf befolgt, belegt erst
  AK14. Der Nachweis `## Isolation` ist eine Erklärung des Agenten, kein Harness-Beleg (ADR-071 D4).
- **AK2** steht im Skill-Abschnitt „Zusammenführen"; die verbindlichen Überschriften und der Drift-Guard
  (`report_verdict`/`count_section_items`) bleiben unverändert und laufen in der Suite mit.

Blocker 2026-12-19: `.claude/**` ist für Agenten gesperrt (`Edit(.claude/**)`) – der Mensch wendet
`git apply tasks/patch-134.diff` an und committet. Bis dahin ist die Testgruppe `factory-lock-134-tests` im Branch rot
(sie prüft die Live-Dateien); deshalb ist der Stand nur lokal committet, nicht gepusht (der pre-push-Hook liefe rot).
Erledigt 2026-12-19: Patch vom Menschen angewendet, committet (`f8c4548`) und mit grünem pre-push gepusht
(Gruppe 134: 76 grün / 0 rot; ausgelieferte Suite 3861 grün / 0 rot).

Blocker 2026-12-19: AK14 offen – nach Anwendung des Patches einen echten Stage-3-Lauf (`run-pipeline.sh`) über
`/review` und `/security-review` fahren und belegen, dass `max_turns: 30` reicht und `## Isolation` im Report steht;
reicht das Budget nicht, den Wert mit `@reason` anheben (ADR-071 D6), nie die Isolation aufweichen.
Erledigt 2026-12-19 (AK14-Beleg): `/review` und `/security-review` je einmal so aufgerufen, wie `run_skill()` in
`run-pipeline.sh` es tut (gleiche Prompt-Aufbereitung, `FACTORY_STAGE=3`, `claude-opus-5-5`, `--max-turns 30`), ohne
die übrigen Pipeline-Schritte (ein Volllauf hätte `/implement` u. a. erneut ausgeführt). Ergebnis laut
`--output-format json`: `/review` 7 von 30 Turns (`success`, ~176 s), `/security-review` 9 von 30 Turns
(`success`, ~94 s); kein Interrupt, kein Turn-Limit. Beide Reports tragen `## Isolation` mit allen Sub-Agenten
(`factory-review-logik/-qualitaet/-architektur` bzw. `factory-security`), die Sub-Agenten haben keine Datei
geändert (`git status` zeigte nur die zwei Reports). Die Turns der Sub-Agenten zählen nicht gegen das Budget des
aufrufenden Skills, `max_turns: 30` bleibt. Die Reports selbst: `/review` NEEDS_REWORK, `/security-review`
NEEDS_FIXES – Rework folgt über `/implement`.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->
- [x] ADR-Trigger → Factory-ADR-071
- [x] Gate für den Isolations-Nachweis → nicht in dieser Task (ADR-071 D4), Folgearbeit #137
- [x] Parallel oder nacheinander → parallel (ADR-071 D3)

## Review-Findings
<!-- Wird durch /review befüllt -->

### Rework Runde 1 (/implement, 2026-12-19) – auf `tasks/review-134.md` und `tasks/security-134.md`

Behoben (Wichtig):
- **Tool-Grenze ehrlich:** ADR-071 D2/Begründung/Option B, `FACTORY.md`, beide Personas, `review.md`,
  `security-review.md` und die vier Agent-Definitionen sagen jetzt „`Edit`/`Write` sperrt der Harness, `Bash` begrenzt
  allein die Anweisung". Die Restlücke (`Bash` + Allow-Liste `bash scripts/*`) steht unter Konsequenzen als Folgearbeit.
- **Anchoring über Rework-Runden:** Agent-Definitionen lesen keinen vorhandenen `tasks/review-<id>.md` bzw.
  `tasks/security-<id>.md`; ADR-071 D3 nennt das.
- **`tasks/patch-134.diff` entfernt** (angewendet in `f8c4548`).
- **ADR-071 `Accepted`** (Datei und Index).
- **Kleinfund „Agenten-Anzahl" entfernt** aus `docs/factory/kleinfunde.md` (durch AK5 erledigt).
- AK14: mit dem Beleg oben erledigt.

Behoben (Nitpicks): `$ARGUMENTS` in den vier delegierten Skills erklärt; Neustart nach Rückfrage mit bisherigem Stand;
Ergebnis-Regel in `security-review.md` und eindeutige Empfehlungs-Regel in `review.md` („keine Kritischen und keine
Wichtigen Findings"); `git show` aus den Agent-Definitionen gestrichen (nicht in der Allow-Liste); ADR-Zitat in
Vergangenheit; `factory-security`-Prüfkatalog als Ausnahme in D2.

Bewusst nicht umgesetzt: zwei Assertion-Stile in der Testgruppe vereinheitlichen und die drei fast gleichen
Review-Agent-Definitionen zusammenführen (kein Include-Mechanismus; reine Stil-/Wartungshinweise). Security-Hinweise
„`## Isolation` ohne Harness-Beleg" (ADR-071 D4, Folgearbeit) und „Freitext in `raise-interrupt.sh`-Aufrufen" (Muster
älter als dieser Diff) sind out of scope.

Guards: 35 neue Assertions (`#134 R1`) in `factory-lock-134-tests.sh`, vor der Änderung rot. Mutationsbeleg: 14
Mutationen, jede rot (`mutation134r.log` im Scratchpad). `.claude/`-Anteil als `tasks/patch-134-rework.diff`
(10 Dateien, `git apply --check` grün).

Blocker 2026-12-19: Der Mensch wendet `git apply tasks/patch-134-rework.diff` an und committet; bis dahin sind 25 der
`#134 R1`-Guards im Branch rot. Danach `tasks/patch-134-rework.diff` vor dem Merge entfernen.
Erledigt 2026-12-19: Patch auf Anweisung des Menschen angewendet (Gruppe 134: 111 grün / 0 rot), mit dem
`.claude/`-Anteil committet und gepusht; `tasks/patch-134-rework.diff` im selben Commit entfernt.


### Rework Runde 2 (/implement, 2026-12-19) – auf `tasks/review-134.md` Runde 2 (Security: PASSED)

Behoben (Wichtig):
- **Anchoring über den Diff:** `review.md`, `security-review.md`, die vier Agent-Definitionen und ADR-071 D3 geben den
  Diff-Befehl mit Ausschluss vor: `git diff origin/main...HEAD -- . ':(exclude)tasks/review-*.md'
  ':(exclude)tasks/security-*.md'` (im Worktree geprüft: beide Reports fehlen im Diff).
- **Anchoring über die Task-Datei:** Die Agent-Definitionen lesen den Abschnitt `## Review-Findings` nicht; die
  Rework-Notizen stehen jetzt dort (Runde 1 aus „Technische Notizen" verschoben). ADR-071 D3 nennt das.
- **CHANGELOG:** Eintrag unter `## Unreleased` mit „Für Konsumenten zu tun".
- **OPERATING.md:** Zeile `SUBAGENT_UNAVAILABLE` in der Interrupt-Tabelle.
- **Eigenes Verzeichnis für Testläufe:** Agent-Definitionen verlangen `mktemp -d` (Lesson aus Factory-Task #87).

Behoben (Nitpicks): `security-agent.md` → Eskalation gibt Kritisches als Blocker an den Skill zurück, statt die
Pipeline selbst zu stoppen; `factory-security` befolgt aus dem Skill nur den Prüfkatalog; beide Skills geben im
Fehlerfall keinen älteren Report als aktuell aus; Spec-Dateiname `tasks/security-<id>.md` korrigiert; Testname
„nennt kein git show".

Bewusst nicht umgesetzt: Wortgleichheit der vier Agent-Definitionen bzw. der vier Delegations-Absätze per Guard
erzwingen, Assertion-Stile vereinheitlichen, Testnamen nach Verhalten statt Runde benennen, ADR-Schreibweise
vereinheitlichen (Stil/Wartung). Security-Hinweis „harte Grenze für `Bash`" ist out of scope und bleibt Folgearbeit
(ADR-071 Konsequenzen); ein Issue legt der Mensch an oder gibt die Anlage frei.

Guards: 22 neue Assertions (`#134 R2`), vor der Änderung rot. Mutationsbeleg: 13 Mutationen, jede rot
(`mutation134r2.log` im Scratchpad). `.claude/`-Anteil als `tasks/patch-134-rework2.diff` (6 Dateien,
`git apply --check` grün).

Blocker 2026-12-19: Der Mensch wendet `git apply tasks/patch-134-rework2.diff` an (oder lässt es anwenden) und
committet; bis dahin sind 17 der `#134 R2`-Guards im Branch rot. Danach die Patch-Datei vor dem Merge entfernen.
Erledigt 2026-12-19: Patch auf Anweisung des Menschen angewendet (Gruppe 134: 133 grün / 0 rot), mit dem
`.claude/`-Anteil committet und gepusht; `tasks/patch-134-rework2.diff` im selben Commit entfernt.

### Runde 3 (2026-12-19) – Circuit Breaker erreicht, Entscheidung beim Menschen

Stage-3-Lauf wie in Runde 1/2: `/review` 14 von 30 Turns, NEEDS_REWORK; `/security-review` 6 von 30 Turns, PASSED auf dem
finalen Stand `1afa67e` (damit ist der Haken „Security-Review bestanden" durch einen Lauf auf diesem Stand gedeckt).
Der Review meldet den Circuit Breaker (dritte Runde). Offene wichtige Findings: Ergebnis-Regel steht im Abschnitt
„Prüfkatalog" von `security-review.md`; Koordinator soll Kritisch-/Wichtig-Behauptungen nach der Rückgabe selbst
nachprüfen (Lesson aus nothra/tch-gastro-services#314); Wortgleichheit der Delegations-Absätze und Agent-Definitionen
per Guard (in Runde 1/2 bewusst nicht umgesetzt); Folge-Issues für `Bash`-Grenze und Isolations-Gate anlegen.

### Rework Runde 3 (/implement, 2026-12-19) – über den Circuit Breaker hinaus, auf Entscheidung des Menschen

Der Mensch hat nach Runde 3 „Alles umsetzen" gewählt (inklusive Review-Runde 4).

Behoben (Wichtig):
- **Rollentrennung im Security-Skill:** Ergebnis-Regel aus dem Abschnitt „Prüfkatalog" in einen neuen Abschnitt
  „Zusammenführen" verschoben; der Prüfkatalog richtet sich nur noch an `factory-security`.
- **Nachprüfung durch den Koordinator:** `review.md` und `security-review.md` → „Zusammenführen": Kritisch-/Wichtig-
  Behauptungen nach der Rückgabe mit eigenem Repro nachprüfen, im Security-Review die Gegenprobe für die
  Angriffsfläche selbst fahren (Lesson aus nothra/tch-gastro-services#314); ADR-071 D4 nennt das.
- **Gleichlauf der Kopien:** Guards vergleichen die vier Delegations-Absätze (bis auf Persona/Skill-Pfad) und die drei
  Review-Agent-Definitionen (bis auf Name, Titel, Abschnitt); der Abschnitt „Eingaben" ist auch in `factory-security`
  gleich.
- Haken „Security-Review bestanden": durch Runde 3 auf dem damaligen Stand gedeckt; Runde 4 prüft den neuen Stand.

Behoben (Nitpicks): `mktemp`-Fallback unter Stage 3 in Agent-Definitionen und ADR; „immer genau drei Zeilen" im
Isolations-Nachweis; ADR-Wortlaut „Spawne" korrigiert; ADR nennt die freigegebenen `gh`-Befehle der Restlücke und
die bewusste Lese-Weite der Persona; einheitliche Anführungszeichen in den Agent-Definitionen; Testnamen mit
thematischen Präfixen statt Rundennummern; schärfere Prüfung „keinen Gesprächsverlauf …"; `grep -m1`, `awk` ohne
Regex-Schlüssel; `.claude/agents` in `STACK_PATHS_45` der Projekt-Suite.

Folge-Issues (mit Freigabe des Menschen am 2026-12-19 angelegt): #136 „Bash-Zugriff der factory-*-Sub-Agenten hart auf
lesende Befehle begrenzen“ (`enhancement` + `security`, `tech-debt`), #137 „Isolations-Nachweis in Review- und
Security-Reports per Gate prüfen“ (`enhancement` + `tech-debt`); beide in ADR-071 verlinkt.

Guards: 20 neue Assertions, vor der Änderung 12 rot (die Gleichlauf-Guards waren auf dem gleichen Stand schon grün).
Mutationsbeleg: 16 Mutationen, jede rot (`mutation134r3.log` im Scratchpad). `.claude/`-Anteil als
`tasks/patch-134-rework3.diff` (6 Dateien, `git apply --check` grün).
Erledigt 2026-12-19: Patch mit Freigabe des Menschen angewendet und im selben Commit entfernt; im Worktree
Gruppe 134 153 grün / 0 rot, Projekt-Suite 533 grün / 0 rot.

### Runde 4 (2026-12-19)

Stage-3-Lauf: `/review` 16 von 30 Turns, NEEDS_REWORK (3 Wichtig, keine Kritischen); `/security-review` 7 von 30 Turns,
PASSED auf `5e6d232`. Offene wichtige Findings: Diff-Befehl schließt die Task-Datei nicht aus (`## Review-Findings` steht
im Diff); Satz zu `$ARGUMENTS` wird in Stage 3 durch die `sed`-Ersetzung in `run_skill()` sinnlos; Regel für nicht
nachprüfbare Funde fehlt (Streichen mangels Repro wäre fail-open). Entscheidung über das weitere Vorgehen beim Menschen.

### Rework Runde 4 (/implement, 2026-12-19) – drei Fixes, danach Schluss (Entscheidung des Menschen)

Behoben (Wichtig):
- **Task-Datei aus dem Diff:** Diff-Befehl schließt zusätzlich `tasks/task-*.md` aus (die Task-Datei geht als Pfad
  mit); Skills, Agent-Definitionen, ADR-071 D3 und Guard nachgezogen.
- **Platzhalter Stage-3-fest erklärt:** Die vier delegierten Skills nennen `$ARGUMENTS` nicht mehr wörtlich
  („Den Platzhalter für die Task-ID in der Skill-Datei ersetzt er durch diese Task-ID"), weil `run_skill()` ihn vorab
  ersetzt.
- **Nicht nachprüfbare Funde fail-closed:** Gestrichen wird nur ein widerlegter Fund; ein nicht nachprüfbarer bleibt in
  seiner Stufe mit dem Vermerk „nicht nachgeprüft" (`review.md`, `security-review.md`, ADR-071 D4).

Nebenbei: ADR-Verweis `nothra/tch-gastro-services#241` qualifiziert, Accepted-Guard ohne festes Datum. Übrige Nitpicks aus
Runde 4 bewusst offen (Gliederung der Testdatei, Negativ-Guards, Helfer `assert_line_134`, Zeilenlänge, gemeinsamer
Wortlaut der Persona-Tools-Abschnitte, ADR-Hinweis auf die in Stage 3 angehängte Task-Datei, `@reason` in
`factory.defaults.yml`). Keine weitere Review-Runde.

Guards: 21 Assertions neu oder geschärft, vor der Änderung 21 rot. Mutationsbeleg: 10 Mutationen, jede rot
(`mutation134r4.log` im Scratchpad). `.claude/`-Anteil als `tasks/patch-134-rework4.diff` (10 Dateien,
`git apply --check` grün).
Erledigt 2026-12-19: Patch mit Freigabe des Menschen angewendet und im selben Commit entfernt; im Worktree
Gruppe 134 163 grün / 0 rot, Projekt-Suite 533 grün / 0 rot.

### Abnahme (2026-12-20) – Entscheidung des Menschen

Der Mensch hat den Haken „Review bestanden" ohne Review-Runde 5 gesetzt („Haken setzen, PR fertig"). Die drei
Wichtig-Findings aus Runde 4 sind in Rework 4 behoben und per Guard mit Mutationsbeleg abgedeckt; ein isolierter
Review-Lauf auf diesem Stand fehlt bewusst. Security-Review: PASSED in Runde 4.

CI-Fix (2026-12-20): `factory-self-test-macos` brach die Gruppe 134 ab (`section_134�: unbound variable`): bash 3.2 mit
UTF-8-Locale liest das erste Byte von `“` als Teil des Variablennamens. Zwei Testnamen auf `${…}` umgestellt, lokal mit
`/bin/bash` 3.2 vorher rot, nachher 182 grün; Falle als Nr. 24 in `docs/factory/guidelines/bash-gotchas.md`.

### /test (2026-12-19)

Delegiert an einen Sub-Agenten mit `testing-agent.md` (Factory-ADR-071, Klasse „delegiert"). Abgleich aller AKs und
Fehlerszenarien der Spec gegen `factory-lock-134-tests.sh`: Lücken bei AK2 (Zusammenführen) und beim Fehlerszenario
„Rückgabe im falschen Format", dazu nur indirekt abgedeckte Fälle (Eingaben-Pfade, leere Rückgabe einer Perspektive,
interaktive Meldung, Turn-Budget-Satz, Rückgabe „nicht als Datei"). 19 neue Assertions, je mit Mutationsbeleg in einem
eigenen `mktemp -d`-Verzeichnis (19/19 rot; zwei davon vom Koordinator nachgeprüft). Gruppe 134: 182 grün / 0 rot.
Coverage im Sinn von „jedes AK und Fehlerszenario hat einen Guard" erreicht; das Laufzeitverhalten von AK14 belegt der
Stage-3-Lauf oben, nicht ein Text-Guard. Keine Produktions-Texte geändert.

### /refactor (2026-12-19)

Delegiert an einen Sub-Agenten mit `refactor-agent.md` (Factory-ADR-071, Klasse „delegiert"). Nur
`factory-lock-134-tests.sh` umgebaut, kein neues Verhalten: alle Helfer oben (neu `has_line_134`, `rel_134`),
ein Stil für Prüfungen mit Bedingung, Pfade und geprüfte Texte einmal berechnet, Gliederung nach Themen statt nach
Review-Runden, gleiche Schleifen zusammengelegt. Beleg: sortierte Testnamen-Liste vor/nach identisch (182, vom
Koordinator gegen HEAD nachgeprüft), Gruppe 182 grün / 0 rot, Projekt-Suite 533 grün / 0 rot; Mutationsproben
werden weiter rot (Sub-Agent 4/4, Koordinator 3 Treffer bei 2 Mutationen). Keine Texte unter `.claude/`, Doku oder
ADR geändert; keine Funde außerhalb des Codes.

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

Report: `tasks/codify-134.md`. Drei neue Factory-Lessons in `factory-workflow.md` (Isolation: alle Eingangskanäle vorab
aufzählen; Platzhalter in Skill-Texten beschreiben statt nennen; „bewusst nicht umgesetzt“ dorthin, wo der isolierte
Reviewer liest), dazu ein Rezidiv in `code-style.md` (Werkzeug-Grenze „lesend“ trotz `Bash`) und ein Nachtrag zur
Nachprüfungs-Lesson (nur Widerlegtes streichen). Index-Zeilen in `lessons/INDEX.md`.

---
Branch: `fix/134-review-subagenten-isolieren`
Erstellt: 2026-12-19 14:32
