# Review: Task 91

> **Runde 3** (Logik, Code-Qualität, Architektur), 2026-12-05, nach dem Rework `6cd765e`. Diese Runde hat nur den
> Rework-Diff (`git diff 6cd765e~1 6cd765e`) gelesen. Die Tests liefen in dieser Session nicht, weil die Sandbox die
> Ausführung nicht freigegeben hat; als Beleg dient die Angabe des Reworks (`factory-lock-91-tests.sh` 103 grün / 0 rot).
> Die Runden 1 und 2 samt Umsetzungsnotizen stehen in der Git-Historie (`git show b2a539c:tasks/review-91.md`,
> `git show 6cd765e:tasks/review-91.md`).
>
> **Circuit Breaker:** Dies ist die 3. Review-Runde auf denselben Code. Es wird nicht weiter iteriert. Der offene Punkt
> W1 geht zur Entscheidung an den Menschen (siehe „Empfehlung“).

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)
- [x] [scripts/lib/content-guard.sh] **W1 (seit Runde 1) ist weiter offen und wartet auf die Entscheidung des
  Menschen.** Die Env-Wert-Prüfung liefert False Positives: `NODE_ENV=development` oder `DB_HOST=localhost` blockieren
  jeden Fund, der das Wort enthält. Die Entscheidung berührt AK2.13b. Von ihr hängen auch die E-Mail-Allowlist und der
  Status „Accepted“ des ADR-063-Nachtrags ab. Optionen stehen in der Task-Datei. Kein Rework ohne diese Entscheidung.

Bestätigt behoben aus Runde 2:
- **nullglob-Restore:** `shopt -q` statt `shopt -p` + `eval`, der Zweig ist bei beiden Ausgangszuständen korrekt. Der Test
  läuft jetzt unter `set -euo pipefail` (`create-issue.sh:319-325`).
- **Kopf von `kleinfunde.md`:** Er trägt nur noch den Verweis auf „Fund-Ablage: Factory oder Projekt“. Die `#27`-Guards
  schreiben keine Kopie mehr fest. E43 ist damit vollständig erfüllt.

## Nitpicks (optional)
- [x] [scripts/lib/content-guard.sh:44] **Neu durch den Rework, ein False Negative:** Der Zweig `\#*) value=""` macht
  auch `KEY=#geheimerwert` (ohne Leerraum vor `#`) zum leeren Wert. Ein Secret, das mit `#` beginnt, wird damit nicht
  mehr geprüft. Vor dem Rework griff hier der `*`-Zweig und behielt den Wert. Ursache: `_CG_ENV_ASSIGN_RE` (Z. 19)
  verbraucht den Leerraum nach `=`, deshalb ist „Kommentar nach Leerraum“ von „Wert beginnt mit `#`“ nicht mehr zu
  unterscheiden. Vorschlag: In der Regex den Leerraum nach `=` mitfangen und `value=""` nur setzen, wenn Leerraum vor
  `#` stand; dazu einen Testfall `KEY=#…` (≥ 8 Zeichen). Das ist selten und unabhängig von W1, kann aber zusammen mit
  W1 behoben werden.
- [ ] [docs/factory/FACTORY.md:119] (optional, aus Runde 2, bewusst nicht umgesetzt) Kern-Kurzregel 7: Die Begründung
  in der Umsetzungsnotiz ist tragfähig, das bleibt so.

Weiter offen aus Runde 1 (bewusst): F8-Testlücken (→ `/test`), Überschrift „Fund-Ablage“ doppelt gepflegt (beide
Prozesse schlagen bei einer Umbenennung rot an).

**Out-of-Scope:** keine neuen Funde.

## Positives
- **Der Rework ist eng und sauber:** Beide wichtigen Punkte aus Runde 2 sind ohne Nebenwirkungen erledigt. Das `eval`
  ist weg (FS91.2).
- **`_cri_load_guard`** beseitigt die versteckte Aufruf-Reihenfolge. `_cri_guarded_field` meldet bei nicht ladbarer
  Lib jetzt `pruefung-fehlgeschlagen` statt einer leeren Kategorie.
- **Fail-closed bei unlesbarer `.env`:** `_cg_env_readable` folgt dem Lib-Kopf. Die Dateiauswahl steht an einer Stelle
  (`_cg_env_files`).
- **Tests:** Mit der Präambel `env_91` gibt es keinen hand-nachgebauten `env -u`-Aufruf mehr. `cfi_91` nimmt
  Zuweisungen nur vor `--`. Die Kommentar-Negativtests können jetzt tatsächlich rot werden.

## Umsetzung nach der Eskalation (Mensch, 2026-12-05)

- **W1:** Entscheidung des Entwicklers „nur Secret-Schlüssel" (Option B). `content-guard.sh` prüft Env-Werte nur noch für
  Schlüssel, die `CONTENT_GUARD_SECRET_KEY_RE` treffen (`TOKEN`, `SECRET`, `PASS`, `KEY`, `AUTH`, `CREDENTIAL`, `PRIVATE`,
  `DSN`, `*_URL`); `.env.sample`/`.template`/`.dist` zählen wie `.env.example` als Platzhalter. AK2.13b (Spec) und E46
  (ADR-063-Nachtrag, jetzt Accepted) angepasst. Tests zuerst rot: harmlose Schlüssel, `*_URL`, `*DSN*`, Platzhalter.
- **Nitpick `KEY=#…`:** Die Regex fängt den Leerraum nach `=` jetzt mit; nur `KEY= # …` ist leer, `KEY=#wert` bleibt Wert
  (Testfall „Wert beginnt mit #", vorher rot).
- Großschreibung ohne `${var^^}` (bash 3.2) und ohne `nocasematch` (Shell-Optionen des Aufrufers bleiben unberührt).
- Seam-Tests 108 grün / 0 rot. Das Urteil unten bleibt das von Runde 3; über diesen Stand urteilt ein neuer `/review`-Lauf.

## Empfehlung
NEEDS_REWORK

> **Eskalation an den Menschen (Circuit Breaker, Runde 3 von 3):** Der Code ist bis auf W1 reif. W1 ist kein
> Implementierungsfehler, sondern eine offene Produktentscheidung zu AK2.13b. Gebraucht wird: (a) eine Entscheidung zu W1
> (Optionen in `tasks/task-91-factory-funde-ins-factory-repo.md`) und (b) die Freigabe, W1 zusammen mit dem Nitpick
> `KEY=#…` in **einem** letzten Rework umzusetzen. Danach den Status „Accepted“ des ADR-063-Nachtrags setzen und `/test`
> starten, ohne eine weitere Review-Runde. Alternativ: W1 als eigenes Issue auslagern und diesen Stand als APPROVED werten.
