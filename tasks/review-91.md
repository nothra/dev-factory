# Review: Task 91

> **Runde 4 (nach Eskalation)**, 2026-12-05, Stand `d11ec54`. Der Mensch hat nach dem Circuit Breaker (Runde 3) W1
> entschieden (Q5, Option B) und einen letzten Rework freigegeben; dieses Urteil über den Rework `7a54f99` hat er
> ausdrücklich einem neuen `/review`-Lauf übertragen. Gelesen: `git diff 6cd765e 7a54f99` (Code, Tests, Spec, ADR) plus
> der Gesamt-Diff auf Drift der neuen Regel. Seam-Tests in dieser Session gelaufen: `factory-lock-91-tests.sh`
> **108 grün / 0 rot**. Mutationsproben (Mindestlänge, Großschreibung) analytisch, da die Ausführung in Kopien nicht
> freigegeben war. Runden 1–3: `git show b2a539c:tasks/review-91.md`, `git show 6cd765e:tasks/review-91.md`,
> `git show 7a54f99:tasks/review-91.md` (Runde 3 samt Umsetzung nach der Eskalation).

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)
- [ ] [scripts/checks/tests/factory-lock-91-tests.sh:204-205,222] **Der Test „Werte aus .env.example und Werte < 8
  Zeichen lösen keine Ablehnung aus" beweist seit dem Rework nichts mehr.** Seine Fixture nutzt `KURZ=abc` und
  `BEISPIEL=beispielwert99`. Beide Schlüssel tragen keinen Secret-Namen, also greift jetzt schon der Schlüssel-Filter.
  `.env.example` deckt der neue Platzhalter-Test (Z. 269-274) ab. Die **Mindestlänge** prüft dagegen kein Test mehr mit
  einem Secret-Schlüssel: Die Mutation `CONTENT_GUARD_MIN_ENV_VALUE=1` bliebe grün, weil alle Secret-Werte in den
  Fixtures ≥ 8 Zeichen haben. Vorschlag: `KURZ_TOKEN=abc` und `BEISPIEL_TOKEN=beispielwert99` setzen, dann trägt der
  Testname wieder. Zuständig ist **`/test`** (Testlücke, kein Fehler im Produktionscode).

## Nitpicks (optional)
- [ ] [scripts/lib/content-guard.sh:58-64] Laut AK2.13b und Kommentar ist die Großschreibung beim Schlüssel egal, aber
  kein Test nutzt einen kleingeschriebenen Schlüssel. Die Mutation `upper="$1"` (ohne `tr`) bliebe grün. Ein Fall
  `api_token=…` gehört zu `/test`.
- [ ] [scripts/lib/content-guard.sh:21] `_URL$` trifft auch harmlose Werte wie `APP_URL=http://localhost:3000`, die
  W1-Klasse von Fehlalarmen kommt also in kleinerem Umfang zurück. So ist es entschieden (Q5 nennt `_URL`), kein
  Handlungsbedarf. Falls es in Konsumenten stört: später als eigenes Issue.
- [ ] [CHANGELOG.md, Eintrag #91] „Werte aus `.env`-Dateien" ist seit Q5 zu breit. Genauer: „Werte von
  Secret-Schlüsseln aus `.env`-Dateien".
- [ ] [docs/specs/spec-91-factory-funde-ins-factory-repo.md:153] Q5 steht zwischen Q2 und Q3. Besser wäre die
  Reihenfolge Q1–Q5.

Weiter bewusst offen aus früheren Runden: F8-Testlücken (→ `/test`), Kern-Kurzregel 7 in `FACTORY.md` (Begründung
tragfähig).

**Out-of-Scope:** keine neuen Funde.

## Positives
- **W1 setzt die Entscheidung genau um:** Die Liste in `CONTENT_GUARD_SECRET_KEY_RE` stimmt Wort für Wort mit AK2.13b und
  E46 überein. Die Platzhalter-Dateien stehen an genau einer Stelle (`_cg_env_files`), und Spec, ADR und Lib-Kopf sind
  deckungsgleich.
- **Nitpick `KEY=#…` sauber gelöst:** `_CG_ENV_ASSIGN_RE` fängt jetzt den Leerraum nach `=` mit, deshalb lässt sich
  „Kommentar nach Leerraum" (`KEY= # x` → leer) von „Wert beginnt mit `#`" unterscheiden. Für beide Fälle gibt es
  Tests, die rot werden können.
- **Sicherheitseigenschaften erhalten:** `_cg_secret_key` gibt nur den Schlüssel an `tr`, nie den Wert. Der Wert bleibt
  in Builtins und läuft per Prozess-Substitution an `grep -F`. `nocasematch` und `${var^^}` sind bewusst vermieden
  (Shell-Optionen des Aufrufers, bash 3.2).
- **Tests zuerst:** Die neuen Fälle (harmlose Schlüssel, `*_URL`, `*DSN*`, `#`-Wert, vier Platzhalter) decken jeden Zweig
  der Änderung ab, und der Negativfall „harmlose Schlüssel" belegt die Absicht von Q5 direkt.
- **ADR-063-Nachtrag ist Accepted,** Q5 ist in der Spec nachvollziehbar festgehalten.

## Empfehlung
APPROVED

> Begründung: Kein kritisches Finding. Das einzige wichtige Finding ist eine Testlücke, die der Rework verursacht hat
> (zwei Zeilen Fixture). Genau dafür ist der nächste Pipeline-Schritt **`/test`** da („Test-Suite vervollständigen").
> Eine weitere Review↔Implement-Iteration nach dem Circuit Breaker ist dafür nicht gerechtfertigt. `/test` übernimmt das
> wichtige Finding und den Nitpick zur Großschreibung.
