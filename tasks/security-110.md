# Security Review: Task 110

Geprüft: `git diff origin/main...HEAD` (19 Dateien). Im Fokus standen die Release-Wartestufe `factory-release-check.sh --self-test`,
`release.yml`, der Dispatcher `factory-self-test.sh` und die Teilmenge samt `lib/consumer-smoke.sh`.

## Kritische Findings (Blocker)
- keine

## Wichtige Findings
- [x] [Integrität der Release-Bedingung] Ein grüner Check-Run `factory-self-test` der App `github-actions` ließ sich auch
  durch einen Lauf erzeugen, der nicht von `main` stammt.
  - Beispiel ist der Head-SHA eines PR, dessen Workflow-Definition aus dem PR selbst kommt, auch aus einem Fork. Ein
    Tag auf diesen SHA hätte freigegeben, obwohl die volle Suite aus dem `main`-Workflow nie gelaufen ist.
  - **Behoben:** `require_release_commit` prüft vor jeder Abfrage zwei Bedingungen. Der Tag-Commit muss Vorfahre von
    `origin/main` sein (`git merge-base --is-ancestor`), sonst Exit 1. Fehlt der Ref, endet das Skript mit Exit 2.
  - `release.yml` checkt dafür mit `fetch-depth: 0` aus.
  - Beim Squash-Merge landet ein PR-Head-SHA nie auf `main`. Damit stammt ein grüner Lauf auf einem `main`-Commit aus dem
    Workflow, der auf `main` liegt.
  - Tests in `factory-lock-110-tests.sh`: Commit außerhalb von `main`, derselbe Commit auf `main`, fehlender Ref. Jeder
    Fall wird ohne gh-Abfrage entschieden.
  - Mutationsbeleg: Ohne den Aufruf werden 3 Tests rot.
  - Die Projekt-Suite prüft `fetch-depth: 0`. In Spec und ADR-068 E-B4 ist das als F7 nachgetragen.
  - Restrisiko: Ein Workflow auf `main` mit `checks: write` könnte einen gleichnamigen Run setzen. Dafür bräuchte es einen
    reviewten Merge auf `main`. Das liegt außerhalb dieses Angriffsmodells.

## Hinweise
- [x] [Herabstufung auf die Teilmenge] Eine eingecheckte `factory.lock` im Factory-Repo hätte den Required Check auf die
  Teilmenge reduziert.
  - **Behoben** an zwei Stellen. `require_release_commit` lehnt einen Tag-Commit mit `factory.lock` ab (Exit 1, Test
    vorhanden). Die Projekt-Suite prüft, dass im Factory-Repo keine `factory.lock` liegt.
- [x] [Temp-Verzeichnisse] Die Block-Verzeichnisse in `consumer-subset-tests.sh` lagen außerhalb des EXIT-Traps und blieben
  bei einem Abbruch liegen. Darin lag nur Fixture-Inhalt, kein Secret.
  - **Behoben:** Die 12 `mktemp -d` legen ihre Verzeichnisse jetzt unter `$TMP_CS` an, das der Trap entfernt.

## Ohne Befund geprüft
- **Injection:**
  - Der Tag wird per Regex `vX.Y.Z` validiert und kommt über `env: TAG`, nicht inline über `${{ }}`.
  - `GITHUB_REPOSITORY` und der SHA gehen nur gequotet an `gh`.
  - jq und yq bekommen ihre Werte über `env.*` bzw. `env(K)`.
  - `_gate_resolved` übergibt seine Argumente positionell.
- **Fail-closed:**
  - Eine leere Liste gilt als pending.
  - Jede Conclusion außer `success` bricht ab.
  - Ein Fehler von gh oder jq zählt nie als grün.
  - Ein unbekannter Tag oder Ref endet mit Exit 2.
  - Fehlt die gewählte Suite, endet `factory-self-test.sh` mit Exit 2 und weicht nicht auf die andere Suite aus.
- **Rechte und Token:**
  - `checks: read` ist minimal; `contents: write` gab es schon vorher.
  - `GH_TOKEN` wird nicht ausgegeben, und die weitergereichte gh-Fehlerzeile enthält kein Token.
- **Temp-Datei in `self_test_state`:** wird auf beiden Wegen entfernt.
- **Abhängigkeiten:** keine neuen (gh, jq, yq, git gab es schon).

## Ergebnis
PASSED – Fund 1 und beide Hinweise sind im PR behoben.
