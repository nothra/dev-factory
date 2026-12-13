## Codify-Report: Task 110

### Neue Regeln hinzugefügt
- `docs/factory/lessons/factory-workflow.md` + `lessons/INDEX.md`: **Wer einen CI-Lauf als Freigabe liest, muss die Herkunft
  des Commits prüfen.**
  - Ein Filter auf Name und App lässt grüne PR-Läufe durch. Deren Workflow stammt aus dem PR.
  - Der Commit muss deshalb auf dem geschützten Branch liegen (`merge-base --is-ancestor`, `fetch-depth: 0`). Zustände,
    die den Lauf abschwächen, werden am Commit ausgeschlossen.
  - Anlass: Der Fund aus dem Security-Review kam erst nach Implementierung und zwei Review-Runden.
- `docs/factory/lessons/testing.md` + `lessons/INDEX.md`: **Ein Fake-CLI trennt stdout und stderr wie das echte Werkzeug.**
  - Mutationsbeleg am Strom.
  - Anlass: Der 403-Ursachentest war grün, obwohl das Skript stderr verworfen hätte (Review-Runde 2, N1).

- `docs/factory/lessons/INDEX.md`, Zeile zur Git-Identität (nothra/tch-gastro-services#265): **Rezidiv** samt lokalem
  Nachstell-Rezept (`user.useConfigOnly` + leeres `HOME`).
  - Die Herkunftstests committeten selbst in ein Fixture von `mk_feature_repo`. Das war lokal und im Container grün, in
    CI rot.

### Keine Änderungen nötig
- Die strenge yq-Pin-Prüfung in der vollen Suite brach den macOS-Hinweisjob (Review-Runde 1). Das ist ein Einzelfall der
  Ausnahme ADR-067 §6 und steht jetzt in ADR-068 E-B2. Die Lösung „streng nur beim Konsumenten, sonst Hinweis“ steckt in
  `lib/consumer-smoke.sh` (`smoke_report`), ein Rezidiv fiele dort auf.
- Mutationsbelege, `grep_in` statt Pipe und Fakes nur aus Builtins: Die vorhandenen Lessons griffen. Der einzige
  Pipe-in-`grep -q`-Fall wurde vom Guard (#61) sofort rot gemeldet.

### Empfehlung für nächste Features
- Release- und Merge-Gates schon in `/architecture` mit einem Angriffsmodell versehen („wer kann diesen Zustand erzeugen?“).
  Der Herkunftsfund war eine Designfrage, kein Implementierungsfehler.
