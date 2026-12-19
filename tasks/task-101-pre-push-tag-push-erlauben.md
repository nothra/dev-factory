# Task 101: pre-push-tag-push-erlauben

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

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
- [ ] AK1 Checkout auf `main`, Push nur eines Tags → Check 7 ohne Fehler
- [ ] AK2 Ziel `refs/heads/main`/`master` (auch `<lokal>:main`) → Check 7 rot, nennt den Ziel-Branch
- [ ] AK3 Checkout auf `main`, Ziel ist ein anderer Branch → Check 7 grün
- [ ] AK4 Mehrere Ziele, eines davon `main`/`master` → Check 7 rot
- [ ] AK5 Löschen von `main`/`master` auf dem Remote → Check 7 rot
- [ ] AK6 Nur Tag-Ziele (Anlegen/Löschen) → Test- und Projekt-Suite übersprungen, mit Begründung in der Ausgabe; übrige Checks laufen
- [ ] AK7 Mindestens ein Branch-Ziel (auch gemischt) → Suiten laufen wie bisher
- [ ] AK8 Handaufruf ohne Ref-Angaben → Check 7 wie heute (aktueller Branch), Suiten wie bisher
- [ ] AK9 Handaufruf aus interaktivem Terminal wartet nicht auf Eingabe
- [ ] AK10 Tests in der ausgelieferten Suite mit Mutationsbeleg
- [ ] AK11 Release-Doku geprüft: Tag-Push vom Checkout auf `main` genannt oder Fehlanzeige vermerkt
- [ ] AK12 Ausgelieferte Suite, Projekt-Suite und `pre-push.sh` grün

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->

## Offene Fragen
- [ ] Wie erfährt die Projekt-Suite in `pre-push.d/` konsumenten-neutral, dass ein reiner Tag-Push vorliegt?
- [ ] Nachtrag zu Factory-ADR-029 / Factory-ADR-063 D6 nötig, oder reicht die Doku im Skript und im Release-Ablauf?

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `fix/101-pre-push-tag-push-erlauben`
Erstellt: 2026-12-19 07:27
