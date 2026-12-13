# Security Review: Task 123

Geprüft: `git diff origin/main...HEAD` (Bash-Gate `adr-number-collision-check.sh`, `pre-push.sh`-Verdrahtung, Doku, Tests).

## Kritische Findings (Blocker)
- Keine.

## Wichtige Findings
- Keine.

## Hinweise
- [x] Command Injection: Dateinamen aus `git ls-files` werden nur per `printf '%s'`/`echo` ausgegeben und nie ausgewertet. Nachgeprüft mit Namen `040-$(touch PWNED).md` und einem Namen mit Newline: kein Befehl läuft, keine Datei entsteht. Die per `grep -E "^$number-"` interpolierte Nummer stammt aus einem Filter `^[0-9]{3}`, enthält also keine Metazeichen.
- [x] Fail-closed: kein git-Repo und scheiternder `git ls-files` (kaputter Index) ergeben Exit 2, nie ein stilles „✓“ (per Test belegt).
- [x] `FACTORY_DIR` ist eine vom Aufrufer gesetzte Umgebungsvariable (pre-push reicht sie durch); es wird nur lesend per `git -C` darauf zugegriffen, nichts wird geschrieben oder gelöscht.
- [x] Keine Secrets, Tokens oder Credentials im Diff; keine neuen Abhängigkeiten, keine Netzwerkzugriffe.
- [x] Fehlermeldungen nennen nur ADR-Nummer und Dateinamen (öffentliche Repo-Inhalte), keine internen Pfade außerhalb des Repos außer dem vom Aufrufer gesetzten `FACTORY_DIR`.
- [ ] Rein kosmetisch: Steuerzeichen (z. B. ESC) in einem getrackten ADR-Dateinamen würden unverändert ins Terminal ausgegeben. Kein Sicherheitsrisiko über das Repo-Schreibrecht hinaus (wer solche Dateien committen kann, kann auch Hooks ändern); kein Issue.

## Ergebnis
PASSED
