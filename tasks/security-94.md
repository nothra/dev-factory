# Security Review: Task 94

Geprüfter Stand: `88360d5` (2026-12-27).

## Isolation
- Perspektive security: Sub-Agent factory-security

## Kritische Findings (Blocker)

## Wichtige Findings

## Hinweise
- [ ] [Sensitive Daten] `docs/factory/guidelines/git-workflow.md:246-247`: „erkennt nur Credentials, E-Mail-Adressen und Env-Werte" kann als vollständiger Schutz für diese drei Kategorien gelesen werden. `scripts/lib/content-guard.sh` prüft enger: Credentials nur nach bekannten Mustern; Env-Werte erst ab 8 Zeichen, nur bei Schlüsseln mit Secret-Namen und nur aus `.env`/`.env.*` in der Wurzel des Worktrees und des Haupt-Worktrees. Empfehlung: Halbsatz „und auch diese nicht vollständig" anfügen; bleibt der bisherige Wortlaut stehen, bleibt der Drift-Guard grün. Am Code nachgelesen, nicht ausgeführt. **Nicht umgesetzt**, Entscheidung des Entwicklers (2026-12-27): Die Formulierung bleibt.
- [ ] [Information Disclosure] Out of scope, bestand vor dem PR: Auch eine ausnutzbare Schwachstelle der Factory geht aus einem Konsumenten als öffentliches Issue ins Factory-Repo und ist damit vor dem Fix sichtbar. Eine `SECURITY.md` oder ein anderer vertraulicher Meldeweg fehlt. Einstufung nach der Schwellen-Tabelle: Issue (Zweifelsregel). Angelegt als #157.
- [x] [Information Disclosure] Out of scope laut Spec: `QUICKSTART.md:66` legt in Weg A mit `gh repo create … --private` ein Repo an, ohne vorher auf die Sichtbarkeit von Factory-Funden hinzuweisen; auf `INSTALL.md` verweist die Datei erst ab Zeile 200. Fix: ein Satz mit Verweis auf „Fund-Ablage: Factory oder Projekt" vor Weg A, etwa zwei Zeilen. Kleinfund der Seite `project`; hier vermerkt, weil `docs/project/kleinfunde.md` nicht existiert. Behoben nach dem Review mit AK94.9.

## Gegenprobe des Aufrufers
- `create-issue.sh` und `content-guard.sh` sind nicht im Diff; ausführbar neu ist nur `scripts/checks/tests/factory-lock-94-tests.sh`. Es liest Repo-Dateien, schreibt nur unter `mktemp -d` und wertet keine Inhalte als Code aus.
- Die Aussagen zu Herkunftsblock (Slug, Task-ID, PR-URL) und fehlender Abschaltung stimmen mit `_cri_herkunft` und `_cri_create_upstream` überein.
- Im Diff von `docs/factory/` und `scripts/` stehen keine Secrets und keine personenbezogenen Daten.
- `factory-lock-94-tests.sh`: 20 grün, 0 rot. Die Gesamtsuite lief in diesem Schritt nicht.

## Ergebnis
PASSED
