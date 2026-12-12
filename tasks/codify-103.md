## Codify-Report: Task 103

### Neue Regeln hinzugefügt
- `docs/factory/lessons/INDEX.md` (Gruppe `testing.md`, Trigger `/implement`, `/test`, `/review`, `/security-review` bei
  Credential-Override für nur einen Teil der Aufrufe) – wegen: übertragbares Test-Muster dieser Task: Der Stub
  protokolliert `GH_TOKEN` je Aufruf und lehnt nur das eigene Token ab (macht einen Rückfall auf den Login sichtbar),
  der Token-Wert entsteht zur Laufzeit, Mutanten haben eine Positivkontrolle, der Doku-Test ist am eigenen Unterabschnitt
  verankert.
- `docs/factory/kleinfunde.md` (3 Einträge) – die drei `/review`-Nitpicks: F8-Meldung nennt nur Token-Ursachen; Wortlaut
  der Branch-Regel in ADR E68 und OPERATING weicht ab; Deployment-Einträge je Poll-Lauf sind undokumentiert. Alle unter
  zehn Zeilen, kein Sicherheitsrisiko, kein reproduzierbarer funktionaler Defekt → Schwelle B (ADR-043).

### Keine Änderungen nötig
- Review: 0 kritisch, 0 wichtig. Security-Review: keine Findings. Keine Fehlermuster, die eine Guideline- oder
  `CLAUDE.md`-Regel rechtfertigen; kein neuer Check nötig (Guards und Mutationsbelege liegen bereits in der Task).

### Empfehlung für nächste Features
- Folgeschritt außerhalb dieses Repos: im Konsumenten das Environment `factory-poll` (Branch-Regel `main`) anlegen und
  `FACTORY_CREATE_ISSUE_TOKEN` von `factory-update` dorthin umziehen (siehe CHANGELOG „Unreleased").
