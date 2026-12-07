## Codify-Report: Task 104

### Neue Regeln hinzugefügt
- `docs/factory/lessons/testing.md` + Index-Zeile in `lessons/INDEX.md` – Mutationsbeleg auf Muster-Konstanten (Ersatzteil über
  Variablen, Vorbedingung + Positiv-Gegenprobe), AK-Negativfälle für jeden neuen Regel-Zweig, Bezeichner treffen die eigene Regel
  nicht – wegen: kaputte Mutante (R1), Beleg vor der Konstante schon grün und fehlender `$`/`<`-Ausschluss im quotierten Zweig (R2),
  Commit-Blockade durch `_CG_FMT_PRIVATE_KEY=`.
- Kleinfund `LC_ALL=C` für grep (unverifiziert) bereits durch `/security-review` in `docs/factory/kleinfunde.md` abgelegt.

### Keine Änderungen nötig
Guidelines/CLAUDE.md: keine generische Regel; der Circuit Breaker (3/3) lief regulär, die Review-Funde waren Präzisierungen.

### Empfehlung für nächste Features
Bekannte Heuristik-Grenzen (quotiertes `"$VAR"` trifft weiterhin, weitere Credential-Formate) bleiben ohne Issue
(Entscheidung Ralf, 2026-12-07).
