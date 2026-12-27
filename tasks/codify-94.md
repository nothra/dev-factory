## Codify-Report: Task 94

### Neue Regeln hinzugefügt
- [`docs/factory/lessons/factory-workflow.md` + `INDEX.md`] Hinweis „vor" einem Schritt: alle Dokumente suchen, die dorthin
  führen – wegen: Die Spec nannte nur `INSTALL.md`, Kurzanleitung und README blieben zunächst ohne Hinweis.

### Folge-Arbeit
- #157 · Vertraulichen Meldeweg für Schwachstellen der Factory festlegen (aus `/security-review`)
- #158 · Turn-Limit für `/codify` anheben und `/pr-shepherd` prüfen (dreimal `Reached max turns (8)` im Pipeline-Lauf)
- Beim nächsten Release im `CHANGELOG.md` auf die öffentliche Sichtbarkeit von Factory-Funden hinweisen, damit auch
  bestehende Konsumenten davon erfahren.

### Was gut funktioniert hat
- Die Mutationsprobe je Absatz verlangt, dass nach dem Entfernen jede Aussage als fehlend gemeldet wird.
- Die Regel steht an einer Stelle, die Einbindungsdokumente fassen zusammen und verweisen.

### Empfehlung für nächste Features
Nachträge nach dem Review (hier AK94.9) brauchen ein eigenes Nachprüfen. Das Security-Review wurde nachgeholt, die kleine
Wortlaut-Erweiterung danach nicht mehr.
