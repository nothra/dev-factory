# Review: Task 110

Drei Personas (Backend/Logik, Code-Qualität, Architektur), Diff `origin/main...HEAD`, Runde 1. Ausgeführt:
`factory-lock-110-tests.sh` 49/0 und `consumer-subset-tests.sh` 201/0. Konsumenten-Simulation: nur Dateien der Seite
`factory`, dazu `factory.lock` und eine eigene Config → `factory-self-test.sh` wählt die Teilmenge, 201 grün, mit und ohne
`factory.config.yml`. Der Umzug ist per Skript gegen `origin/main` verglichen und wörtlich, Ausnahme sind die zwei Helfer in
`lib/assert-helpers.sh`.

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)

- [x] [scripts/checks/tests/consumer-subset-tests.sh:41-52] Die Prüfungen „yq installiert" und „yq = Pin aus
  `install-yq.sh`" sind auch in der vollen Suite hart, denn die Teilmenge läuft dort als Gruppe mit. Rot werden dadurch:
  der Hinweis-Job `factory-self-test-macos`, der yq nach ADR-067 §6 bewusst ungepinnt aus Homebrew holt, sowie Host-Läufe
  mit `FACTORY_FORCE_FULL_SUITE=1`. Ohne yq ist die volle Suite rot statt `skip_yq`. Spec F2 verlangt das nur beim
  Konsumenten. (3 von 3 Personas)
- [x] [scripts/checks/tests/consumer-subset-tests.sh:41-90] Für die neuen Smoke-Tests (AK4, AK5, F2) fehlt ein
  Mutationsbeleg. Es gibt keinen Test, der zeigt, dass falsche yq-Version, fehlendes yq oder eine abweichende Auflösung
  von `commands.*` rot werden (Lesson testing.md: Guard braucht Mutationsbeleg). (2 von 3)
- [x] [scripts/factory-release-check.sh:49-77] Die Wartestufe läuft bis zu 30 min ohne Ausgabe. `gh`/`jq`-Fehler werden
  verschluckt, und die Timeout-Meldung nennt die Ursache nicht, etwa einen 403 bei fehlendem `checks: read`. Fehlt `jq`,
  endet sie nach dem Timeout mit Exit 1 statt sofort mit Exit 2. (2 von 3)
- [x] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:211-212] Die Herkunftsverweise `#25`, `#431`
  und `#262` sind unqualifiziert, gemeint ist `nothra/tch-gastro-services` (Regel aus CLAUDE.md).

## Nitpicks (optional)

- [x] [docs/specs/spec-110-konsumenten-teilmenge-self-test.md] F6 verlangt für das Intervall eine „positive ganze Zahl",
  Code und Tests erlauben aber 0. Die Spec sollte „≥ 0" sagen. Außerdem sind die zitierten Abschnittstitel verkürzt und nicht qualifiziert.
- [x] [scripts/checks/tests/consumer-subset-tests.sh:86-90] Der Kommentar sagt „Override gewinnt, auch mit leerem
  Wert", ungetestet. Da alle Defaults leer sind, ist der `has()`-Zweig nicht diskriminiert.
- [x] [scripts/checks/tests/consumer-subset-tests.sh:76] Die Schlüsselliste `commands.*` ist hart kodiert. AK4 verlangt
  „jeder gesetzte Wert".
- [x] [scripts/checks/tests/consumer-subset-tests.sh:47] Ein yq ohne `v`-Präfix meldet „Ist: keins". Die rohe Ausgabe nennen.
- [x] [scripts/checks/tests/consumer-subset-tests.sh:45] Die Prüfung „bash ≥ 3.2" kann praktisch nie rot werden. Als Protokoll kennzeichnen.
- [x] [scripts/checks/tests/factory-lock-110-tests.sh:211] Der Kommentar „Leer gilt wie nicht gesetzt" hat keinen Testfall.
- [x] [scripts/checks/tests/factory-lock-110-tests.sh:142] `runs_110` schreibt implizit in die globale `G_110`.
- [x] [scripts/checks/tests/consumer-subset-tests.sh:18,35] Die Infrastruktur-Variablen tragen das Issue-Suffix `_110`.
- [x] [scripts/checks/tests/run-tests.sh:4249] Der Kommentar verweist auf `ih_repo()` „im #262-Abschnitt". Der steht jetzt in der Teilmenge.
- [x] [docs/factory/OPERATING.md:643] „(Teilmenge, 5.5a)" statt „§5.5a".
- [x] [consumer-subset-tests.sh, factory-lock-110-tests.sh, letzte Zeile] Am Ende steht `test_group_finish` statt `test_group_finish; exit $?` wie in den übrigen Gruppen.
- [x] [scripts/checks/factory-self-test.sh] Modus 100644. Die übrigen `scripts/checks/*.sh` sind 100755.
- Bewusst nicht geändert:
  - `per_page=100` ohne Paginierung: erst ab über 100 gleichnamigen Läufen auf einem Commit relevant.
  - Der Drift-Guard prüft nur Überschriften. Das reicht für AK2/AK3.
  - Rein statische Prüfungen in den umgezogenen Abschnitten (N5 Architektur): durch E-B2 „unverändert umziehen" gedeckt.
    Ein späteres Ausdünnen bliebe eine eigene Entscheidung.

## Positives

- Der Drift-Guard folgt der Lesson. Die Soll-Liste ist im Test festgeschrieben, und jede Seite hat einen Mutationsbeleg:
  zusätzlicher Abschnitt, fehlender Abschnitt, Abschnitt doppelt, Gruppenstart fehlt, Datei fehlt.
- Die Release-Wartestufe ist fail-closed. Der App-Filter und „höchste ID" sind in beide Richtungen belegt. Das Fake-gh
  nutzt nur Builtins und protokolliert argv.
- `factory-self-test.sh` ist minimal, fail-closed und reicht den Exit-Code per `exec` durch.
- Die Nahtstellen in `run-tests.sh` sind sauber: `DEFAULTS`, `GATE_LIB_431`, `unset` an der alten Stelle,
  `SHIPPED_TESTS_28`, #265/AK-A6 umgestellt.
- Die Schichtung nach ADR-064 D6 ist eingehalten. Die `release.yml`-Prüfungen stehen in der Projekt-Suite, die Teilmenge
  liest nur `factory.defaults.yml` und `factory.config.yml`.

Out of Scope: `OWNERSHIP.md` beschreibt `ci.yml` nur mit dem Job `lint`. `docs/project/kleinfunde.md` gibt es nicht, und die
Datei wird ohnehin angefasst, deshalb hier gleich mitbehoben (Kleinfund-Regel: mitnehmen, wenn die Datei sowieso angefasst wird).

## Rework Runde 1 (behoben)

- yq-Pin und „yq fehlt" sind nur beim Konsumenten (`factory.lock`) eine Assertion, sonst ein Hinweis (`smoke_report`).
  ADR-068 E-B2, AK5 und F2 der Spec sind entsprechend geschärft. Die bash-Version wird nur protokolliert.
- Die Smoke-Prüfungen liegen jetzt in `scripts/checks/tests/lib/consumer-smoke.sh`. Mutationsbelege in
  `factory-lock-110-tests.sh`:
  - Fake-yq gepinnt, alt und ohne `v`
  - yq fehlt, Pin fehlt
  - Fake-`gate-config.sh` löst falsch auf bzw. lädt nicht
  - leerer Override gegen einen nicht leeren Default, zusätzlicher Schlüssel
  - `smoke_report` streng und nicht streng
  Die `commands`-Schlüssel kommen aus Defaults ∪ Config.
- Wartestufe: eine Zeile je Versuch auf stderr, die letzte Ursache in der Abschlussmeldung. `gh` und `jq` werden vorab
  geprüft (Exit 2). Tests: 403-Ursache, „Versuch 3/3", kein JSON, ohne jq (auf die Meldung isoliert), leerer Wert = Default.
- Verweise in ADR-068 qualifiziert, Spec-Titel qualifiziert, F6 „Intervall ≥ 0", Kommentar zu `ih_repo` aktualisiert,
  `§5.5a`, `test_group_finish; exit $?`, Modus 100755 für `factory-self-test.sh`, Variablen-Suffix `_CS` in der Teilmenge.
- Volle Suite im Container 3669/0, Projekt-Suite 519/0.

## Runde 2 (Nachprüfung, eine Persona-übergreifende Prüfung)

Alle Findings aus Runde 1 sind laut Nachprüfung behoben, belegt mit Mutationsproben an einer Kopie. Neu gefunden und behoben:

- [x] [scripts/checks/tests/factory-lock-110-tests.sh] (wichtig) Der Beleg „Abschlussmeldung nennt die Ursache" war nicht
  diskriminierend: Das Fake-gh schrieb Fehler auf stdout, das echte gh schreibt sie auf stderr. Jetzt schreibt das Fake-gh
  bei Exit ≠ 0 nach stderr. Mutationsprobe `2>"$err"` → `2>/dev/null`: 1 rot.
- [x] [scripts/checks/tests/consumer-subset-tests.sh:41] Die Strenge „nur mit factory.lock" hatte keinen Beleg. Sie kommt jetzt
  aus `consumer_run` (lib), mit Test für beide Zustände und Verdrahtungs-Assert in der Teilmenge.
- [x] [scripts/factory-release-check.sh] `2>&1` mischte eine gh-Warnung auf dem Erfolgsweg ins JSON. stderr steht jetzt in
  einer eigenen Temp-Datei, Test: Warnung bei Exit 0 → grün.
- [x] [scripts/checks/tests/lib/consumer-smoke.sh] `commands`-Schlüssel mit Sonderzeichen wären als yq-Ausdruck gelesen
  worden. Jetzt über `env(K)`.

## Empfehlung
APPROVED
