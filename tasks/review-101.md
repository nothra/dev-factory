# Review: Task 101

Runde 2, Stand `25e6d3d`, drei Runden: Logik, Code-Qualität, Architektur. Runde 1 (Stand `b90157a`) endete mit NEEDS_REWORK;
ihre Findings stehen umgesetzt in der Task-Datei unter „Review-Findings". Alle Runde-1-Findings sind behoben:

- kritisch: AK6-Skip-Meldung
- wichtig: Trade-off im ADR, Vertrag in §5.6, E2E-Assertion AK2
- alle Nits

Zeilenangaben sind gegen den Branch geprüft.

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)
- [ ] [scripts/checks/pre-push.sh:157, scripts/checks/tests/factory-lock-101-tests.sh:89] **Die neue Skip-Zeile behauptet in jedem Konsumenten, die Projekt-Suiten seien übersprungen.**
  - Die Zeile „Projekt-Suiten (pre-push.d): übersprungen – reiner Tag-Push …" erscheint bei jedem reinen Tag-Push. Das gilt auch, wenn kein Skript in `pre-push.d/` das Signal auswertet oder es gar kein `pre-push.d/` gibt.
  - Bestehende Konsumenten-Skripte kennen `FACTORY_PUSH_TAGS_ONLY` nicht. Ihre Suite läuft also, und die Ausgabe sagt das Gegenteil.
  - Die eigene Fixture zeigt den Widerspruch: `10-protokoll.sh` ignoriert das Signal und läuft (Z. 87 erwartet `projekt-check:1`). Z. 89 zementiert trotzdem „übersprungen".
  - Im Factory-Repo stimmt die Aussage, weil `10-project-tests.sh` das Signal auswertet. AK6 ist hier also erfüllt.
  - Vorschlag: Signal und Wirkung trennen, z. B. „Projekt-Checks (pre-push.d) erhalten FACTORY_PUSH_TAGS_ONLY=1 – Suiten-Skripte, die es auswerten, überspringen". Die Assertion Z. 89 entsprechend anpassen.
  - Reine Textänderung: blockiert die Freigabe nicht, sollte aber vor dem PR erledigt sein.

## Nitpicks (optional)
- [ ] [scripts/checks/pre-push.sh:90,92, scripts/project/checks/pre-push.d/10-project-tests.sh:25] Kommentar und Meldung „kein neuer Code" sind absolut formuliert. ADR-070 (Konsequenzen) hält aber fest: Ein Tag auf einem nicht gepushten Commit überträgt diesen Commit. Vorschlag: „den getaggten Stand prüft CI" bzw. ein Verweis auf den Trade-off.
- [ ] [docs/factory/adr/070-pre-push-ziel-refs-statt-aktuellem-branch.md:64-65] §3 sagt „entfernt einen geerbten Wert vor den Projekt-Checks". Code (`pre-push.sh:75-81`), Skriptkopf, OPERATING §5.6 und der Test `factory-lock-101-tests.sh:163-166` entfernen ihn schon vor Check 1. Die ADR sollte den getesteten Vertrag nennen: „vor allen Checks, auch `commands.test`".
- [ ] [CHANGELOG.md:28-34] Der Eintrag nennt für Konsumenten nur „`install-hooks.sh` erneut ausführen". Er sollte auch den Trade-off nennen, mit Verweis auf ADR-070: Ein Tag auf einem lokalen Commit überträgt diesen ohne lokale Suite, und die `ci.yml`-Vorlage hat keinen Tag-Trigger. Außerdem führt der Eintrag eine neue Schnittstelle ein (`FACTORY_PUSH_TAGS_ONLY`, neuer Hook-Rumpf). „Geändert" wäre deshalb passender als „Behoben".
- [ ] [scripts/project/tests/run-tests.sh:677-689] Die Testnamen lauten `"#101 AK6: …"`, in der ausgelieferten Gruppe dagegen `"#101 AK101.6: …"`. Die Begründung aus Runde 1 (Abgrenzung von `"#101: …"`) gilt hier auch. Bitte angleichen.
- [ ] [scripts/checks/tests/factory-lock-101-tests.sh:132-160] Die Gruppen „Fehlerszenario" und „ADR-070 §2/§3" haben kein einheitliches Präfix. Nur der fehlende Doppelpunkt grenzt sie von den Ursprungs-Tests `"#101: …"` ab.
- [ ] [scripts/checks/tests/factory-lock-101-tests.sh:203-207] Der Fixture-Aufbau ist doppelt: `cp` von `pre-push.sh`, `gate-config.sh` und `factory.defaults.yml` steht schon in Z. 29-32. Ein Helfer `copy_gate_101 <wurzel>` hält neue Abhängigkeiten von `pre-push.sh` an einer Stelle.
- [ ] [scripts/checks/pre-push.sh:51] Kein Test deckt `|| [ -n "$line" ]` ab (letzte Zeile ohne Newline), alle Eingaben enden auf `$'\n'`. Entweder einen Fall ohne abschließendes Newline ergänzen oder den Zusatz streichen; git sendet immer ein Newline.
- [ ] [scripts/checks/tests/factory-lock-101-tests.sh:208,234] Die E2E-Isolation setzt `GIT_CONFIG_GLOBAL`/`GIT_CONFIG_NOSYSTEM` per `export`/`unset` für den restlichen Prozess. Der bestehende Stil (`run-tests.sh:4322-4329`) setzt die Variablen als Präfix je Aufruf. Das `unset` entfernt außerdem einen von außen gesetzten Wert.

## Positives
- Alle Runde-1-Findings sind sauber umgesetzt:
  - Das Signal wird direkt nach der Klassifikation gesetzt bzw. entfernt. Der Test `test-suite:unset` belegt das schon für Check 1.
  - Check 7 klassifiziert Hook- und Handaufruf über dieselbe `classify_remote_ref` und hat einen einzigen Ausgabepfad.
  - `read -r _ _ …` macht sichtbar, dass nur der `remote ref` zählt.
- Die Edge Cases sind fail-closed und nachvollziehbar:
  - Leerzeile oder Zeile aus Leerzeichen ist rot.
  - Eine fehlerhafte Zeile zusammen mit einem `main`-Ziel ergibt zwei rote Meldungen und keine grüne.
  - `--hook` ohne Zeilen fällt auf den Handaufruf zurück und entfernt das geerbte Signal.
  - Detached HEAD beim Handaufruf verhält sich wie bisher.
  - Ein Hook-Aufruf mit Zeilen ruft `git rev-parse` nicht auf.
- Die Tests sind stärker als in Runde 1:
  - Negativkontrolle zur Container-Weiche in der Projekt-Suite.
  - Die E2E-Assertion prüft die Check-7-Meldung.
  - AK5 `main` prüft die Meldung.
  - `run_gate_101`/`gate_envs_101` und `mk_feature_repo` statt Duplikaten.
  - Bash 3.2 kompatibel, mit Aufräumen per `trap` und FIFO-Zeitgrenze.
  - `factory-lock-101-tests.sh` läuft allein grün (63/0).
- Die Architektur ist konsistent:
  - ADR-070 ist Accepted samt Index und ADR-Liste und passt zu ADR-029, -042, -047 und -064 D6.
  - `ownership-check.sh` ist grün.
  - Es gibt keine Herkunftsbegriffe, und die ausgelieferte Testgruppe setzt nichts Repo-Spezifisches voraus.
  - OPERATING §5.5a/§5.6, `git-workflow.md` und CHANGELOG passen zum Code.
- ADR-070 benennt die Trade-offs ehrlich: Konsumenten ohne Tag-CI, die „Everything up-to-date"-Grenze, stdin-EOF und `factory-suite-gate.sh` (#51).

## Out-of-Scope
- **Issue (Schritt A), weiter offen:** „Hook-Rumpf-Drift nach Factory-Update erkennen" (`bug`, `tech-debt`), Begründung siehe Runde 1. Es wurde in dieser Session nicht angelegt, die Anlage braucht die Freigabe des Menschen.

## Empfehlung
APPROVED
