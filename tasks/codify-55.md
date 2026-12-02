## Codify-Report: Task 55

### Neue Regeln hinzugefügt
- `docs/factory/guidelines/bash-gotchas.md` (Nr. 22) – Signal-Trap räumt auf und stirbt am selben Signal (`trap - SIG; kill -s SIG $$`), nie `exit 130` – wegen: `pre-push.sh` startete nach Strg-C die nächste Suite weiter (Review-Runde 2).
- `docs/factory/lessons/testing.md` – Warnung nur im Skip-/Erfolgszweig eines Hook-Teils ist unsichtbar; Sichtbarkeit am echten Aufrufer je Zweig testen – wegen: Die Projekt-Suite fiel beim Push stumm weg (Review-Runde 1).
- `docs/factory/lessons/testing.md` – Terminal-/Hänger-Fixtures: FIFO mit Halter, nur Builtins im Stub, Zeitgrenzen als benannte Konstanten mit Lastreserve – wegen: hängender Test und lastabhängig rote `docker info`-Grenze.
- `docs/factory/lessons/factory-workflow.md` – Zusage mit Zahl oder AK-Wortlaut an allen Stellen per `git grep` mitziehen – wegen: Spec, ADR, Handbuch und Assertion widersprachen sich (Review-Runde 2).
- `docs/factory/lessons/INDEX.md` – drei Index-Zeilen mit „Laden bei"-Trigger zu den drei Lessons.

### Bewusst nicht aufgenommen (Erkenntnisse dieser Session, Task-Notizen genügen)
- Image-Ursachen im Container (fehlendes `curl`, `GIT_AUTHOR_*` übersteuert `git -c`, Snapshot ohne Historie): in der Task-Datei und im Dockerfile-Kommentar belegt; die Umgebung ist projekteigen, keine generische Regel.

### Empfehlung für nächste Features
- `codify.max_turns` (Config `codify = light/8`) reicht für große Tasks nicht; der Lauf scheiterte dreimal am Turn-Limit. Anheben oder `/codify` von Hand laufen lassen.
- Nitpicks aus Review-Runde 3 (Meldung bei Strg-C während des Image-Baus, Subshell-Hinweis im Kopf von `selftest-container.sh`, Hook ohne eigene Meldung bei fehlender Wurzel) sind in der Task-Datei dokumentiert und offen.
