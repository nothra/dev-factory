# Spec: Turn-Budget nach Größe darf statisches `max_turns` nicht unterschreiten

> Issue #112 (Bug). Randbefund aus der Feature-Inventur #46 (`spec-46`, Abschnitt „Randbefunde").
> Grundlage: [Factory-ADR-065](../factory/adr/065-turn-budget-nach-ak-zahl.md) §1/§2.

## Kontext

`/implement` bekommt sein Turn-Budget aus zwei Knöpfen (Factory-ADR-065):

- `skills.implement.max_turns` ist das **Grundbudget**. Es gilt unterhalb von `max_turns_by_size.mid.from`.
- `skills.implement.max_turns_by_size` staffelt nach der AK-Zahl der Spec. Ab `mid.from` gilt `mid.max_turns`, ab
  `high.from` gilt `high.max_turns`. Die Defaults sind 20 / 6:40 / 12:60.

`select_max_turns` (`scripts/lib/tier-select.sh`) liefert ab `mid.from` pauschal das Stufen-Budget, auch wenn das
Projekt ein **höheres** Grundbudget gesetzt hat. Ein Konsument mit `skills.implement.max_turns: 80`, aber ohne eigenes
`max_turns_by_size`, bekommt deshalb bei 1–5 AK 80 Turns, bei 6–11 AK nur 40 und ab 12 AK nur 60. Das Budget sinkt
also genau bei den großen Tasks, für die der Override gesetzt wurde.

**Entscheidung (Entwickler, 2026-12-13): Variante 1, `max(Grundbudget, Stufe)`.** Eine Stufe senkt das Budget nie
unter `max_turns`. Mit den Defaults ändert sich nichts (20/40/60). Abgelehnt wurde Variante 2: Ein Projekt-Override
von `max_turns` ohne eigenes `max_turns_by_size` hätte die Staffelung abgeschaltet. Dafür hätte das Skript die
Override-Datei getrennt von der effektiven Config lesen müssen.

**Begriffsklärung (aus der Rückfrage des Entwicklers):** `max_turns` ist **keine** Obergrenze. Die harte Obergrenze
ist `MAX_TURNS_CEILING = 80` (Gate, ADR-051). Ein festes Budget für alle Größen setzt die Umgebungsvariable
`MAX_TURNS`. Die Doku muss das klar sagen, denn der Name `max_turns` legt anderes nahe.

## Scope

**Inbegriffen:**
- `select_max_turns` liefert das Maximum aus Grundbudget und Stufen-Budget, auch im Fail-Safe-Zweig.
- Tests: reine Lib-Funktion und E2E per `--dry-run` gegen die echte `factory.defaults.yml`.
- Doku der Semantik „`max_turns` = Grundbudget und Untergrenze jeder Stufe": Kommentar in `factory.defaults.yml`,
  `factory.config.yml.example`, `docs/factory/OPERATING.md`, Kopfkommentar von `tier-select.sh` und Kommentar an
  `get_max_turns`, `.claude/commands/configure-factory.md` (`.claude/**` → **Patch-Workflow**,
  `tasks/patch-112.diff`, Anwendung durch den Menschen).
- Nachtrag in ADR-065 und Eintrag im `CHANGELOG.md` (`Unreleased` → `Behoben`).

**Nicht inbegriffen:**
- Variante 2 (Override schaltet die Staffelung ab).
- Umbenennen des Schlüssels `max_turns` (Breaking Change für alle Konsumenten).
- Neue Gate-Regel, etwa eine Warnung, wenn `max_turns` alle Stufen übersteigt und die Staffelung damit wirkungslos
  ist. Die Kombination ist gültig.
- Änderung von Default-Werten, Stufen-Grenzen oder `MAX_TURNS_CEILING`.
- Der zweite Randbefund aus `spec-46` (`/codify` mit `max_turns: 8`).

## Akzeptanzkriterien

### Auswahl-Logik (`select_max_turns`)
- [ ] AK1: GIVEN Grundbudget 80, Stufen 6:40 / 12:60 WHEN `select_max_turns` mit Größe 1, 5, 6, 11, 12 und 18 aufgerufen
  wird THEN liefert sie jedes Mal 80.
- [ ] AK2: GIVEN Grundbudget 20, Stufen 6:40 / 12:60 (Defaults) WHEN `select_max_turns` mit Größe 1, 5, 6, 11, 12 und 18
  aufgerufen wird THEN liefert sie unverändert 20, 20, 40, 40, 60, 60. Die bestehenden #49-Tests bleiben grün.
- [ ] AK3: GIVEN Grundbudget 50, Stufen 6:40 / 12:70 WHEN `select_max_turns` mit Größe 3, 8 und 15 aufgerufen wird
  THEN liefert sie 50, 50 und 70. Das Maximum gilt je Stufe, nicht pauschal.
- [ ] AK4: GIVEN Grundbudget gleich dem Stufen-Budget (40, Stufe 6:40) WHEN Größe 8 THEN liefert sie 40.
- [ ] AK5: GIVEN Grundbudget 80, Stufe `high.max_turns` 60 WHEN die Größe leer oder nicht numerisch ist (Fail-Safe)
  THEN liefert sie 80, also `max(Grundbudget, high)`. GIVEN Grundbudget 20 THEN weiterhin 60.

### Ende-zu-Ende (`run-pipeline.sh --dry-run`, echte `factory.defaults.yml`)
- [ ] AK6: GIVEN `factory.config.yml` mit nur `skills: { implement: { max_turns: 80 } }` und eine Spec mit 6 AK WHEN
  `run-pipeline.sh <id> --dry-run` läuft THEN meldet die Pipeline `Starte: /implement <id> (model: …, max 80 turns)`.
- [ ] AK7: GIVEN derselbe Override und eine Spec mit 12 AK oder mehr WHEN Dry-Run THEN `max 80 turns`.
- [ ] AK8: GIVEN kein `skills`-Override WHEN Dry-Run mit 3, 8 und 18 AK THEN `max 20`, `max 40` und `max 60 turns`.
  Das Default-Verhalten bleibt unverändert.
- [ ] AK9: GIVEN Override `max_turns: 80` und `MAX_TURNS=10` in der Umgebung WHEN Dry-Run mit 18 AK THEN
  `max 10 turns`. `MAX_TURNS` hat weiter Vorrang vor allem (ADR-065 AK13).
- [ ] AK10: GIVEN eine Spec mit 18 AK WHEN Dry-Run THEN behalten Skills ohne `max_turns_by_size` (`review`,
  `security-review`, `test`, `refactor`, `codify`) ihr statisches `max_turns`. Die bestehenden #49-AK17-Tests bleiben
  grün.

### Nachweis
- [ ] AK11: GIVEN `select_max_turns` liefert ohne Maximum-Bildung wieder das reine Stufen-Budget (Mutation) WHEN die
  Suite läuft THEN schlagen AK1 und AK6/AK7 fehl. Das wird im PR belegt.

### Doku und Entscheidung
- [ ] AK12: GIVEN die Doku-Stellen aus dem Scope WHEN ein Leser nachschlägt, was `max_turns` bewirkt THEN steht dort
  übereinstimmend:
  - `max_turns` ist das Grundbudget und die Untergrenze jeder Stufe.
  - Die harte Obergrenze ist 80 (Gate).
  - Ein Budget für alle Größen setzt `MAX_TURNS`, niedrigere Kosten für große Tasks setzen `max_turns_by_size.*.max_turns`.
  - Das Beispiel „implement enger deckeln (Basis 20 → 10)" in `factory.config.yml.example` sagt, dass es nur kleine
    Tasks betrifft.
- [ ] AK13: GIVEN ADR-065 WHEN der Fix gemergt ist THEN hat sie einen datierten Nachtrag (2026-12-13, #112) mit
  Entscheidung `max(Grundbudget, Stufe)`, abgelehnter Variante 2 samt Grund und geänderter Regel in §2.
  `CHANGELOG.md` → `Unreleased` → `Behoben` nennt den Fehler und die Wirkung für Konsumenten mit erhöhtem `max_turns`.
- [ ] AK14: GIVEN `.claude/commands/configure-factory.md` muss geändert werden WHEN `/implement` läuft THEN liegt die
  Änderung als `tasks/patch-112.diff` vor und wird nicht direkt geschrieben (Patch-Workflow).

## Fehlerszenarien
- [ ] F1: Grundbudget leer oder nicht numerisch: Das Gate (Regel 4b) verhindert das für die effektive Config. Kommt es
  trotzdem an, liefert `select_max_turns` das Stufen-Budget wie bisher, ohne Fehlerausgabe auf stderr und mit Exit 0.
  Kein Abbruch durch einen `[ -gt ]`-Vergleich mit Text.
- [ ] F2: Grundbudget über allen Stufen: Das ist gültig. Die Staffelung wirkt dann nicht, jede Größe bekommt
  `max_turns`. Keine Warnung (siehe „Nicht inbegriffen").

## Offene Fragen
- [x] Variante `max(Grundbudget, Stufe)` oder „Override = feste Festlegung"? → Variante 1 (Entwickler, 2026-12-13)
- [x] Braucht es `/architecture`? → Nein. Die Entscheidung ist hier getroffen und betrifft nur die Auswahlregel
  einer bestehenden ADR. Sie wird als Nachtrag in ADR-065 dokumentiert (AK13), eine neue ADR entsteht nicht.
