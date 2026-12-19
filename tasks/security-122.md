# Security Review: Task 122

> Diff `origin/main...HEAD` (Stand `c50c1d2`): eine Ignore-Regel `tasks/INTERRUPT-*.md` im Factory-Fragment
> `docs/factory/gitignore.factory`, per `--compose` in `.gitignore` übernommen, dazu zwei Testblöcke (ausgelieferte Suite,
> Projekt-Suite), ein CHANGELOG-Eintrag, Spec und Task-Dokumente. Kein neuer Produktionscode, keine neue Dependency,
> keine Ein- oder Ausgabe nach außen.

## Kritische Findings (Blocker)

_(keine)_

## Wichtige Findings

_(keine)_

## Hinweise

- [x] [Datenhygiene] Die Änderung verbessert die Lage eher: Das Sentinel enthält einen Freitext-Grund aus
  `raise-interrupt.sh`. Bisher konnte breites Staging ihn in einen PR und damit dauerhaft in die Historie tragen. Das Muster
  ist durch den Schrägstrich an der Wurzel verankert und trifft nur `tasks/INTERRUPT-*.md`. Die Audit-Spur
  `tasks/interrupt-log.jsonl` bleibt getrackt, das belegen die AK3-Tests. Die Erkennung in `run-pipeline.sh` prüft, ob die
  Datei existiert, nicht den git-Status. Die Ignore-Regel schwächt den Interrupt-Mechanismus also nicht (AK6 grün).
- [x] [Command Injection] Die Testblöcke iterieren über feste Literale. Alle Pfade sind gequotet, `--` trennt die Pfade
  bei `check-ignore`, und `rm -rf "$TMP_122"` betrifft nur das eigene `mktemp -d`-Verzeichnis. Kein Fremdinhalt fließt in
  einen Befehl.
- [x] [Robustheit, kein Sicherheitsrisiko] Schlüge `mktemp -d` fehl, liefen `git -C ""` und `git config core.ignorecase
  false` im aktuellen Verzeichnis. Das ist das bestehende Muster der Nachbartests (z. B. `#431`), kein ausnutzbarer Pfad
  und unter der Schwelle für ein Issue oder einen Kleinfund. Keine Aktion.
- [x] [Secrets/Logs] Der Diff enthält keine Credentials und keine Schlüssel. Fehlermeldungen geben keine sensiblen Daten preis.

## Ergebnis

PASSED
