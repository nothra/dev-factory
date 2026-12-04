# Review: Task 87

> Drei Runden (Logik, Code-Qualität, Architektur) als getrennte Sub-Agenten mit Lesezugriff, parallel statt nacheinander
> gestartet (unabhängige Fragestellungen, gleiche Eingabe: `git diff origin/main...HEAD` auf `8c6e6c0`). Runde 1 hat die
> Blöcke #63/#87 zusätzlich unter macOS-bash 3.2.57 (3×) und im Linux-Container mit bash 5.2.21 (5×) laufen lassen:
> jeweils `PASS=52 FAIL=0`, Mutation „ohne EXIT-Trap" → 5 rot.

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)

- [x] `scripts/checks/tests/run-tests.sh` (AK3, Lock-Modus) – Der Testname „Lock-Modus, mktemp scheitert → Exit 2"
  verspricht den `WORK_DIR`-Pfad, trifft aber dasselbe `make_temp` für `TRACKED_RAW` wie der Tabellenfall
  (`lock_mode` liest die Pfadliste vor `lock_open_workspace`); ohne stderr-Prüfung. (Runde 2) → behoben: eigenes
  `mktemp`, das nur bei `-d` scheitert, trifft `WORK_DIR` gezielt; stderr geprüft.

## Nitpicks (optional)

- [x] `run-tests.sh` (AK1) – Lock-Modus nur mit Exit 0; Exit 1 (Fund nach `lock_open_workspace`) fehlt. (Runden 1, 2, 3)
  → Fall „Lock-Pfad nicht getrackt" ergänzt.
- [x] `run-tests.sh` (AK1/AK2) – Prüfmuster `assert_true "$([ "$(tmp_left_87 …)" -eq 0 ] …)"` fünffach, ohne Diagnose; ein
  `TMPDIR` für drei Läufe. (Runde 2) → Helfer `assert_tmp_clean_87` nennt die Reste; frisches `TMPDIR` je Fall.
- [x] `run-tests.sh` (AK2) – festes `sleep 1` im vorgeschalteten git: unter Last falsch rot. (Runden 1, 2, 3) → git wartet
  auf eine Freigabe-Datei, die der Test erst nach dem `kill` anlegt (Obergrenze benannt).
- [x] `run-tests.sh` (AK2) – nur Exit ≠ 0 geprüft; bash-gotchas §22 (cooperative exit) verlangt Tod am Signal. (Runde 3)
  → `rc = 143` geprüft.
- [x] `scripts/checks/ownership-check.sh` (`load_git_tracked_files`, `lock_open_workspace`) – Exit 2 bei scheiterndem
  `make_temp` hängt an `set -e` im Aufrufkontext. (Runden 1, 2) → explizit `|| exit 2`.
- [x] `ownership-check.sh` (Trap-Kommentar) – „geprüft ab bash 3.2" behauptet einen Bereich. (Runde 2) → „geprüft mit bash
  3.2.57 und 5.2".
- [x] `ownership-check.sh` (`make_temp`) – `2>/dev/null` verschluckt die Ursache des `mktemp`-Fehlers. (Runde 3) → stderr
  von `mktemp` bleibt sichtbar.
- [ ] `ownership-check.sh` (`load_git_tracked_files`) – Signal zwischen `mktemp` in der Subshell und der Zuweisung lässt
  eine Datei liegen. (Runde 3) → bewusst offen: Restfenster, das kein Trap-Muster schließt, ohne den Pfad vorher zu kennen.

## Out of Scope (Schwelle ADR-043 → `docs/factory/kleinfunde.md`)

- `ownership-check.sh` – scheitert `tr`/`wc` in der Zeilenumbruch-Prüfung, ergibt `[ "" -gt 0 ]` „kein Zeilenumbruch"
  (fail-open, wie die alte `-n`-Variante; praktisch ausgeschlossen). (Runde 1) → Kleinfund.
- `scripts/factory-sync.sh:342` – `trap 'exit 130' INT TERM` widerspricht bash-gotchas §22 (Tod am Signal). (Runde 3)
  → Kleinfund.

## Positives

- Eine Aufräum-Stelle als EXIT-Trap statt verstreuter `rm -f`; die überschreibende zweite Trap in `lock_open_workspace`
  ist weg; passt zu `factory-integrity-check.sh`, `factory-release-manifest.sh`, `install-yq.sh`.
- Signalverhalten geprüft statt angenommen (bash 3.2 und 5.2); explizites Template behebt nebenbei die TMPDIR-Falle von
  macOS-`mktemp` und macht die Tests erst aussagekräftig.
- Tests prüfen Verhalten, sind konsumenten-neutral (Factory-ADR-064 D6) und shard-tauglich (Factory-ADR-066); der
  Direktaufruf für `$!` ist begründet. Mutationsbeleg ehrlich, inklusive der Grenze „gegen `main` nur AK3 rot".
- Nachtrag in der Task-Datei von #63 angehängt statt umgeschrieben, mit den verglichenen Commits.

## Empfehlung

APPROVED (alle drei Runden). Das wichtige Finding und die Nitpicks bis auf das bewusst offene Restfenster sind im selben
Branch nachgezogen.
