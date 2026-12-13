# Review: Task 112

> Runde 4. Runde 3 hatte das einzige kritische Finding (AK12, `factory.config.yml.example`) und eskaliert. Seitdem ist
> Commit 16316f1 hinzugekommen, der genau diese Datei ändert. Der Code ist also nicht derselbe wie in Runde 3, deshalb
> wurde neu bewertet. Bewertung beruht auf Diff-Lektüre: Shell-Läufe (Suite, `git apply --check`, Stichproben) waren in
> dieser Runde nicht freigegeben.

## Kritische Findings (müssen behoben werden)
_(keine)_

## Wichtige Findings (sollten behoben werden)
- [ ] (Nachweis) AK11: Der Mutationsbeleg (Maximum-Bildung in `_max_turns_floor` entfernen → AK1, AK6/AK7 rot) liegt weder im Diff noch in einer Task-Notiz vor. Vor dem PR fahren und im PR-Text belegen.
- [ ] (Verifikation) Vor dem Merge `bash scripts/checks/tests/run-tests.sh` bzw. das Container-Gate grün sehen; ebenso `git apply --check tasks/patch-112.diff` (AK14, Anwendung des Patches durch den Menschen).

## Nitpicks (optional)
- [ ] tasks/patch-112.diff – Der Umbruch im Patch ist unschön (`... (z. B.` steht allein auf einer kurzen Zeile, danach läuft der Text weiter). Inhaltlich korrekt.
- [ ] scripts/lib/tier-select.sh `select_max_turns` – Der `else`-Zweig druckt `$base` ohne `_max_turns_floor`. Das ist korrekt, ein Halbsatz im Kommentar würde die Asymmetrie erklären.
- [ ] scripts/checks/tests/run-tests.sh (E2E-Schleife #112) – Fallbezeichner `"18:AK7 (18 AK)"` ist uneinheitlich zu `AK6`/`AK7`.
- [ ] tasks/ – `telemetry-raw-112-*.tmp.txt` liegen im Arbeitsverzeichnis. Sie stehen nicht im Branch-Diff; vor dem Commit nicht mit aufnehmen (`lessons/build-tooling.md`).

## Positives
- AK12 ist erfüllt: `factory.config.yml.example`, `factory.defaults.yml`, `OPERATING.md`, `get_max_turns`-Kommentar, ADR-065-Nachtrag, CHANGELOG und Patch erklären `max_turns` übereinstimmend als Grundbudget und Untergrenze, ohne Obergrenze (80, Gate), mit Verweis auf `MAX_TURNS` und `max_turns_by_size.*.max_turns`. Das Beispiel in der Config-Vorlage ist auf 30 geändert und sagt, dass es auch die Untergrenze der Staffelung ist.
- Logik minimal und korrekt: `_max_turns_floor` kapselt `max(base, tier)`. Fail-Safe und Stufen nutzen dieselbe Regel. Ein nicht numerisches `base` fällt ohne stderr mit Exit 0 auf das Stufen-Budget (F1); ein `base` über allen Stufen ist ohne Warnung gültig (F2).
- Tests decken AK1–AK5 und F1 auf Funktionsebene ab sowie AK6–AK9 E2E gegen die echte `factory.defaults.yml`, inklusive `MAX_TURNS`-Vorrang. AK10 ist durch den unveränderten Pfad für Skills ohne Staffelung abgedeckt.
- `.claude/**` läuft über den Patch-Workflow. `OWNERSHIP.md` ist nicht berührt (keine neue Datei außer Task-, Spec- und Review-Artefakten), keine Herkunftsbegriffe.

## Empfehlung
APPROVED
