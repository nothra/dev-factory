# Review: Task 112

## Kritische Findings (müssen behoben werden)
- [ ] factory.config.yml.example:37-50 – AK12 ist nicht erfüllt: Die Datei ist ungeändert, obwohl sie im Scope steht. Der Kommentar bei `max_turns` (Z. 48) sagt weiter „unterhalb mid.from gilt max_turns (Basis), ab mid.from gilt mid.max_turns". Das ist nach #112 falsch (`max(max_turns, Stufe)`). Das Beispiel „implement enger deckeln (Basis 20 → 10)" (Z. 41) sagt nicht, dass es nur kleine Tasks betrifft. Die Spec verlangt das ausdrücklich. Außerdem fehlen dort „Untergrenze, keine Obergrenze (80)" und der Hinweis auf `MAX_TURNS` bzw. `max_turns_by_size.*.max_turns`.

## Wichtige Findings (sollten behoben werden)
- [ ] tasks/task-112-*.md – Keine Status-Haken und keine AK-Checkboxen gesetzt. Das ist erst am Ende der Pipeline fällig, nicht jetzt zu beheben. Hier nur zur Erinnerung.
- [ ] (Nachweis) AK11: Der Mutationsbeleg (Maximum-Bildung entfernen → AK1, AK6/AK7 rot) ist im Diff nicht belegt. Er muss in den PR-Text, sonst bleibt AK11 offen. Die Tests sind dafür geeignet: AK1 prüft 80 bei jeder Größe, AK6/AK7 laufen gegen die echte `factory.defaults.yml`.
- [ ] (Verifikation) Ich habe `git apply --check tasks/patch-112.diff` nicht ausführen können (Freigabe fehlte). Vor dem Hand-Off an den Menschen prüfen, dass der Patch sauber anwendbar ist. Er sollte außerdem die Zeilenumbruchlänge einhalten. Die Zeile „Aktuelle Werte aus den Defaults zeigen, nicht von hier übernehmen. Jede Grenze …" ist sehr lang.

## Nitpicks (optional)
- [ ] scripts/lib/tier-select.sh `select_max_turns` – Der `else`-Zweig druckt `$base` ohne Untergrenzen-Hilfsfunktion. Das ist korrekt (base ist per Definition die Untergrenze). Ein kurzer Kommentar „base unverändert" würde die Asymmetrie zu den anderen Zweigen erklären.
- [ ] scripts/checks/tests/run-tests.sh (E2E-Schleife #112) – Die Fallbezeichner `"18:AK7 (18 AK)"` sind uneinheitlich. Das ist Kosmetik.

## Positives
- Die Logik ist minimal und korrekt: Die Hilfsfunktion `_max_turns_floor` kapselt `max(base, tier)`. Nicht numerisches `base` fällt ohne stderr auf das Stufen-Budget zurück (F1). Die Fail-Safe-Zweige nutzen dieselbe Regel, kein Duplikat.
- Die Tests decken AK1–AK5, F1 und die E2E-Fälle AK6–AK9 ab, auch gegen die echte `factory.defaults.yml`. Die Defaults-Fälle (AK2/AK8) bleiben unverändert.
- ADR-065-Nachtrag (Entscheidung, abgelehnte Variante 2 mit Grund, geänderte Regel §2), CHANGELOG-Eintrag unter `Behoben` mit Hinweis „Für Konsumenten zu tun: nichts", OPERATING.md, defaults-Kommentar und Kopfkommentar sind konsistent: Grundbudget und Untergrenze, Obergrenze 80, `MAX_TURNS`.
- `.claude/**` wird korrekt per Patch-Workflow behandelt (`tasks/patch-112.diff`), nicht direkt geschrieben.
- Keine Verstöße gegen die Projektregeln: keine neue getrackte Datei außer `tasks/`, keine projektspezifischen Begriffe, Referenzen unqualifiziert (eigenes Repo).

## Empfehlung
NEEDS_REWORK
