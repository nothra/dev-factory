## Codify-Report: Task 91

### Neue Regeln hinzugefügt
- `docs/factory/guidelines/bash-gotchas.md` #23 – `shopt -p` liefert Exit 1 bei ausgeschalteter Option, `restore="$(shopt -p …)"`
  bricht unter `set -e`; stattdessen `shopt -q`, Test unter `set -euo pipefail` mit beiden Ausgangszuständen – wegen: Regression
  im Rework (Review Runde 2), der Test lief ohne `-e`.
- `docs/factory/lessons/testing.md` + Zeile in `lessons/INDEX.md` (Gruppe `testing.md`) – Ein Rework, der einen Filter vor eine
  bereits getestete Prüfung setzt, entleert deren Negativ-Tests (`KURZ=abc` ohne Secret-Namen); Fixture muss die neue Bedingung
  erfüllen, Mutationsbeleg auf die ursprüngliche Prüfung, zugesagte Eigenschaften (Groß-/Kleinschreibung) brauchen eigenen Fall –
  wegen: Review Runde 4, Testlücke aus Rework `7a54f99`.

### Keine Änderungen nötig
- Zuordnungsregel, Labels und ADR-063-Nachtrag sind Teil der Task selbst, keine zusätzliche Lesson.
- Die Review-Muster „Regel-Kopien statt Verweis" (E43) wurden durch Drift-Guards in der Task abgefangen.

### Folge-Arbeit
- H4 (Labels im F8-Eintrag): bereits als Kleinfund in `docs/factory/kleinfunde.md`.
- **Noch offen, kein Issue angelegt** (Anlage über den Seam in dieser Session nicht freigegeben, Entwürfe in
  `tasks/security-91.md`): (1) Sichtbarkeit von Herkunftsblock und Fund-Text im öffentlichen Factory-Repo entscheiden (H1);
  (2) Inhaltsprüfung um Token-Präfixe, Private Keys und Env-Fallback erweitern (H2+H3). Beide `enhancement` + `security`.

### Empfehlung für nächste Features
- Bei Rework mit neuer Vorbedingung vor einer Prüfung die Negativ-Tests der Prüfung gezielt durchgehen, bevor `/review` läuft.
- Kleine Gate-Helfer, die Shell-Optionen des Aufrufers ändern, von Anfang an unter `set -euo pipefail` testen.
