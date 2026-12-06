## Codify-Report: Task 92

### Neue Regeln hinzugefügt
- `docs/factory/lessons/testing.md` + `lessons/INDEX.md` – Gate-Ausnahme, die sich auf eine vom Committer änderbare Datei
  stützt (gestagtes `factory.lock`), braucht eine vertrauenswürdige Gegenquelle, sichtbare Meldung und einen Negativtest;
  eine Gegenprobe, die ein Umgehen zeigt, ist ein Befund – wegen: `/security-review`, wichtiges Finding zur
  E59-Ausnahme in `pre-commit.sh` (ein Test schrieb den Bypass als „Gegenprobe" fest).
- `docs/factory/lessons/factory-workflow.md` + `lessons/INDEX.md` – Headless-Pipeline: Vorlagen unter `.claude/`-Pfaden
  (auch `templates/.claude/**`) und Löschungen getrackter Dateien gehören von Anfang an in `tasks/patch-<id>.diff`;
  Zwischenstand vor dem Neustart committen – wegen: erster `/implement`-Lauf brach an fehlenden Freigaben ab,
  Neustart scheiterte am Pre-flight (unsauberer Arbeitsbaum).

### Kleinfunde (`docs/factory/kleinfunde.md`)
- „Manifest-Pfade unter `.git/` werden nicht abgelehnt" (`/security-review`, out of scope)
- „Manifest-Pfade werden nach dem Klon nicht erneut auf Symlinks geprüft" (`/security-review`, out of scope)
- „`/codify` scheitert bei umfangreichen Review- und Security-Reports am Turn-Limit" (Pipeline-Abbruch zu Task 92)

### Offen – braucht die Freigabe des Menschen
- **Issue „Serverseitige Secret-Erkennung als Rückfallebene für das lokale pre-commit-Gate einrichten"**
  (`enhancement` + `security`, Abgrenzung zu #85) – oberhalb der Schwelle (Sicherheits-Rückfallebene), in der
  nicht-interaktiven Session nicht angelegt; Anlage nur nach Freigabe im Chat.
- **Wichtiges Security-Finding zur E59-Ausnahme** (gestagtes, von Hand ergänztes `factory.lock` nimmt beliebige Pfade still
  aus Check 1–4 aus): laut Report vor dem Merge beheben (protected-findings-Abgleich + sichtbare Warnung + Negativtest)
  oder in ADR-063 E59 als Restrisiko inkl. neuer Pfade festhalten. Entscheidung des Menschen.

### Bestehende Regeln bestätigt (keine neue Lesson)
- Unqualifizierte Fremd-Referenzen (`#262`), fehlender CHANGELOG-Eintrag und Spec↔ADR-Drift (E59) sind durch vorhandene
  Lessons abgedeckt (`lessons/factory-workflow.md`); sie wurden in den Review-Runden gefunden und behoben.

### Empfehlung für nächste Features
- Bei Tasks mit neuen Vorlagen oder gelöschten Dateien den Patch-Umfang schon in `/requirements` als eigenes AK benennen.
- Gate-Lockerungen (Ausnahmen vom Scan) vor `/implement` in `/architecture` gegen das Angreifer-Modell „Committer
  ändert die Referenzdatei mit" prüfen.
