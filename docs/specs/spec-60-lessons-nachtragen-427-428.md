# Spec: Factory-Lessons aus nothra/tch-gastro-services#427 und #428 nachtragen (#60, #64)

## Kontext

Zwei Ursprungs-Tasks haben generische Learnings erzeugt, die Factory-Dateien betreffen, aber nicht im Factory-Repo
gelandet sind:

- **#60** – Die Erst-Einbindung von `factory.lock` (nothra/tch-gastro-services#428) hat nach der Herauslösung zwei
  Learnings aus nothra/tch-gastro-services#447 und nothra/tch-gastro-services#444 in die **Projekt-Kopie** der
  Factory-Lessons geschrieben. Sie stecken nicht in `v0.8.0` und gingen beim nächsten Sync still verloren.
- **#64** – `/codify` von nothra/tch-gastro-services#427 hat vier Learnings festgestellt, durfte sie wegen eines
  Änderungsverbots für Factory-Dateien in jener Task aber nicht eintragen.

Diese Task trägt alle sechs Learnings an ihrem kanonischen Ort in `docs/factory/` nach. Beide Issues laufen als eine
Sammel-Task (Task-ID 60, ein Branch, ein PR); der PR-Body schließt beide (`Closes #60`, `Closes #64`).

## Scope

**Inbegriffen:**

| Nr. | Herkunft | Learning | Ziel |
|-----|----------|----------|------|
| L1 | #60 · nothra/tch-gastro-services#447 | Mutationsbeleg für einen Floor-Bump: Fixture zwischen altem und neuem Floor | `lessons/testing.md` |
| L2 | #60 · nothra/tch-gastro-services#447, #444 | Wegwerf-Artefakte: zwei weitere Vorkommnisse, verschärfte Regel | `lessons/build-tooling.md` |
| L3 | #64 Punkt 1 · nothra/tch-gastro-services#427 | Prozess-Substitution verschluckt den Exit-Code | `guidelines/bash-gotchas.md` |
| L4 | #64 Punkt 2 · nothra/tch-gastro-services#427 | `factory-commit.sh` macht `git add -A` – getrennte Commits nur bei sauberem Arbeitsbaum | `lessons/factory-workflow.md` |
| L5 | #64 Punkt 3 · nothra/tch-gastro-services#427 | Kleinfunde an Factory-Dateien während einer Task mit Änderungsverbot für Factory-Dateien | `lessons/factory-workflow.md` |
| L6 | #64 Punkt 4 · nothra/tch-gastro-services#427 | Rezidiv Mutationsbeleg: Abwesenheits-Assertion braucht Anwesenheits-Vorbedingung | `lessons/testing.md` |

- Je Lesson-Eintrag (L1, L2, L4, L5, L6) die passende Zeile in `docs/factory/lessons/INDEX.md` (neue Zeile am Ende der
  Gruppe bzw. Ergänzung der bestehenden Zeile bei einem Nachtrag); bei `factory-workflow.md` mit Trigger
  (`→ <Skills> – bei <Situation>`) wie die übrigen Zeilen dieser Gruppe.
- Text in der Sprache und Form der Ziel-Datei (Überschrift `### … (aus <Herkunft>)`, Absatz Vorfall, **Regel:**),
  inhaltlich wie in den Issues, aber in Factory-Begriffen.

**Nicht inbegriffen:**

- Änderungen an Skills (`.claude/commands/review.md`, `security-review.md`, `codify.md`), die den Fall aus L5 im
  Ablauf nennen würden – #64 Punkt 3 formuliert das als „sollten"; diese Task hält das Learning fest, die
  Skill-Anpassung ist ein eigenes Issue (Anlage nach `git-workflow.md` → „Zentraler Anlage-Weg", falls `/codify` oder
  `/review` es für nötig hält).
- Änderungen an Skripten, Gates oder Tests (insbesondere keine Änderung an `factory-commit.sh` und an den bestehenden
  `while … < <(…)`-Stellen; Funde dazu → Schwelle Issue/`kleinfunde.md`).
- Das Label `lesson-vorschlag` (kommt mit der Fund-Ablage, eigene Task).
- Umbenennung oder Neuordnung bestehender Lesson-Einträge.

## Akzeptanzkriterien

### Aus #60

- [ ] **AK1 – L1 Floor-Bump-Mutationsbeleg:** GIVEN `docs/factory/lessons/testing.md`, WHEN man die Datei liest,
  THEN gibt es einen eigenen `###`-Eintrag zum Mutationsbeleg für einen Floor-Bump mit Herkunft
  `nothra/tch-gastro-services#447`, der (a) den Vorfall nennt (alte Fixture lag schon unter dem alten Floor und belegte
  den Bump nicht) und (b) als **Regel** fordert: je betroffener Linie die Fixture auf die Version direkt unter dem
  neuen Floor setzen und per Gegenprobe gegen den alten Floor belegen, dass dieser sie nicht gemeldet hätte; alte
  Fixtures nicht stehen lassen, nur weil sie grün bleiben.
- [ ] **AK2 – L2 Wegwerf-Artefakte:** GIVEN `docs/factory/lessons/build-tooling.md` (Eintrag „Debug-/Lint-Artefakte
  nicht durch .gitignore gedeckt", letzter Nachtrag aus Factory-Task #24 = fünftes Vorkommnis), WHEN man den Eintrag
  liest, THEN folgen zwei weitere Nachträge als **achtes** (nothra/tch-gastro-services#447) und **neuntes**
  (nothra/tch-gastro-services#444) Vorkommnis – fortlaufend gezählt ab dem bestehenden Stand, nicht mit der Zählung der
  Projekt-Kopie (angepasst, Q3) –, und die verschärfte Regel steht dort: eine Wegwerf-Datei, die sich später nicht löschen lässt, gar
  nicht erst im Repo-Baum anlegen (Ausgabe per Pipe ins Terminal bzw. in die Task-Notiz) oder im selben Bash-Aufruf,
  der sie erzeugt und nutzt, mit explizitem Namen entfernen. Der Querverweis auf den Content-Scan-Guard zeigt auf die
  bestehende Stelle in `lessons/factory-workflow.md`.
- [ ] **AK3 – Index #60:** GIVEN `docs/factory/lessons/INDEX.md`, WHEN man die Gruppen `testing.md` und
  `build-tooling.md` liest, THEN steht L1 als neue letzte Zeile der Gruppe `testing.md`, und die bestehende
  `build-tooling.md`-Zeile (bzw. eine neue Zeile dieser Gruppe) nennt die verschärfte Regel samt Herkunft
  nothra/tch-gastro-services#447/#444.

### Aus #64

- [ ] **AK4 – L3 Prozess-Substitution:** GIVEN `docs/factory/guidelines/bash-gotchas.md`, WHEN man die Datei liest,
  THEN gibt es vor der „Querregel" einen neuen nummerierten Abschnitt (fortlaufend nach dem bisher letzten, Nr. 21),
  der zeigt: `while …; done < <(cmd)` endet bei scheiterndem `cmd` still mit Exit 0 (bash 3.2 kann auf eine
  Prozess-Substitution nicht warten), mit Falsch-/Richtig-Beispiel (Ausgabe mit `|| die`/fail-closed in eine
  Temp-Datei, dann daraus lesen) und Herkunft nothra/tch-gastro-services#427 (Regression im Rework, erst in
  Review-Iteration 3 gefunden).
- [ ] **AK5 – L4 `factory-commit.sh` und `git add -A`:** GIVEN `docs/factory/lessons/factory-workflow.md`, WHEN man die
  Datei liest, THEN gibt es einen `###`-Eintrag mit Herkunft nothra/tch-gastro-services#427: `factory-commit.sh`
  staget mit `git add -A` den ganzen Arbeitsbaum; zwei getrennte Commits (z. B. Tests, dann Fix) gelingen nur, wenn
  zwischen den Aufrufen nichts anderes im Arbeitsbaum liegt; **Regel:** erst die eine Änderung fertigstellen und
  committen, dann die nächste beginnen (sonst nachträglich nur per Force-Push trennbar).
- [ ] **AK6 – L5 Kleinfunde bei Änderungsverbot:** GIVEN `docs/factory/lessons/factory-workflow.md`, WHEN man die Datei
  liest, THEN gibt es einen `###`-Eintrag mit Herkunft nothra/tch-gastro-services#427: Verbietet der Scope einer Task
  Änderungen an Factory-Dateien, ist auch `docs/factory/kleinfunde.md` gesperrt; **Regel:** Kleinfunde an
  Factory-Dateien dann im eigenen Report vermerken und als Issue anlegen statt in die Sammeldatei schreiben.
- [ ] **AK7 – L6 Rezidiv Abwesenheits-Assertion:** GIVEN `docs/factory/lessons/testing.md`, WHEN man die Datei liest,
  THEN steht an einer bestehenden Mutationsbeleg-Lesson ein **Nachtrag (Rezidiv)** mit Herkunft
  nothra/tch-gastro-services#427 – kein neuer `###`-Eintrag –: zweimal waren neue Tests beim ersten Lauf grün, erst
  Mutationen deckten die Lücke auf (Abwesenheits-Assertion lief auf leerer Ausgabe, weil die erzeugte Datei fehlte);
  **Regel:** eine Abwesenheits-Assertion braucht eine Anwesenheits-Vorbedingung der geprüften Ausgabe. Welche
  bestehende Lesson der Anker ist, steht in der Task-Datei (Technische Notizen).
- [ ] **AK8 – Index #64:** GIVEN `docs/factory/lessons/INDEX.md`, WHEN man die Gruppen liest, THEN haben L4 und L5 je
  eine neue Zeile am Ende der Gruppe `factory-workflow.md` mit Trigger `→ <Skills> – bei <Situation>`, und die
  Zeile der in AK7 gewählten Anker-Lesson nennt das Rezidiv aus nothra/tch-gastro-services#427.

### Gemeinsam

- [ ] **AK9 – Herkunft und Begriffe:** GIVEN alle in dieser Task geänderten Dateien unter `docs/factory/`, WHEN man nach
  Verweisen auf das Ursprungs-Repo sucht, THEN stehen sie qualifiziert (`nothra/tch-gastro-services#<nr>`), und keiner
  der Herkunftsbegriffe aus `PROJECT-CONTEXT.md` → „Konventionen" kommt in den neuen Texten vor.
- [ ] **AK10 – Gates grün:** GIVEN der fertige Branch, WHEN `bash scripts/checks/tests/run-tests.sh`,
  `bash scripts/project/tests/run-tests.sh` und `scripts/checks/pre-push.sh` laufen, THEN sind sie grün – insbesondere
  der Lessons-Index-Guard (Factory-Issue #44) und der `@import`-Kontext-Deckel (keine der geänderten Dateien wird
  zusätzlich `@import`-geladen).
- [ ] **AK11 – PR schließt beide Issues:** GIVEN PR #77, WHEN man den PR-Body liest, THEN enthält er die Zeilen
  `Closes #60` und `Closes #64`.

## Fehlerszenarien

- [ ] Ein Learning steht inhaltlich schon (ganz oder teilweise) in der Ziel-Datei → nicht doppeln, sondern den
  bestehenden Eintrag per Nachtrag ergänzen und das in der Task-Datei vermerken.
- [ ] Zählung der Vorkommnisse in `build-tooling.md` weicht von der Projekt-Kopie ab → Factory-Zählung gilt (AK2).
- [ ] Beim Nachtragen fällt ein Fehler in einer bestehenden Lesson oder einem Skript auf → nicht in dieser Task
  beheben; Schwelle Issue/`kleinfunde.md` nach `git-workflow.md`.

## Offene Fragen

- [x] Konvention für Sammel-Tasks mit mehreren Issues? → Keine in `start-work.sh`/`git-workflow.md`; Task-ID ist das
  erste Issue (60), `Closes #64` wird im PR-Body ergänzt (AK11).
- [x] Skill-Anpassung zu L5 in dieser Task? → Nein, nur das Learning (siehe „Nicht inbegriffen").
- [x] Q3 (2026-11-29, `/implement`): Zählung in AK2? → **achtes und neuntes** statt sechstes und siebtes. Die Einzelliste
  `lessons/INDEX.md` führt das sechste und siebte Vorkommnis bereits (Factory-Task #47); nur `build-tooling.md` fehlen diese
  Nachträge (und der zum vierten, nothra/tch-gastro-services#372). „Fortlaufend ab dem bestehenden Stand" ergibt deshalb acht
  und neun; „sechstes/siebtes" hätte die INDEX-Zeile mit sich selbst kollidieren lassen. Die fehlenden Nachträge in
  `build-tooling.md` sind Doku-Drift außerhalb des Scopes → Eintrag in `docs/factory/kleinfunde.md`.
