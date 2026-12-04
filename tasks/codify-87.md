## Codify-Report: Task 87

### Neue Regeln hinzugefügt
- `docs/factory/lessons/testing.md` + Zeile in `lessons/INDEX.md` – „Temp-Datei-Tests über `TMPDIR` brauchen ein explizites
  `mktemp`-Template" – wegen: BSD-`mktemp` ohne Template übergeht `TMPDIR`; die ersten Tests (AK2, AK3) waren unter macOS
  leer bzw. liefen ins Leere, und Mutationsläufe hinterließen 84 Reste im Benutzer-Temp (Security-Review).
- `docs/factory/lessons/testing.md` + Zeile in `lessons/INDEX.md` – „Signal-Tests treffen das Skript nur bei direktem Start,
  und warten auf eine Freigabe statt auf `sleep`" – wegen: `$!` einer Funktion im Hintergrund war die Subshell (erster
  SIGTERM-Test traf den Check nicht), festes `sleep 1` als Zeitfenster (alle drei Review-Runden), nur „≠ 0" geprüft (Runde 3).
- `docs/factory/lessons/factory-workflow.md` + Zeile in `lessons/INDEX.md` – „Review-Sub-Agenten bekommen eigene
  Arbeitsverzeichnisse" – wegen: ein Review-Sub-Agent überschrieb den Test-Runner im Scratchpad mit einer statischen Kopie;
  Mutationsläufe meldeten danach fälschlich grün.

### Keine Regel
- Die übrigen Review-Nitpicks (Test-Helfer statt Wiederholung, `|| exit 2` statt `set -e`-Abhängigkeit, Kommentar-Präzision)
  sind Einzelfälle; vorhandene Guidelines (`clean-code.md`, bash-gotchas) decken sie ab.
- Die zwei Out-of-Scope-Funde stehen in `docs/factory/kleinfunde.md` (unter der Issue-Schwelle).

### Empfehlung für nächste Features
- Warum #87 überhaupt nötig war, ist ein Pipeline-Thema aus #63, nicht aus #87: `/refactor` blieb dort wirkungslos (der Mac
  schlief, und `claude --print` beendete den Hintergrund-Lauf der Suite nach zehn Minuten), und Auto-Merge lief vor der
  Klärung offener Review-Punkte. Das Gate `task-checkboxes-check.sh` (#76) fängt die offene Checkbox inzwischen ab; für die
  Hintergrund-Läufe in `--print`-Skills lohnt eine eigene Prüfung, falls sie erneut auftreten.
