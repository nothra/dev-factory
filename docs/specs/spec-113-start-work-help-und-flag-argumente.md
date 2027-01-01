# Spec: start-work.sh – Hilfe ausgeben und flag-artige Beschreibungen ablehnen

## Kontext

`bash scripts/start-work.sh --help` liest `--help` heute als Kurzbeschreibung (Beschreibungs-Modus: erstes Argument
nicht numerisch) und legt ohne Rückfrage ein echtes Issue, einen Worktree, einen Branch, eine Task-Datei und einen
Draft-PR an. So geschehen in der Session zu nothra/tch-gastro-services#127: Issue nothra/tch-gastro-services#128 mit
dem Titel `--help` musste von Hand geschlossen, Worktree und Branch mussten entfernt werden.

Dieselbe Fehlerklasse besteht im ID-Modus: `start-work.sh 113 --force` nimmt `--force` als Beschreibung und legt den
Branch `feature/113---force` samt Worktree, Task-Datei und Draft-PR an.

Wer nach Hilfe fragt oder sich bei einer Option vertippt, soll keine Aufräumarbeit auslösen.

## Scope

**Inbegriffen:**
- `--help` und `-h` an jeder Argument-Position: Hilfe ausgeben, Exit 0, nichts anlegen.
- Eine mit `-` beginnende Beschreibung in beiden Modi ablehnen: Fehlermeldung, Exit 1, nichts anlegen.
- Tests in der ausgelieferten Suite `scripts/checks/tests/run-tests.sh`, mit `gh`-Stub und Wegwerf-Repo.

**Nicht inbegriffen:**
- Neue Optionen oder ein allgemeiner Options-Parser; auch `--` als Trenner wird nicht eingeführt.
- Änderungen an `--labels`/`--labels=…` und an der Prüfung der Aspekt-Labels (#124).
- Änderungen an der Slug-Bildung, z. B. für Beschreibungen, aus denen ein leerer Slug entsteht oder deren Slug erst
  durch das Entfernen von Sonderzeichen mit `-` beginnt.
- `--help`/`-h` für andere Skripte.

## Begriffe

- **Beschreibung:** im Beschreibungs-Modus das erste, im ID-Modus das zweite Positionsargument, jeweils nach dem
  Herauslösen von `--labels`.
- **Nichts anlegen:** kein `gh`-Aufruf, kein neuer Branch, kein neuer Worktree, keine neue Datei, HEAD unverändert.

## Akzeptanzkriterien

- [ ] AK1 – GIVEN ein Repo WHEN `start-work.sh --help` oder `start-work.sh -h` aufgerufen wird THEN steht die Hilfe mit
  beiden Aufrufformen und den erlaubten Branch-Typen auf stdout, ohne die Zeile „Fehler:", der Exit-Code ist 0 und es
  wird nichts angelegt.
- [ ] AK2 – GIVEN ein Repo WHEN `--help` oder `-h` als eigenes Argument an einer späteren Position steht
  (`113 --help`, `demo --help`, `113 demo fix -h`) THEN gilt dasselbe Ergebnis wie in AK1.
- [ ] AK3 – GIVEN ein Aufruf, der zusätzlich einen anderen Argumentfehler enthält (`--labels unbekannt --help`,
  `--labels --help`, `demo ungueltiger-typ --help`) WHEN er ausgeführt wird THEN hat die Hilfe Vorrang: Ergebnis
  wie in AK1.
- [ ] AK4 – GIVEN eine Umgebung ohne `gh` und ohne `yq` im `PATH` WHEN `start-work.sh --help` aufgerufen wird THEN gilt
  dasselbe Ergebnis wie in AK1.
- [ ] AK5 – GIVEN ein Repo WHEN im Beschreibungs-Modus das erste Argument mit `-` beginnt und weder `--help` noch `-h`
  ist (`--force`, `-x`, `-`, `--`) THEN nennt die Ausgabe das abgelehnte Argument als ungültige Beschreibung und die
  Aufrufformen, der Exit-Code ist 1 und es wird nichts angelegt.
- [ ] AK6 – GIVEN ein bestehendes Issue WHEN im ID-Modus die Beschreibung mit `-` beginnt (`113 --force`) THEN gilt
  dasselbe Ergebnis wie in AK5.
- [ ] AK7 – GIVEN eine Beschreibung, die einen Bindestrich oder `--help` nur im Inneren trägt (`user-login`,
  `"start-work --help behandeln"`) WHEN `start-work.sh` damit aufgerufen wird THEN läuft es wie bisher durch (Exit 0,
  Worktree und Task-Datei angelegt).
- [ ] AK8 – GIVEN gültige Aufrufe mit `--labels a,b` bzw. `--labels=a,b` vor oder nach den Positionsargumenten WHEN sie
  ausgeführt werden THEN bleiben Verhalten und Exit-Code unverändert.
- [ ] AK9 – GIVEN eine Kopie des Skripts, in der die Hilfe-Erkennung bzw. die Bindestrich-Prüfung entfernt ist WHEN die
  zugehörigen Tests gegen sie laufen THEN schlagen sie fehl (Mutationsbeleg), ohne ein echtes Issue anzulegen.

## Fehlerszenarien

- [ ] Vertippte Option statt Beschreibung → Ablehnung vor Preflight, Fetch, Issue-Anlage und Worktree (AK5, AK6).
- [ ] Ungültiges Argument mit Backslash-Folgen (z. B. `'-x\c'`) → die Meldung gibt es wörtlich aus und bricht nicht ab.
- [ ] Ein Test ruft das Skript im Red-Schritt ohne Schutz auf → verhindert durch `gh`-Stub und Wegwerf-Repo in jedem
  Testfall; kein Test erreicht das echte GitHub-Repo.

## Offene Fragen

- [x] `--help`/`-h` nur als erstes Argument oder an jeder Position? → an jeder Position (Entscheidung 2026-12-31).
- [x] Führendes `-` nur beim ersten Argument oder auch bei der Beschreibung im ID-Modus ablehnen? → in beiden Modi
  (Entscheidung 2026-12-31).
- [x] ADR nötig? → nein: keine Technologie-, Architektur- oder irreversible Entscheidung; gültige Aufrufe bleiben
  unverändert.
