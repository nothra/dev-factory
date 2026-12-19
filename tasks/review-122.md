# Review: Task 122

> Statische Prüfung (Diff `origin/main...HEAD` plus Arbeitsstand). Skripte und Suiten konnten in dieser Session
> nicht ausgeführt werden; die Aussagen zu AK2/AK6 beruhen auf Lesen der Dateien.

## Kritische Findings (müssen behoben werden)
- [ ] `.gitignore` (Repo-Wurzel): Die zusammengesetzte `.gitignore` enthält das Muster `tasks/INTERRUPT-*.md` nicht.
  `git status` zeigt sie als unverändert, ein `grep -i interrupt` trifft nur den alten Kommentar zu
  `interrupt-log.jsonl` (Zeile 27). Damit ist AK2 nicht erfüllt, und der neue Projekt-Suite-Test
  (`scripts/project/tests/run-tests.sh`, „#122 AK2") wäre rot. Außerdem schlüge der `--compose --check`-Test
  (`#23 AK-28b`) mit Drift an, weil Fragment und `.gitignore` auseinanderlaufen. Beheben:
  `bash scripts/factory-sync.sh --compose` ausführen und die erzeugte `.gitignore` committen. Die Task-Datei nennt das
  schon als offenen Blocker; im Review-Stand fehlt es aber noch.

## Wichtige Findings (sollten behoben werden)
- [ ] `tasks/task-122-interrupt-sentinel-gitignoren.md`: Der Abschnitt „Blocker 2026-12-19“ steht in den Technischen
  Notizen. Sobald `--compose` gelaufen ist und beide Suiten grün sind, muss er entfernt oder als erledigt vermerkt
  werden, und die AK-Checkboxen sind abzuhaken (alle stehen noch offen). Die Task-Datei darf nach dem Merge nicht mehr
  geändert werden (Guardrail).
- [ ] AK6 ist unbelegt: Die Suiten (`scripts/checks/tests/run-tests.sh`, `scripts/project/tests/run-tests.sh`) sind laut
  Task-Datei nicht gelaufen. Vor APPROVED einmal grün nachweisen.

## Nitpicks (optional)
- [ ] `docs/factory/gitignore.factory:31-35`: Der Kommentar nennt `Factory-ADR-004, #122`; nach Konvention wären
  Verweise auf dieses Repo unqualifiziert in Ordnung. Kein Handlungsbedarf, nur zur Kenntnis.
- [ ] `scripts/checks/tests/run-tests.sh` (Block `#122`): `grep_in` und `assert_exit` werden vorausgesetzt. Beide
  existieren laut Aufrufmuster in der Suite; ein kurzer Blick, ob `grep_in` mit `-qxF` korrekt durchgereicht wird, schadet
  nicht (die Suite wird das beim Lauf zeigen).

## Positives
- Minimale, passende Lösung im bestehenden Fragment-Mechanismus, kein ADR nötig.
- Tests decken positive und negative Fälle ab (Nachbar-Artefakte `interrupt-log.jsonl`, `interrupt-122.md`, Task-Datei)
  und prüfen das reale Verhalten über `git add -A` und `git add tasks/`.
- Die Behandlung von `core.ignorecase` auf macOS ist durchdacht und in der Task-Datei begründet.
- Das CHANGELOG nennt den Konsumenten-Schritt `git rm --cached` samt Prüfbefehl. Der Kommentar im Fragment grenzt Sentinel
  und Audit-Spur klar ab (AK4).
- Keine neue getrackte Datei, daher kein Eintrag in `OWNERSHIP.md` nötig; keine Herkunftsbegriffe eingeführt.

## Empfehlung
NEEDS_REWORK
