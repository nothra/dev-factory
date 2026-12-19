# Task 101: pre-push-tag-push-erlauben

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
Check 7 in `scripts/checks/pre-push.sh` bewertet künftig die Ziel-Refs des Pushs statt des aktuellen Branches. Ein reiner
Tag-Push vom Checkout auf `main` ist damit erlaubt und überspringt die Suiten. Ein Push auf `main`/`master` über
`<lokal>:main` wird dagegen neu lokal blockiert. Ein Handaufruf ohne Ref-Angaben verhält sich wie heute.
Spec: [`docs/specs/spec-101-pre-push-tag-push-erlauben.md`](../docs/specs/spec-101-pre-push-tag-push-erlauben.md)

Entscheidungen aus `/requirements` (2026-12-19):
- Reiner Tag-Push: nur die Suiten entfallen, alle übrigen Checks laufen weiter.
- Maßgeblich ist der Ziel-Ref, nicht der aktuelle Branch (schließt die Lücke `HEAD:main`).
- Handaufruf ohne Ref-Angaben: Check 7 fällt auf den aktuellen Branch zurück, wie heute.

## Akzeptanzkriterien
<!-- Wortlaut in der Spec -->
- [x] AK1 Checkout auf `main`, Push nur eines Tags → Check 7 ohne Fehler
- [x] AK2 Ziel `refs/heads/main`/`master` (auch `<lokal>:main`) → Check 7 rot, nennt den Ziel-Branch
- [x] AK3 Checkout auf `main`, Ziel ist ein anderer Branch → Check 7 grün
- [x] AK4 Mehrere Ziele, eines davon `main`/`master` → Check 7 rot
- [x] AK5 Löschen von `main`/`master` auf dem Remote → Check 7 rot
- [x] AK6 Nur Tag-Ziele (Anlegen/Löschen) → Test- und Projekt-Suite übersprungen, mit Begründung in der Ausgabe; übrige Checks laufen
- [x] AK7 Mindestens ein Branch-Ziel (auch gemischt) → Suiten laufen wie bisher
- [x] AK8 Handaufruf ohne Ref-Angaben → Check 7 wie heute (aktueller Branch), Suiten wie bisher
- [x] AK9 Handaufruf aus interaktivem Terminal wartet nicht auf Eingabe
- [x] AK10 Tests in der ausgelieferten Suite mit Mutationsbeleg
- [x] AK11 Release-Doku geprüft: Tag-Push vom Checkout auf `main` genannt oder Fehlanzeige vermerkt
- [x] AK12 Ausgelieferte Suite, Projekt-Suite und `pre-push.sh` grün

## Technische Notizen
Entscheidung: [Factory-ADR-070](../docs/factory/adr/070-pre-push-ziel-refs-statt-aktuellem-branch.md) (Proposed, bei
Umsetzung auf Accepted setzen, auch in der Index-Tabelle von `docs/factory/adr/README.md`).

Implementierungs-Hinweise für `/implement`:
1. **`scripts/install-hooks.sh`:** pre-push-Rumpf → `bash scripts/checks/pre-push.sh --hook "$@"`. Tests der Suite, die
   den Rumpf vergleichen, mitziehen.
2. **`scripts/checks/pre-push.sh`:** Ganz am Anfang `--hook` auswerten und stdin nur dann lesen (vollständig, vor Check 1).
   Eine kleine Funktion klassifiziert die Zeilen nach dem `remote ref` (ADR §2: Haupt-Branch / Tag / sonstiges /
   fehlerhaft). Ergebnis in wenigen Variablen, z. B. Liste der Haupt-Branch-Ziele, `TAGS_ONLY`, `REFS_INVALID`.
   - Check 1: bei `TAGS_ONLY` überspringen, mit Begründung in der Ausgabe.
   - Vor Check 4: `FACTORY_PUSH_TAGS_ONLY=1` exportieren, sonst `unset FACTORY_PUSH_TAGS_ONLY`.
   - Check 7: mit Ref-Angaben nach Zielen, sonst wie heute über `git rev-parse --abbrev-ref HEAD`; fehlerhafte Zeilen → rot.
   - Header-Kommentar: Aufrufvertrag (`--hook`, stdin) und das Signal für `pre-push.d/` dokumentieren.
3. **`scripts/project/checks/pre-push.d/10-project-tests.sh`:** Bei `FACTORY_PUSH_TAGS_ONLY=1` Exit 0 mit Meldung, vor
   der Container-Weiche. Test dafür in der Projekt-Suite `scripts/project/tests/run-tests.sh`.
4. **Tests (ausgelieferte Suite):** `pre-push.sh` in einer Fixture-Wurzel (Gate-Kopie, nie das echte Repo, siehe Lesson
   zu `#149`) mit `--hook` und vorbereiteten stdin-Zeilen. Ein Stub für `commands.test` und ein `pre-push.d`-Stub
   protokollieren, ob sie liefen und welchen Wert `FACTORY_PUSH_TAGS_ONLY` hatte. Fälle: AK1–AK9, fehlerhafte Zeile, leeres
   stdin mit `--hook`, geerbtes `FACTORY_PUSH_TAGS_ONLY=1` ohne Tag-Push. AK9: Handaufruf mit einem offen gehaltenen Pipe
   als stdin endet ohne Lesen (Zeitgrenze im Test).
5. **Doku:** CHANGELOG-Eintrag mit Hinweis „`bash scripts/install-hooks.sh` erneut ausführen". Die Release-Doku nennt den
   Tag-Push bisher nicht (Suche in `docs/factory/*.md`, `README.md`, `release.yml` ohne Treffer). Für AK11 also die Fehlanzeige
   vermerken oder in `OPERATING.md` beim Release-Ablauf einen Satz ergänzen.
6. Lessons laden: `docs/factory/lessons/testing.md` (Gate-Tests, Mutationsbelege, Fixtures), `guidelines/bash-gotchas.md`.

### Implementierungs-Notizen (`/implement`, 2026-12-19)
- ADR-Trigger-Check: keine neue Entscheidung, Factory-ADR-070 deckt alles ab. Status jetzt Accepted (ADR und Index).
- Tests: neue Testgruppe `scripts/checks/tests/factory-lock-101-tests.sh` (58 Tests, läuft über den Glob in `run-tests.sh`
  mit, OWNERSHIP über `scripts/checks/tests/**`). Fixture-Wurzel mit Gate-Kopie, protokollierende Stubs für
  `commands.test`, Typecheck und `pre-push.d`. Fälle: AK1–AK9, fehlerhafte Zeilen (3/5 Felder, ohne `refs/`, Leerzeile),
  `refs/notes/*`, `--hook` ohne Zeilen, geerbtes `FACTORY_PUSH_TAGS_ONLY=1`. Dazu ein E2E über echtes `git push` an ein
  Bare-Remote mit dem von `install-hooks.sh` installierten Rumpf (Tag-Push von `main` geht, `HEAD:main` kommt nicht an).
  AK9: stdin ist ein FIFO mit offenem Schreibende, Zeitgrenze 30 s.
- Projekt-Suite: drei `hook_22`-Fälle für `FACTORY_PUSH_TAGS_ONLY` im Hook `10-project-tests.sh`, davon einer mit
  docker-Stub als Beleg, dass der Skip vor der Container-Weiche greift.
- `consumer-subset-tests.sh`: der Hook-Rumpf-Test vergleicht jetzt die ganze Zeile `bash scripts/checks/pre-push.sh --hook "$@"`.
- Fehlerhafte Zeile **und** main-Ziel: Check 7 meldet beides (zwei ✗-Zeilen), kein Fallback auf den aktuellen Branch.
- **Mutationsbeleg (AK10)**, je Mutante an der echten Datei, danach zurückgesetzt:

  | # | Mutante | Ergebnis |
  |---|---|---|
  | M1 | Check 7 ignoriert die Ziel-Refs (`if false`) | 10 rot (AK2, AK4, AK5, E2E AK2) |
  | M2 | reiner Tag-Push nie erkannt (`PUSH_TAGS_ONLY=0`) | 5 rot (AK1, AK6, E2E AK6) |
  | M3 | geerbtes Signal nicht entfernt (`unset` → `:`) | 2 rot (geerbtes `FACTORY_PUSH_TAGS_ONLY`) |
  | M4 | fehlerhafte Zeilen ignoriert | 13 rot (Fehlerszenarien) |
  | M5 | stdin auch ohne `--hook` gelesen | 5 rot (AK8, AK9) |
  | M6 | Tag zählt als sonstiges Ziel | 5 rot (AK1, AK6, E2E AK6) |
  | M7 | Löschen von main/master nicht als Ziel gezählt | 2 rot (AK5) |
  | M8 | Projekt-Hook ohne Tag-Skip | 3 rot in der Projekt-Suite (#101 AK6) |

  M7 deckte eine schwache Assertion auf: „nennt den gelöschten Haupt-Branch" prüfte nur `master`, und das steht auch in
  der Grün-Meldung „kein main/master". Sie prüft jetzt `Direkter Push auf master`.
- **AK11:** Die Release-Doku nannte den Tag-Push bisher nicht (Fehlanzeige in `docs/factory/*.md`, `README.md`,
  `release.yml`). Ergänzt: `OPERATING.md` §5.5a (Absatz zur Release-Bedingung) nennt den Tag-Push vom Checkout auf `main` ohne Hilfs-Worktree und den
  nötigen `install-hooks.sh`-Lauf. Dazu `git-workflow.md` (Hook-Absatz und Hook-Tabelle) und ein CHANGELOG-Eintrag.
- **AK12:** ausgelieferte Suite über `factory-suite-gate.sh` 3771 grün / 0 rot, Projekt-Suite 526 grün / 0 rot,
  `pre-push.sh` beim Push über `factory-commit.sh`.

## Offene Fragen
- [x] Wie erfährt die Projekt-Suite in `pre-push.d/` konsumenten-neutral, dass ein reiner Tag-Push vorliegt?
  → `FACTORY_PUSH_TAGS_ONLY=1`, exportiert von `pre-push.sh` (ADR-070 §3)
- [x] Nachtrag zu Factory-ADR-029 / Factory-ADR-063 D6 nötig? → Nein, eigenes ADR-070. ADR-029 bleibt unverändert, der
  Hook-Rumpf läuft weiter über `install-hooks.sh` (ADR-042).

## Review-Findings
<!-- Wird durch /review befüllt -->
Runde 1 (`tasks/review-101.md`, NEEDS_REWORK), umgesetzt per `/implement` am 2026-12-19:
- [x] Kritisch – AK6 Skip der Projekt-Suite unsichtbar: `pre-push.sh` meldet vor Check 4 selbst
  „Projekt-Suiten (pre-push.d): übersprungen – reiner Tag-Push …"; eigene Assertion (Mutation M9 → 1 rot).
- [x] Wichtig – Tag auf nicht gepushtem Commit: in ADR-070 „Konsequenzen" als bewusster Trade-off aus Konsumentensicht
  festgehalten (Vorlage `ci.yml` ohne Tag-Trigger). Die Einschränkung auf Tags mit erreichbarem Commit bleibt nachrüstbar.
- [x] Wichtig – `OPERATING.md` §5.6 nennt `FACTORY_PUSH_TAGS_ONLY` jetzt im Vertrag für `pre-push.d/`.
- [x] Wichtig – E2E AK2 prüft zusätzlich „Direkter Push auf main".
- [x] Nits: AK5 main prüft die Meldung. Setzen/Entfernen des Signals direkt nach der Klassifikation, mit Test, dass
  `commands.test` keinen geerbten Wert sieht (Mutation M10 → 1 rot). `hook_22` entfernt `FACTORY_PUSH_TAGS_ONLY`.
  Check 7 hat einen Ausgabepfad (Handaufruf über `classify_remote_ref`). `read -r _ _ …`. Testnamen `#101 AK101.<n>` und
  `#101 ADR-070 §<n>` statt `#101 AK<n>` und `#101:`. `run_gate_101` ersetzt die zwei fast gleichen Helfer, die
  Stub-Schleife steht einmal (`gate_envs_101`). E2E-Repo über `mk_feature_repo`. Negativkontrolle für den docker-Stub in
  der Projekt-Suite. ADR-070 nennt „`--hook` ohne Zeilen" als bekannte Grenze und das leergelesene stdin.
- Offen (Out-of-Scope, braucht Freigabe): Issue „Hook-Rumpf-Drift nach Factory-Update erkennen" (`bug`, `tech-debt`).

## Refactoring-Notizen (`/refactor`, 2026-12-19)
Diff gegen `origin/main` nach der Checkliste geprüft (Naming, Funktionsgröße, Duplikate, Verschachtelung, Kommentare):
kein Änderungsbedarf. `classify_remote_ref` und `read_push_targets` sind klein und tragen eine Verantwortung, Check 7 hat
einen Ausgabepfad, die Kommentare erklären das Warum (ADR-070-Verweise). Die Review-Nits waren bereits umgesetzt.
Code unverändert, Testgruppe `factory-lock-101-tests` 63 grün / 0 rot. Funde außerhalb des Diffs: keine neuen.

## Codify-Notizen
Neue Lesson `testing.md` „Skip-Meldung eines Hooks … Signal und Wirkung trennen" + Zeile in `lessons/INDEX.md`.
Report: `tasks/codify-101.md`. Offen (braucht Freigabe): Issue „Hook-Rumpf-Drift nach Factory-Update erkennen".

## PR-Shepherd
PR-Shepherd 2026-12-19: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.

---
Branch: `fix/101-pre-push-tag-push-erlauben`
Erstellt: 2026-12-19 07:27
