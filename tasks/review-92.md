# Review: Task 92

**Runde 3** (Circuit-Breaker-Runde) – drei Runden (Logik, Code-Qualität, Architektur) gegen `git diff origin/main...HEAD`,
Schwerpunkt Rework-Commit 736ad92 (Spec, `pre-commit.sh`, `factory-lock-92-tests.sh`). Rein lesend; zusätzlich
`bash scripts/checks/tests/factory-lock-92-tests.sh` lokal ausgeführt: **141 grün / 0 rot** (34 s).

Runde 1 (0/6/23) und Runde 2 (0/4/13) stehen in der Git-Historie dieser Datei (Commits 703a97f, 736ad92). Die
4 wichtigen Findings aus Runde 2 sind am Code verifiziert:
1. Spec nennt E59: Kopf und Scope „E51–E59", eigener Scope-Punkt, neues **AK92.14**, Rückverfolgungszeile. ✓
2. Gestagtes vs. Arbeitsbaum-Lock: Test „Hash nur im Arbeitsbaum-Lock nachgezogen → Scan" (alt grün / neu rot) samt
   Gegenprobe „gestaged → Ausnahme greift"; dazu „Lock nicht gestaged → voller Scan, ohne Warnung" und „ungültiges Lock →
   Warnung + voller Scan". ✓
3. Negativtests „Index ≠ Arbeitsbaum" und „assume-unchanged" prüfen jetzt die Credential-Meldung. ✓
4. Kommentar in `pre-commit.sh` begründet das Index-Lock und grenzt Check 5a ab, statt beide gleichzusetzen. ✓

Mitgenommene Nitpicks verifiziert: Tab-Pfade verworfen (+ Mutationstest, der gegen die alte Logik rot wäre: `rätsel.md`
sortiert vor `rätsel.md\tx`, dessen Blob überschrieb `index_blob`), `hash-object --no-filters`, Rückfall-Warnung,
`cut -f2` aus `lock.tsv`, Symlink-Kommentar, `$BEISPIEL_92` statt `head -2`, Testlabels AK92.14.

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)

_(keine)_

## Nitpicks (optional)
- [ ] [docs/specs/spec-92-neuprojekt-factory-sync-init.md:138] AK92.14 steht als `[x]`, alle übrigen AKs der Spec als
  `[ ]` (Abhaken geschieht in der Task-Datei). Für Einheitlichkeit `[ ]`.
- [ ] [scripts/checks/tests/factory-lock-92-tests.sh:2-3] Kopf nennt weiter „E51–E58"; die Gruppe enthält seit dem Rework
  die E59-Tests (AK92.14). → „E51–E59".
- [ ] Aus Runde 2 offen, bewusst nach `/refactor` bzw. später (Begründung im Rework-Stand Runde 2, Git-Historie):
  `worktree_blobs` herauslösen + awk-Kommentar, doppelter jq-Filter `startswith("templates/") | not` in den Tests,
  `require_version_format` per `[[ =~ ]]` (vorbestehend), unqualifizierte `#262`/`#212` in neuen Kommentaren
  (`scripts/checks/tests/run-tests.sh:4758`, `scripts/project/tests/run-tests.sh:1575`), AK92.10/12-Tests in der
  Projekt-Suite, zwei Config-Vorlagen ohne Guard, `.DS_Store`-Hinweis zu `templates/` in NEW-PROJECT §2.

## Positives
- Die Lockerung des Inhalts-Checks (E59) ist jetzt eng und vollständig festgezurrt: jede Abweichung zwischen Index-Blob,
  Arbeitsbaum-Rohbytes und Hash aus dem **gestagten** Lock führt zum Scan, jeder Fehler ebenfalls (sichtbar gemeldet).
  Jede Verzweigung hat einen Test mit Gegenprobe, die Negativtests sind auf die Credential-Meldung isoliert.
- `--no-filters` macht den Vergleich strenger statt lockerer (CRLF-/Clean-Filter-Arbeitsbäume fallen in den Scan).
- Fehlendes Lock (Factory-Repo, kein Konsument) und ungültiges Lock sind sauber unterschieden: nur letzteres warnt.
- Spec, ADR-063 E59, OPERATING §5.5a, CHANGELOG und Task erzählen jetzt dieselbe Geschichte.

## Außerhalb des Scopes (vorbestehend, nicht in diesem PR)
- `scripts/checks/pre-commit.sh`: `git diff --cached` ohne `--no-color --no-ext-diff` (aus Runde 1; Kandidat für ein
  Issue, Sicherheitsrelevanz – bei `/security-review` entscheiden).
- `scripts/factory-sync.sh`: SIGTERM endet mit 130 statt 143 (kosmetisch).
- `templates/README.md:13` vs. NEW-PROJECT §5/§7: zwei funktionierende `start-work.sh`-Formen; beim nächsten Anfassen angleichen.
- `scripts/project/tests/run-tests.sh:196,207,618`: unqualifizierte `#262`/`#212` in Kommentaren (vor diesem PR).

## Empfehlung
APPROVED
