# Review: Task 112

> Runde 3 (Runde 1 und 2 waren NEEDS_REWORK). Circuit Breaker: nicht weiter iterieren, Eskalation an den Menschen.
> Seit Runde 2 hat sich nur der Zeilenumbruch in `tasks/patch-112.diff` geändert; das kritische Finding ist **nicht behoben**.

## Kritische Findings (müssen behoben werden)
- [ ] factory.config.yml.example:41-50 – AK12 weiter nicht erfüllt: Die Datei ist im Branch-Diff nicht enthalten (`git diff origin/main...HEAD -- factory.config.yml.example` leer), steht aber im Scope der Spec (Spec Z. 34 und Z. 82). Z. 48 sagt weiter „unterhalb mid.from gilt max_turns (Basis), ab mid.from gilt mid.max_turns" – nach #112 falsch (`max(max_turns, Stufe)`). Das Beispiel „implement enger deckeln (Basis 20 → 10)" (Z. 40) sagt nicht, dass es nur kleine Tasks betrifft; tatsächlich greifen 40/60 weiter. Es fehlen „Grundbudget und Untergrenze, keine Obergrenze (80, Gate)" und der Hinweis auf `MAX_TURNS` bzw. `max_turns_by_size.*.max_turns`. Die Datei ist keine `.claude/**`-Datei, braucht also keinen Patch-Workflow und lässt sich direkt ändern.

## Wichtige Findings (sollten behoben werden)
- [ ] (Nachweis) AK11: Mutationsbeleg (Maximum-Bildung entfernen → AK1, AK6/AK7 rot) liegt weder im Diff noch in einer Task-Notiz vor; vor dem PR fahren und im PR-Text belegen.
- [ ] (Verifikation) Suite nicht ausgeführt (keine Shell-Freigabe in dieser Runde); Bewertung beruht auf Diff-Lektüre. Vor dem Merge `bash scripts/checks/tests/run-tests.sh` bzw. Container-Gate grün sehen.
- [ ] tasks/patch-112.diff / .claude/commands/configure-factory.md – Der Zeilenumbruch im Patch ist behoben; weiter prüfen, dass Patch und gestagte Datei inhaltlich identisch sind (AK14, Anwendung durch den Menschen).

## Nitpicks (optional)
- [ ] scripts/lib/tier-select.sh `select_max_turns` – `else`-Zweig druckt `$base` ohne `_max_turns_floor` (korrekt, Halbsatz im Kommentar würde die Asymmetrie erklären).
- [ ] scripts/checks/tests/run-tests.sh (E2E-Schleife #112) – Fallbezeichner `"18:AK7 (18 AK)"` uneinheitlich zu `AK6`/`AK7`.
- [ ] tasks/ – `telemetry-raw-112-*.tmp.txt` nicht einchecken (`lessons/build-tooling.md`).

## Positives
- Logik minimal und korrekt: `_max_turns_floor` kapselt `max(base, tier)`; Fail-Safe und Stufen nutzen dieselbe Regel, nicht numerisches `base` fällt ohne stderr mit Exit 0 auf das Stufen-Budget (F1), F2 ist ohne Warnung gültig.
- Tests decken AK1–AK5, F1 und E2E AK6–AK9 ab, inkl. `MAX_TURNS`-Vorrang, gegen die echte `factory.defaults.yml`.
- ADR-065-Nachtrag, CHANGELOG, OPERATING.md, `factory.defaults.yml`, Kopfkommentar und `get_max_turns` sind konsistent.
- `.claude/**` läuft über den Patch-Workflow; OWNERSHIP unberührt, keine Herkunftsbegriffe.

## Empfehlung
NEEDS_REWORK
