# Task 104: content-guard-token-formate

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Inhaltsprüfung (`scripts/lib/content-guard.sh`, Seam `create_factory_issue`) erkennt präzise Credential-Formate
(GitHub-/Anthropic-/OpenAI-/AWS-/Slack-Token, Private-Key-Kopfzeilen, Bearer-Header) in Gate und Seam, unquotierte
Schlüsselwort-Zuweisungen nur im Seam, und gleicht Env-Werte zusätzlich mit dem Haupt-Worktree ab (Meldung, wenn keine
Env-Datei da ist). Erledigt #104 und #95 gemeinsam. Spec: `docs/specs/spec-104-content-guard-token-formate.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt oder manuell eingeben -->
- [ ] **AK104.1** GitHub-Token (ghp_/gho_/ghu_/ghs_/ghr_/github_pat_ + Mindestlänge) abgelehnt
- [ ] **AK104.2** sk-ant-/sk-/AWS-Key-ID/Slack-Token abgelehnt
- [ ] **AK104.3** PEM-Kopfzeile privater Schlüssel abgelehnt, PUBLIC KEY/CERTIFICATE nicht
- [ ] **AK104.4** Bearer + Literalwert abgelehnt, Variablen/Platzhalter nicht
- [ ] **AK104.5** bloße Erwähnung eines Präfixes bleibt erlaubt (Texte #104/#95)
- [ ] **AK104.6** pre-commit-Check 4 trifft präzise Formate aus derselben Quelle
- [ ] **AK104.7** bisherige Kategorien und #91-Tests unverändert grün
- [ ] **AK104.8** Seam: unquotierte/neue Schlüsselwort-Zuweisungen abgelehnt
- [ ] **AK104.9** Seam: keine Fehlalarme bei Teilwörtern, $- und <-Werten
- [ ] **AK104.10** pre-commit bleibt bei unquotierten Zuweisungen still
- [ ] **AK104.11** Herkunftsfelder mitgeprüft, normaler PR-Link erlaubt
- [ ] **AK104.12** Env-Abgleich bezieht Haupt-Worktree ein
- [ ] **AK104.13** Hinweis auf stderr genau einmal je Aufruf, wenn keine Env-Datei
- [ ] **AK104.14** kein Git-Repo → nur übergebene Wurzel, kein Abbruch
- [ ] **AK104.15** Env-Werte des Haupt-Worktrees nie in Prozessliste/Ausgabe
- [ ] **AK104.16** Fixtures synthetisch, zur Laufzeit zusammengesetzt; Check 4 grün
- [ ] **AK104.17** Mutationsbelege je Format, unquotierter Regel und Fallback
- [ ] **AK104.18** ADR-063-Nachtrag (E46 präzisiert) und Kopfkommentar content-guard.sh
- [ ] **FS104.1** grep-Fehler → pruefung-fehlgeschlagen
- [ ] **FS104.2** unlesbare Env-Datei im Haupt-Worktree → pruefung-fehlgeschlagen
- [ ] **FS104.3** bash 3.2 / GNU- und BSD-grep, kein PCRE
- [ ] **FS104.4** mehrere Treffer → genau eine Kategorie, Reihenfolge wie heute

## Technische Notizen
ADR-063 Nachtrag 2026-12-07, **E60–E65** (Implementierungs-Hinweise dort):
- Zwei Konstanten in `content-guard.sh`: `CONTENT_GUARD_CREDENTIAL_RE` (gemeinsam: alte quotierte Regel + präzise Formate,
  E61) und `CONTENT_GUARD_SEAM_CREDENTIAL_RE` (nur `content_guard_check`, E62). `pre-commit.sh`: Muster-Bezug
  unverändert; Check 4 prüft eine Diff-Kopie mit Leerzeichen hinter dem führenden `+`, damit Token in Spalte 1
  treffen (E66).
- Ganzes Muster weiter `grep -iE` (Präfixe nicht case-sensitiv, E61); linke Grenze `(^|[^A-Za-z0-9_-])` statt `\b`.
- Env-Fallback: `_cg_env_roots` über `git worktree list --porcelain` (E63); Hinweis einmal je Aufruf in
  `create_factory_issue` über `content_guard_env_files` (E64).
- Tests: Werte zur Laufzeit aus Teilen, kein vollständiger Wert als Literal; Drift-Guard Seam-Konstante nicht in
  pre-commit (E65).

## Offene Fragen
- [x] Unquotierte Schlüsselwort-Regel auch im pre-commit-Check 4? → nein, nur im Seam (Ralf, 2026-12-07)
- [x] Env-Fallback? → Haupt-Worktree + Meldung, keine Unterverzeichnisse (Ralf, 2026-12-07)
- [x] Präfix-Formate case-sensitiv? → in `/architecture` entschieden (siehe Technische Notizen)
- [x] Token in Spalte 1 übersieht Check 4 (`^\+` verbraucht das `+`, kein Lookbehind)? → Option 1: Check 4 prüft
  eine Diff-Kopie mit `+` → `+ `, Muster bleibt; ADR-063 E66 (Ralf, 2026-12-07)

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/104-content-guard-token-formate`
Erstellt: 2026-12-07 00:12
