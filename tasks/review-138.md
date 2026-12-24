# Review: Task 138

> Runde 3. Geprüfter Stand: der nicht committete Arbeitsstand gegen `origin/main`, dazu der noch nicht angewendete Patch
> `tasks/patch-138.diff` (Änderungen unter `.claude/**`). Seit dem Report aus Runde 2 (13:16) hat sich am Code nichts
> geändert: die jüngste Änderung an Patch, Task-Datei und Guard-Gruppe ist älter (13:10–13:12). Alle drei Perspektiven
> haben nur gelesen, `git apply` und die Suite waren für sie nicht freigegeben.
>
> **Circuit Breaker (3. Review auf denselben Code):** keine weitere Iteration. Eskalation an den Menschen. Ungelöst ist
> der Konflikt um AK11: Den grünen Lauf und die Mutationsbelege gegen den gepatchten Stand kann nur erbringen, wer
> `git apply tasks/patch-138.diff` ausführen darf. Agenten ist das gesperrt (`.claude/**`). Die übrigen Wichtig-Funde aus
> Runde 2 sind weiter offen, weil seitdem kein Rework lief.

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)
- [ ] [logik, qualitaet] `tasks/task-138-ausfuehrungsklassen-nachschaerfen.md:97-102` / `scripts/checks/tests/factory-lock-134-tests.sh:411-622` – AK11 ist nicht erfüllt. Es fehlen der grüne Lauf von `factory-lock-134-tests.sh` mit angewendetem Patch und je `.claude`-Guard eine Mutation gegen den gepatchten Stand. Bisher gibt es Mutationsbelege nur für Guards außerhalb von `.claude`. Die `.claude`-Guards waren vor dem Patch rot, weil der neue Text fehlte. Daraus folgt nicht, dass sie eine Abweichung vom neuen Wortlaut erkennen. Die Perspektive logik hat jeden Präsenz-Anker beim Lesen im Patch-Text gefunden, konnte das aber nicht ausführen. Priorität Wichtig: Die Spec verlangt den Beleg als AK, und ohne ihn ist der Merge blockiert. Das ist der Gegenstand der Eskalation.
- [ ] [architektur] `docs/factory/FACTORY.md:127`, `docs/factory/adr/072-ausfuehrungsklasse-unabhaengig-fuer-test.md:45-52`, `docs/factory/adr/071-skills-in-isolierten-sub-agenten.md:181-183` – Das Präfix `factory-` deckt jetzt zwei Klassen mit gegensätzlicher Tool-Grenze ab. Die immer geladene Definition „**isoliert** = eigene Agent-Definition `.claude/agents/factory-*.md` ohne `Edit`/`Write`“ trifft nach dem Patch auch `factory-test.md`, das `Edit`/`Write` hat. Dazu kommt: ADR-071 sieht für #136 einen Hook vor, „der für `factory-*`-Agenten nur lesende Befehle zulässt“. So umgesetzt, könnte `factory-test` weder Tests ausführen noch committen. ADR-072 E2 begründet das gemeinsame Präfix nur mit der Ownership-Abdeckung. Lösung: In FACTORY.md die isolierten Definitionen ausdrücklich nennen (`factory-review-*.md`, `factory-security.md`). In ADR-072 festhalten, dass das Präfix nur die Auslieferung markiert und #136 seine Grenze an der Agent-Liste festmacht, nicht am Präfix. (FACTORY.md:127 und ADR-071:183 nachgeprüft; schon in Runde 2 gemeldet.)

## Nitpicks (optional)
- [ ] [logik] `tasks/patch-138.diff:110-111` (`.claude/commands/test.md` → „Nachweis und Abschluss“) – Die abschließende Bedingungsliste für den Haken `Tests vollständig` nennt die Coverage-Schwelle nicht, obwohl `## Output` (Patch Z. 122) „Coverage ≥ Schwelle“ verlangt. In Runde 2 stand dieser Fund als Wichtig. Hier gilt die niedrigere Stufe der Perspektive, die ihn diesmal meldet. Er ist weiter offen. (Wortlaut nachgeprüft.)
- [ ] [logik] `docs/factory/adr/072-ausfuehrungsklasse-unabhaengig-fuer-test.md:81` (ebenso `scripts/checks/tests/factory-lock-134-tests.sh:478`) – Das Nachweis-Muster zählt in der ganzen Task-Datei, nicht nur im Abschnitt `## Testunabhängigkeit`. Für das Gate (#137) sollte es auf den Abschnitt begrenzt sein.
- [ ] [architektur] `tasks/patch-138.diff:127-137` (`test.md` → „Regeln“) – „Schlägt ein Test fehl, der vorher grün war: sofort eskalieren“ richtet sich an `factory-test`. Der darf nicht eskalieren, sondern gibt den Punkt zurück. Die Regel an den Aufrufer richten.
- [ ] [logik] `tasks/patch-138.diff:139-144` (`test.md` → „Stage 3“) – Der erste Stage-3-Punkt lässt „diesen Schritt“ den Interrupt selbst auslösen. Erst der zweite Punkt sagt, dass das der Aufrufer tut. Den ersten Punkt direkt an den aufrufenden Agenten richten.
- [ ] [logik] `tasks/patch-138.diff:77-79` – Der Diff-Befehl für `factory-test` ist auf `origin/main...HEAD` festgelegt. Hat `/implement` noch nicht committet, fehlt die Implementierung im Diff, und `test.md` sagt nicht, was dann gilt.
- [ ] [architektur] `docs/factory/adr/071-skills-in-isolierten-sub-agenten.md:172-174` – Die Konsequenzen sagen weiter, dass `implement.md`, `bug-fix.md` und `test.md` an den Standard-Sub-Agenten delegieren. Ein Halbsatz „(für `implement`, `bug-fix`, `test` abgelöst durch Factory-ADR-072)“ würde genügen. (Nachgeprüft.)
- [ ] [architektur] `docs/factory/adr/071-skills-in-isolierten-sub-agenten.md:53-54` – D2 spricht von „vier Definitionen“, mit `factory-test.md` sind es fünf. Ein Verweis direkt an D2 wie bei D1. (Nachgeprüft.)
- [ ] [architektur] `docs/factory/adr/README.md:131` – Der Index-Titel weicht von der H1 von ADR-072 ab. (Schon in Runde 2.)
- [ ] [architektur] `tasks/task-138-ausfuehrungsklassen-nachschaerfen.md:36` – „(Proposed, beim Umsetzen auf `Accepted`)“ ist überholt, ADR und Index stehen auf `Accepted`. (Nachgeprüft.)
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-134-tests.sh:603-605` – `flat_or_empty_134 "$PERSONAS_134/testing-agent.md"` wird neu berechnet, obwohl der Wert in `testing_persona_flat_138` steht.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-134-tests.sh:399, 409` – Ein ganzer Satz von rund 200 Zeichen als Anker. Besser wenige Kernbegriffe in getrennten Assertions; die rote Assertion nennt dann die fehlende Bedingung.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-134-tests.sh` (`without_model_138`) – Gibt auch für eine Datei ohne Frontmatter 0 zurück. Der Kommentar verspricht mehr, als die Funktion prüft. Harmlos, weil AK1 Name und Tools getrennt prüft.
- [ ] [qualitaet] `scripts/checks/tests/factory-lock-134-tests.sh` (`write_review_138`) – In beiden Fixtures fehlt der Nitpick-Zeile die Perspektiven-Angabe. Mit Angabe wäre die Fixture „mit Angabe“ vollständig.
- [ ] [qualitaet] `docs/factory/agents/coding-agent.md:117-118` – „übergeben dir … der Agent der Session nimmt diese Rolle selbst ein“ wechselt von „dir“ in die dritte Person. Den Wortlaut von `implement.md` übernehmen.
- [ ] [qualitaet, architektur] `scripts/checks/tests/factory-lock-134-tests.sh:1-8` – Die #138-Guards stehen in der Gruppe zu #134, gemischte Präfixe `_134`/`_138`. Bewusst so entschieden (N6 aus Runde 1), hier nur vermerkt.

## Positives
- Die Klassen sind trennscharf begründet: isoliert schützt ein Urteil, unabhängig trennt Autor und Tester, delegiert spart Kontext, in der Session behält die Sicht. ADR-072 ist ein Folge-ADR, ADR-071 bleibt unverändert. E3 zählt die Eingangskanäle des Test-Agenten einzeln auf. (architektur)
- Die Aufgaben sind sauber verteilt: Der Sub-Agent liefert nur zurück. Nachweis, Haken, Interrupt und Ablage von Funden übernimmt der Aufrufer, den Nachweis gibt es auch für unvollständige Läufe. (logik)
- AK8 ist am echten Code belegt: `count_section_items` wird aus `run-pipeline.sh` gezogen, nicht dupliziert. `shell_function_138` bricht fail-closed ab, mit eigenem Negativ-Fixture. (alle drei)
- Die Prüfmuster für Nachweis und Perspektive haben breite Positiv- und Negativ-Fixtures: Platzhalter, Groß-/Kleinschreibung, Reihenfolge, Wiederholung, fehlendes Leerzeichen. (logik, qualitaet)
- Die Klassen-Zuordnung stimmt überein in ADR-072 E1, FACTORY.md, Personas und den Skill-Texten im Patch, und der AK9-Guard sichert das ab. Die Ownership ist über den bestehenden Glob gepflegt. `testing-agent.md` sagt ehrlich, dass allein die Anweisung den Produktionscode schützt. (architektur, qualitaet)
- Die Hunk-Header und Kontextzeilen des Patches stimmen mit dem Stand von `test.md` und `review.md` überein, nachgezählt von Hand. (logik)

## Empfehlung
NEEDS_REWORK
