# Security Review: Task 72

Geprüft: `git diff origin/main...HEAD` (OPERATING-Anhang, Guard „#72" in `scripts/checks/tests/run-tests.sh`,
Spec, Task-Datei, Review-Report). Threat Surface: Doku plus ein Self-Test ohne Eingaben von außen.

## Kritische Findings (Blocker)
- keine

## Wichtige Findings
- keine

## Hinweise
- [x] [Security Misconfiguration / Doku] Die Änderung **stärkt** die Sicherheitsaussage: Der alte Anhang stufte
  `protect-main` als „optionale Hygiene, Priorität niedrig" ein – das lud dazu ein, die einzige fail-closed Durchsetzung
  auf `main` wegzulassen. Der neue Text stimmt mit Factory-ADR-029 überein (geprüft: ohne Bypass-Actors, auch für
  Admins, 0 Approvals, nur Squash, Required Checks, Force-Push/Löschung blockiert) und mit §0.7 (`factory-integrity` als
  Required Check im Konsumenten). Kein Handlungsbedarf.
- [x] [Command Injection] Guard „#72": `awk`-Muster, Anker und Verbotsliste sind feste Literale; `$OPERATING_MD`,
  `$TMP_72` und alle Pfade stehen in Anführungszeichen. Keine Fremdeingabe, kein `eval`. Kein Handlungsbedarf.
- [x] [Temp-Dateien] `mktemp -d` plus `rm -rf "$TMP_72"` (gequotet) – dasselbe Muster wie die übrigen Guards der Suite.
  Kein Handlungsbedarf.
- [x] [Secrets / Sensitive Data] Diff nach Token-/Passwort-/Key-Mustern durchsucht: keine Treffer. Keine neuen Dependencies.
- [x] [Information Disclosure] Der Anhang nennt keine Infrastruktur-Details; projektspezifische Deploy-Angaben sind
  entfernt und auf `docs/project/betrieb.md` verwiesen.

Keine Out-of-Scope-Findings – weder Issue noch `kleinfunde.md`-Eintrag nötig.

## Ergebnis
PASSED
