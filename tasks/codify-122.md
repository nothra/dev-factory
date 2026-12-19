## Codify-Report: Task 122

### Neue Regeln hinzugefügt
- `docs/factory/lessons/build-tooling.md` (+ Zeile in `lessons/INDEX.md`) – Ignore-Muster, die sich nur durch
  Groß-/Kleinschreibung von getrackten Namen unterscheiden, in Test-Repos mit `core.ignorecase false` prüfen; Fragment-Änderung
  braucht `factory-sync.sh --compose` – wegen: macOS-Falle (`core.ignorecase=true`) und Compose-Drift im Blocker 2026-12-19.

### Keine Änderungen nötig
- Unqualifiziertes `#122` im ausgelieferten Fragment (Review-Runde 2): die Regel steht bereits in `PROJECT-CONTEXT.md` →
  „Konventionen" und `lessons/INDEX.md`; ein Einzelfall, keine neue Regel.
- Security-Review ohne Finding; Refactoring ohne Änderung.

### Empfehlung für nächste Features
Bei Änderungen am Fragment `gitignore.factory` direkt `--compose` und `--compose --check` einplanen.
