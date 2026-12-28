# Spec: Statuszeile zwischen den Pipeline-Schritten

## Kontext

`scripts/run-pipeline.sh` gibt Phasen-Header sowie `→ Starte: /<skill> …` und `✓ /<skill> abgeschlossen` aus. Wer einen
langen Lauf beobachtet, sieht daraus weder, wie lange der letzte Schritt und der Lauf insgesamt gedauert haben, noch was als
Nächstes kommt. Eine einzeilige Statusinformation an jedem Schrittübergang beantwortet das ohne Nachfragen und ohne Blick
ins Skript.

## Begriffe

- **Schritt:** ein Skill-Aufruf der Pipeline (`/implement`, `/review`, `/test`, `/refactor`, `/security-review`, `/codify`,
  optional `/pr-shepherd`) samt der direkt folgenden Quality Gates und der Auswertung seines Verdicts.
- **Schrittdauer:** Zeit vom Start des Skill-Aufrufs bis zur Statuszeile, einschließlich Gates, Wiederholungsversuchen und
  Wartezeiten dazwischen.
- **Gesamtlaufzeit:** Zeit seit dem Start von `run-pipeline.sh`.

## Entscheidungen

Getroffen vom Entwickler am 2026-12-27:

- **D1 · Nur Skills sind Schritte.** Quality Gates bekommen keine eigene Zeile; ihre Zeit steckt in der Schrittdauer.
- **D2 · Keine Positionsangabe.** Die im Issue vorgeschlagene Angabe `[X/Y]` entfällt. Damit entfällt auch die Frage, wie
  Rework-Runden und `/pr-shepherd` in eine Gesamtzahl eingehen.
- **D3 · Abbruchzeile.** Auch ein abgebrochener Lauf endet mit einer Zeile, die Schritt und Laufzeit nennt.

## Format

```
14:32:07 /review abgeschlossen (4m12s) · gesamt 18m03s · als Nächstes: /test
14:41:30 /test abgebrochen (5m11s) · gesamt 27m26s
```

- Uhrzeit: lokale Zeit, `HH:MM:SS`, am Zeilenanfang.
- Dauer: ganze Sekunden als `<m>m<ss>s` (`0m03s`, `4m12s`), ab einer Stunde `<h>h<mm>m<ss>s` (`1h02m03s`).
- Der Text enthält keine Farbcodes.

## Scope

**Inbegriffen:**
- Status- und Abbruchzeile in `scripts/run-pipeline.sh`, immer an, ohne Schalter
- `.claude/commands/pipeline.md`: Anweisung zum Weitergeben der Statuszeilen, Reihenfolge der Phasen wie im Skript
- Verhaltenstests in `scripts/checks/tests/factory-lock-118-tests.sh`, gestartet von `run-tests.sh`

**Nicht inbegriffen:**
- Positionsangabe, Fortschrittsbalken, Restzeitschätzung
- Laufende Anzeige während eines Schritts
- Eigene Zeilen für Quality Gates, Telemetrie oder Prozess-Metriken
- Änderungen an bestehenden Ausgaben, Exit-Codes oder am Ablauf der Pipeline
- Zusicherung einer Abbruchzeile, wenn der Lauf per Signal beendet wird (z. B. Ctrl-C, `kill`)
- Weitere Abweichungen zwischen `pipeline.md` und Skript (Verhalten bei `NEEDS_FIXES`, Zahl der Review-Versuche)

## Akzeptanzkriterien

- [ ] **AK118.1 · Eine Zeile je Schritt** GIVEN ein Lauf, in dem alle Schritte gelingen WHEN ein Schritt samt Gates
  abgeschlossen ist THEN erscheint vor dem Start des nächsten Schritts genau eine Statuszeile im festgelegten Format mit
  Uhrzeit, Schritt, Schrittdauer, Gesamtlaufzeit und nächstem Schritt.
- [ ] **AK118.2 · Richtiger Nachfolger** GIVEN ein Lauf ohne Rework WHEN die Statuszeilen erscheinen THEN nennen sie als
  Nächstes nacheinander `/review`, `/test`, `/refactor`, `/security-review`, `/codify`, und dieser Schritt startet auch
  tatsächlich als nächster.
- [ ] **AK118.3 · Rework** GIVEN ein Review ohne `APPROVED` und ein nicht ausgeschöpfter Circuit Breaker WHEN die
  Rework-Schleife läuft THEN nennt die Zeile nach `/review` als Nächstes `/implement`, die Zeile nach dem Rework als
  Nächstes `/review`, und jede Wiederholung bekommt eine eigene Zeile mit ihrer eigenen Dauer.
- [ ] **AK118.4 · PR Shepherd** GIVEN `/codify` ist abgeschlossen WHEN `PR_SHEPHERD=true` gesetzt ist THEN nennt die Zeile
  als Nächstes `/pr-shepherd`, und dieser Schritt bekommt eine eigene Zeile; ohne `PR_SHEPHERD=true` kommt `/pr-shepherd`
  in keiner Statuszeile vor.
- [ ] **AK118.5 · Letzter Schritt** GIVEN der letzte Skill des Laufs ist abgeschlossen WHEN seine Statuszeile erscheint THEN
  steht dort `als Nächstes: Abschluss`.
- [ ] **AK118.6 · Dauer** GIVEN Dauern von 0, 3, 252, 3599, 3600 und 3723 Sekunden WHEN sie formatiert werden THEN
  ergeben sie `0m00s`, `0m03s`, `4m12s`, `59m59s`, `1h00m00s` und `1h02m03s`; eine messbar lange Gate-Laufzeit ist in der
  Schrittdauer enthalten.
- [ ] **AK118.7 · Dry-Run** GIVEN `--dry-run` WHEN die Pipeline läuft THEN erscheinen die Statuszeilen nach denselben Regeln
  wie im echten Lauf.
- [ ] **AK118.8 · Bestand unverändert** GIVEN die bestehenden Ausgaben (Phasen-Header, `→ Starte: …`,
  `✓ /<skill> abgeschlossen`, Gate-Meldungen) WHEN die Statuszeilen hinzukommen THEN bleiben sie wortgleich, und alle
  vorhandenen Tests sind ohne Anpassung ihrer Erwartungen grün.
- [ ] **AK118.9 · Portabel** GIVEN macOS (bash 3.2, BSD-Werkzeuge) und CI (GNU) WHEN die Statuszeilen erzeugt werden THEN
  gelingt das auf beiden ohne neue Abhängigkeit.
- [ ] **AK118.10 · Weitergabe durch die Session** GIVEN eine Claude-Session startet die Pipeline WHEN sie `pipeline.md`
  folgt THEN weist der Skill sie an, das Skript im Hintergrund zu starten und jede Status- und Abbruchzeile an den Benutzer
  weiterzugeben. Ob die Session das befolgt, wird nicht geprüft.
- [ ] **AK118.11 · Reihenfolge in `pipeline.md`** GIVEN `pipeline.md` WHEN jemand die Phasen liest THEN steht `/refactor` als
  Phase 4 vor `/security-review` als Phase 5, wie im Skript.
- [ ] **AK118.12 · Verhaltenstest** GIVEN die ausgelieferte Self-Test-Suite WHEN die Ausgabe einer Status- oder
  Abbruchzeile im Skript entfernt wird THEN wird die Suite rot; geprüft wird die Ausgabe eines echten Skriptlaufs, nicht
  nur der Quelltext.

## Fehlerszenarien

- [ ] **FS118.1 · Abbruch in einem Schritt** GIVEN ein Schritt läuft WHEN der Lauf dort endet (Skill nach drei Versuchen
  gescheitert, Gate rot, Circuit Breaker, Security-Verdict nicht `PASSED`, Interrupt) THEN erscheint nach der bestehenden
  Fehlermeldung und vor der Metrik-Erhebung genau eine Abbruchzeile mit diesem Schritt, und für ihn keine Zeile
  „abgeschlossen".
- [ ] **FS118.2 · Abbruch im Abschluss** GIVEN alle Skills sind abgeschlossen WHEN die Endzustands-Verifikation scheitert THEN
  nennt die Abbruchzeile `Abschluss` als Schritt.
- [ ] **FS118.3 · Abbruch vor dem ersten Schritt** GIVEN ein Aufruffehler, ein gescheiterter Preflight oder ein fehlendes
  Gate-Kommando WHEN der Lauf endet THEN erscheint weder eine Status- noch eine Abbruchzeile.
- [ ] **FS118.4 · Kein Einfluss auf den Lauf** GIVEN ein beliebiger Lauf WHEN Status- oder Abbruchzeilen ausgegeben werden
  THEN bleibt der Exit-Code derselbe wie ohne sie, auch wenn das Erzeugen einer Zeile scheitert.

## Offene Fragen

- [x] **Q1 · Zählen Quality Gates als Schritte?** → D1 (2026-12-27)
- [x] **Q2 · Darstellung der Gesamtzahl bei Rework?** → D2 (2026-12-27)
- [x] **Q3 · Zeile auch beim Abbruch?** → D3 (2026-12-27)
