# Security Review: Task 87

> Sub-Agent mit Security-Persona, nur Lesezugriff, auf `git diff origin/main...HEAD` (Stand `eed0540`), mit eigenen
> Ausprobier-Läufen unter macOS in Wegwerf-Verzeichnissen.

## Kritische Findings (Blocker)

_(keine)_

## Wichtige Findings

_(keine)_

## Hinweise

- [x] [Fehlerbehandlung] `scripts/checks/ownership-check.sh` (`cleanup_temp`) – ein scheiterndes `rm -rf` bricht unter
  `set -e` die Trap ab; die zweite Datei bliebe liegen, der Exit-Code wechselte von 2 auf 1 (nie grün). → behoben: `|| true`
  je `rm`.
- [x] [Doku] `ownership-check.sh` (Trap-Kommentar) nennt SIGHUP/SIGINT, getestet ist nur SIGTERM. → Kommentar auf
  „geprüft für SIGTERM" eingeschränkt.
- [x] [Temp-Dateien] Signal zwischen `mktemp` und Zuweisung lässt eine leere Temp-Datei zurück (Restfenster, auch im
  Review vermerkt). → als bekanntes Restfenster im Kommentar dokumentiert, keine Codeänderung.
- [x] [Eingabe] `TMPDIR` mit führendem `-` wird von `mktemp` als Option gelesen (macOS: `-u`/`-d`/`-q` → Exit 2,
  fail-closed; `-t` legt im System-Temp an und `cleanup_temp` entfernt die Datei). Keine Vertrauensgrenze: `TMPDIR` setzt
  der Aufrufer selbst. → bewusst keine Änderung (ein `--` vor dem Template wäre zwischen BSD- und GNU-`mktemp` erst zu prüfen).

## Geprüft ohne Befund

- **Injection / `rm -rf` auf fremde Pfade:** `WORK_DIR` und `TRACKED_RAW` werden vor der Trap leer initialisiert, ein
  Umgebungswert erreicht `rm` nie; gelöscht wird nur, was `mktemp` geliefert hat; alle Expansionen gequotet.
- **Temp-Datei-Rechte und Vorhersagbarkeit:** `mktemp` legt zufällig benannt und exklusiv an (Datei 0600, Verzeichnis 0700);
  kein Symlink-/Race-Angriff unter fremd beschreibbarem `TMPDIR` erkennbar.
- **Kein Fail-open neu:** scheiterndes `mktemp` → Exit 2; die Subshell erbt die EXIT-Trap nicht; die Trap ändert Exit 1/2
  nicht (AK1). Ein scheiterndes `tr` lässt `set -e` beim Umwandeln der Liste abbrechen – nie grün.
- **Sensible Daten:** Meldungen nennen nur `TMPDIR` und `FACTORY_DIR`, keine Inhalte.
- **Abhängigkeiten:** keine neuen (`mktemp`, `tr`, `wc` gab es schon).
- **Testcode:** `PATH`-/`TMPDIR`-Stubs gelten nur je Aufruf, liegen in eigenen `mktemp -d`-Verzeichnissen und werden
  entfernt; Warten auf den git-Stub begrenzt (300 × 0,1 s).

## Out of Scope

- 84 Reste `ownership-check.*` (75 Dateien, 9 Verzeichnisse, Fixture-Pfade, keine Secrets) im Benutzer-`TMPDIR`, alle vom
  2026-12-04 zwischen 08:17 und 08:35 – Mutationsläufe ohne Template bzw. ohne Trap während der Entwicklung, mit dem Stand
  `eed0540` nicht reproduzierbar. → entfernt (nur Einträge dieses Musters ab 08:00), danach 0; nach dem erneuten Lauf der
  Blöcke #63/#87 weiterhin 0.

## Ergebnis

PASSED
