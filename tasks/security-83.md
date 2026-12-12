# Security Review: Task 83

Geprüft: `git diff origin/main...HEAD` (Spec, `scripts/checks/tests/factory-lock-83-tests.sh`, `tasks/patch-83.diff`,
`tasks/review-83.md`, Task-Datei). Threat Surface: lokales Bash-Testskript und Markdown-Skill-Anweisungen, keine
Netzwerk-, Auth- oder Datenpfade, keine neuen Dependencies, keine Secrets oder Credentials in Skript oder Patch.
Testlauf: `bash scripts/checks/tests/factory-lock-83-tests.sh` → 4 grün (AK3-Neu-Skill, AK5, AK6 ×2), 19 rot (AK1–AK4,
bis zum Apply von `tasks/patch-83.diff` erwartet). Die AK3-Trefferliste des Guards (18 Stellen in 12 Skills) deckt sich
eins zu eins mit den Hunks des Patches.

Positiv festgestellt:
- Temp-Verzeichnis per `mktemp -d` mit `trap 'rm -rf "$TMP_83"' EXIT` (`factory-lock-83-tests.sh:22-23`), Mutationen nur
  auf Kopien unter `$TMP_83`; der echte Skill-Baum wird nie verändert.
- Kein `eval`, keine Ausführung von Inhalten aus den Skill-Dateien; `awk -v` bekommt nur feste Literale aus dem Skript.
- Guard ist fail-closed bei leerem oder fehlendem Verzeichnis (`nullglob` + Zählprüfung, AK6 grün belegt) und scannt
  per Glob alle `*.md`, keine Skill-Liste.
- AK2: Die neuen Muster `task-$ARGUMENTS-*.md` / `spec-$ARGUMENTS-*.md` / `task-<id>-*.md` sind wegen des Bindestrichs
  nach der ID präfixkollisionsfrei (`task-6-*` trifft `task-67-…` nicht); der Test belegt das für ID 6 und 67. Der Patch
  führt kein Muster ohne Bindestrich (`task-$ARGUMENTS*.md`) ein, das auf mehrere Dateien auflösen könnte.

## Kritische Findings (Blocker)
Keine.

## Wichtige Findings
Keine.

## Hinweise
- [ ] [Fail-open bei Lesefehler] `factory-lock-83-tests.sh:40` – `! grep -HnE … "${files[@]}"` negiert jeden
  Nicht-Null-Exit, also auch grep-Exit 2 (Lesefehler: unlesbare `*.md`, Verzeichnis mit Namen `*.md`). Ein Rückfall in
  einer nicht lesbaren Datei bliebe grün. Praktisch unwahrscheinlich (getrackte Skill-Dateien). Härtung: Exit-Status
  explizit auswerten, z. B. `grep …; case $? in 0) return 1 ;; 1) return 0 ;; *) return 2 ;; esac`. Kann in diesem PR
  mitgehen (neuer Code), ist aber kein Blocker.
- [ ] [Quoting] `factory-lock-83-tests.sh:92` – `hits=($REPO_83/$glob)` expandiert ungequotet; enthält `$TMPDIR` ein
  Leerzeichen, zerfällt der Pfad per Word-Splitting und AK2 wird fälschlich rot. Wirkung nur fail-closed (kein
  Sicherheitsrisiko); robuster: `hits=("$REPO_83"/$glob)` – nur der Glob-Teil bleibt ungequotet.
- [ ] [Guard-Abdeckung] `factory-lock-83-tests.sh:27` – das Rückfall-Muster erkennt nur `$ARGUMENTS` und `<id>`, nicht
  Varianten wie `task-${ARGUMENTS}.md` oder `task-$1.md`. Aktuell kommt keine davon in `.claude/commands/` vor; der
  Umfang entspricht der Spec (AK1). Eigenständige Härtung, außerhalb des Scopes – als Kleinfund in
  `docs/factory/kleinfunde.md` abgelegt (kein ausnutzbares Risiko, Schwelle ADR-043).
- [ ] [Agenten-Anweisung] `tasks/patch-83.diff` (bug-fix.md:59 „Trage in `tasks/task-$ARGUMENTS-*.md` ein") – eine
  Schreibanweisung auf ein Glob-Muster: findet der Agent keine passende Datei, könnte er eine Datei mit literalem `*` im
  Namen anlegen. Gleichwertig zum Vorzustand (auch der alte Pfad existierte nie) und durch die Vorbedingung „Task-Datei
  existiert" abgedeckt; nur Hinweis, keine Änderung nötig.

## Ergebnis
PASSED
