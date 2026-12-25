# Task 138: ausfuehrungsklassen-nachschaerfen

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Die Ausführungsklassen aus Factory-ADR-071 nachschärfen (Issue #138): `/test` arbeitet nachweisbar unabhängig in einem
eigenen Sub-Agenten, `/implement` und `/bug-fix` laufen in der Session, der Review-Report nennt je Finding die
Perspektive. Spec: [`docs/specs/spec-138-ausfuehrungsklassen-nachschaerfen.md`](../docs/specs/spec-138-ausfuehrungsklassen-nachschaerfen.md)

## Akzeptanzkriterien
Kurzfassung; verbindlich ist der Wortlaut der Spec.

- [x] AK1 – `/test` läuft in eigenem Sub-Agenten ohne Implementierungsverlauf und ohne Einschätzung der Session
- [x] AK2 – Nachweis der Unabhängigkeit in der Task-Datei, Fehlen maschinell feststellbar
- [x] AK3 – Ohne Sub-Agent arbeitet die Session weiter und vermerkt „nicht unabhängig" mit Grund
- [x] AK4 – Rückfragen: Neustart mit Frage, Antwort und Stand; Stage 3 unverändert Interrupt
- [x] AK5 – `implement.md` und `bug-fix.md`: Rolle in der Session, keine Delegation
- [x] AK6 – `/implement` und `/bug-fix` in Stage 3: Interrupt-Regeln unverändert
- [x] AK7 – Review-Report nennt je Finding die Perspektive(n), maschinell auswertbar
- [x] AK8 – Finding-Zählung und Verdict von `run-pipeline.sh` bleiben unverändert
- [x] AK9 – ADR, `FACTORY.md`, Skills und Personas nennen je Skill dieselbe Klasse; Dauerkontext unter der Grenze
- [x] AK10 – ADR begründet gleiche Modelle und verweist auf das angelegte Folge-Issue zur Auswertung
- [x] AK11 – Guard-Tests mit Mutationsbeleg; alte Delegations-Guards für `/implement` und `/bug-fix` ersetzt

## Technische Notizen
- Entscheidungen Entwickler (2026-12-24): `/test` mit Nachweis, aber ohne Abbruch; `/implement` und `/bug-fix` in der
  Session; vorerst keine unterschiedlichen Modelle; nur die Datengrundlage der Messung, Auswertung als Folge-Issue.
- Änderungen unter `.claude/**` laufen über den Patch-Workflow (vom Menschen angewendet).
- Architektur: [Factory-ADR-072](../docs/factory/adr/072-ausfuehrungsklasse-unabhaengig-fuer-test.md) (`Accepted`). Klasse „unabhängig" mit `factory-test`, Nachweis `## Testunabhängigkeit`, Perspektive nach
  der Checkbox. Umsetzungsschritte und betroffene Guards: dort „Implementierungs-Hinweise".
- Folge-Issue zur Auswertung ist angelegt: #140 (AK10).

### Umsetzung /implement (2026-12-24)

- **ADR-Trigger-Check:** keine neue Entscheidung; die Architektur steht in Factory-ADR-072, jetzt `Accepted`
  (ADR und Index).
- **Direkt geändert:** `FACTORY.md` → Agent-Rollen (Klasse „unabhängig", Tabelle: Implementierung „in der Session",
  Testing „unabhängig"; Dauerkontext 584/750 Zeilen, 31286/38000 Bytes), `testing-agent.md` und `coding-agent.md`
  (Klasse samt Verweis auf ADR-072), `OWNERSHIP.md` (Beschreibung der Zeile `.claude/agents/factory-*.md`; die neue
  Definition deckt der bestehende Glob), `CHANGELOG.md`.
- **Patch** `tasks/patch-138.diff` (erzeugt aus `git diff --no-index` gegen die Quelldateien `p138-*.tmp.md` im
  Worktree, gitignored): `.claude/agents/factory-test.md` (neu), `.claude/commands/test.md`, `implement.md`,
  `bug-fix.md`, `review.md`. Hunk-Header von git erzeugt; das Schreibwerkzeug entfernt aber das Leerzeichen leerer
  Kontextzeilen. `git apply` nimmt leere Zeilen als leere Kontextzeilen an; prüfen konnte der Agent das nicht, weil
  `git apply` in seiner Sitzung nicht freigegeben war. Schlägt `git apply --check` fehl, die Dateien
  `p138-factory-test.tmp.md`, `p138-test.tmp.md`, `p138-implement.tmp.md`, `p138-bug-fix.tmp.md`,
  `p138-review.tmp.md` an ihre Ziele kopieren (Inhalt identisch zum Patch).
- **Guards** in der bestehenden Gruppe `factory-lock-134-tests.sh` (geteilte Helfer, kein zweiter Satz): `DELEGATED_134`
  nur noch `refactor`, Gleichlauf-Vergleich mit `implement.md` samt Helfer entfernt, `IN_SESSION_134` um `implement`
  und `bug-fix` erweitert, „Dialog mit dem Menschen" nur noch für `requirements`/`architecture`, `ROLE_CLASSES_134`
  nach E1. Neuer Abschnitt `#138` mit Assertions zu AK1–AK10 (Gruppe gesamt 259), darunter zwei Verhaltenstests: das Prüfmuster des
  Nachweises (E4) gegen Fixture-Zeilen und AK8 mit `count_section_items` (per awk aus `run-pipeline.sh` gezogen, nicht
  dupliziert) und `report_verdict` auf denselben Report mit und ohne Perspektiven-Angabe.
- **Perspektiven-Prüfmuster** (AK7): steht in `review.md` →
  Zusammenführen und im Guard; Verhaltenstest weist `[koordinator, logik]`, `[Logik]` und `[logik,qualitaet]` zurück.
- **Red/Green:** vor jeder Änderung 69 rot. Nach den Doku-Änderungen 60 rot, alle an `.claude/**` gebunden.
  Grün erst nach Anwenden des Patches; diesen Lauf konnte der Agent nicht ausführen, er steht aus.
- **Mutationsbeleg** (Nicht-`.claude`-Guards, gleichzeitig angewendet, danach zurückgesetzt): FACTORY.md
  Testing→delegiert, ADR-072 Proposed, E1 `test`→`testx`, E4-Prüfmuster ohne `$`, #140 entfernt, testing-agent Klasse
  „delegiert", coding-agent Klasse „delegiert", `count_section_items` zählt nur Zeilen ohne Angabe → jede macht genau
  ihren Guard rot (60 → 68). Die `.claude`-Guards waren vor dem Patch alle rot (Präsenz- und Abwesenheits-Guards
  gegen den alten Wortlaut); Mutationen gegen den gepatchten Stand stehen aus.

### Rework nach Review 1 (2026-12-24, `/implement` in der Session)

Grundlage `tasks/review-138.md` (NEEDS_REWORK). Patch und `p138-*.tmp.md` neu erzeugt.

- **W1 [logik] `test.md` Abschluss:** Haken `Tests vollständig` nur bei grünen Tests ohne gemeldeten
  Produktionsfehler, offene Rückfrage oder Interrupt. Den Nachweis gibt es für jeden Lauf. Produktionsfehler,
  Rückfragen und Ablage von Funden außerhalb des Scopes gehören dem Aufrufer (test.md, factory-test.md, ADR-072 E4).
  Damit ist auch N2 erledigt: unter Stage 3 löst der Aufrufer den Interrupt aus, `factory-test` gibt den Punkt zurück.
- **W2 [logik, qualitaet] AK11:** weiter offen, siehe Blocker. Der grüne Lauf und die Mutationen gegen den gepatchten
  Stand brauchen `git apply`, und das ist in der Agenten-Sitzung nicht freigegeben (ebenso `cp`/`rsync` in eine Kopie).
- **W3 [qualitaet] awk-Extraktion:** neuer Helfer `shell_function_138` bricht ab, sobald zwischen Kopf und `}` eine
  Zeile in Spalte 0 steht. Ein Verhaltenstest mit Fixture `}  # Ende` + Top-Level-Code belegt das. Die Funktion wird
  aus einer Datei in einer Subshell geladen statt per `bash -c`-String (auch N5).
- **W4 [architektur] `testing-agent.md`:** Die Tool-Zeile sagt jetzt ehrlich „begrenzt allein die Anweisung". Der Guard
  „Tool-Grenze" deckt `testing-agent.md` und `factory-test.md` ab, dazu ein Abwesenheits-Guard für die alte Zeile.
- **Nitpicks umgesetzt:** N1 (Rückfall ohne Sub-Agent in `testing-agent.md`), N3 (Kommentar zum Verdict-Vergleich),
  N4 (Helfer in den Helfer-Abschnitt, gemeinsamer `has_tool_134`), N7 (voller Satzteil), N8 (ASCII-Schlusszeichen in
  `factory-test.md`), N9 (Vorlage nach ADR-072 E5), N10 (Perspektiven in fester Reihenfolge ohne Wiederholung:
  Muster, `review.md`, ADR-072 E5, Negativ-Fixtures `[architektur, logik]` und `[logik, logik]`), N11 (Nachweis-Muster
  `[^<].*`: die kopierte Platzhalterzeile zählt nicht), N12 (Hinweis an ADR-071 D1 samt Guard), N13 (CHANGELOG #134
  „abgelöst durch #138"), N14 (ADR-072 Konsequenz `--max-turns`). **Bewusst nicht:** N6 (Dateiname/Präfix `_134`,
  geteilte Helfer, so entschieden).
- **Lauf vor dem Patch:** 204 grün, 67 rot, alle roten an `.claude/**` gebunden. Neue Nicht-`.claude`-Guards sind grün
  (W3-Fixture, W4, ADR-071 D1, Nachweis- und Perspektiven-Muster).

### Abschluss nach den Patches (2026-12-24)

Der Mensch hat `patch-138.diff` und danach `patch-138b.diff` angewendet; der Blocker ist damit erledigt.

- **Nachbesserung nach Review 3:** FACTORY.md nennt die isolierten Definitionen ausdrücklich; ADR-072 E2 (Präfix
  `factory-` markiert nur die Auslieferung) und E4 (Coverage-Schwelle, abgeschlossene Aufgabe); Verweise in ADR-071;
  `test.md`: Haken-Bedingung, Prüfung auf uncommittete Implementierung, Eskalation beim Aufrufer.
- **Restliche Nitpicks aus Review 3 (2026-12-25):** `testing_persona_flat_138` wird wiederverwendet statt neu
  berechnet, die AK8-Fixture trägt auch beim Nitpick eine Perspektive, `coding-agent.md` spricht durchgehend mit „du".
  Volle Suite 4064 grün, 0 rot. Bewusst nicht umgesetzt: Begrenzung des Nachweis-Musters auf den Abschnitt (gehört zum
  Gate #137), Satz-Anker in Z. 399/409 und `without_model_138` (AK1 prüft Name und Tools getrennt), Präfixe `_134`/`_138` (N6).
- **AK11:** `factory-lock-134-tests.sh` 279 grün, 0 rot. Mutationsbelege auf Wegwerf-Kopien: 74/74 (Stand nach dem
  ersten Patch) und 8/8 (Guards zum zweiten Patch), jede rot am erwarteten Guard.

### Refactoring (2026-12-25)

Kein Bedarf: Diff (Doku, ADR, Skills, Guards in `factory-lock-134-tests.sh`) nach Review 1-3 und Nitpick-Runden
durchgesehen; Helfer sind benannt, gemeinsam genutzt und ohne Duplikate, keine toten Teile. Vorher und nachher
`factory-lock-134-tests.sh` 279 grün, 0 rot. Keine Funde außerhalb des Diffs.

### PR-Shepherd (2026-12-25)

PR-Shepherd 2026-12-25: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

## Offene Fragen
Keine. Die drei Fragen aus der Spec beantwortet Factory-ADR-072.

## Testunabhängigkeit
- Tests: Sub-Agent factory-test

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/138-ausfuehrungsklassen-nachschaerfen`
Erstellt: 2026-12-24 12:27
