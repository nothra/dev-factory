# Security Review: Task 60

> Diff `origin/main...HEAD`, 9 Dateien, nur Markdown: Lessons und Guideline in `docs/factory/`, ein Kleinfund, Spec,
> Review-Report, Task-Datei. Keine Skripte, Gates, Workflows, Hooks, Config oder Dependencies geändert.
> Angriffsfläche: keine ausführbare. Geprüft wird, ob die neuen Regeln zu unsicherem Verhalten anleiten, ob Code-Beispiele
> unsichere Muster vorführen und ob der Diff Secrets oder Herkunftsbegriffe enthält.

## Kritische Findings (Blocker)

_keine_

## Wichtige Findings

_keine_

## Hinweise

- [x] [Input/Injection – Doku-Beispiel] `guidelines/bash-gotchas.md` §21: Das RICHTIG-Beispiel ist sicherheitlich korrekt.
  `mktemp` statt eines festen Temp-Pfads (keine Symlink- oder Race-Angriffsfläche), `-z`/`read -d ''` für Pfade,
  Variablen gequotet, Producer-Fehler fail-closed (`|| die`). Die Regel selbst härtet: Sie schließt eine fail-open-Klasse
  in Prüfungen. Dass `trap … EXIT` einen vorhandenen EXIT-Trap überschreibt, ist ein Robustheitsdetail ohne
  Sicherheitswirkung und als Review-Nitpick 2 schon bewusst entschieden. Kein Handlungsbedarf.
- [x] [Prozess-Regeln] Die neuen Regeln schwächen keine Kontrolle. L4 (`factory-commit.sh` mit `git add -A`) bestätigt,
  dass Force-Push verweigert wird (Factory-ADR-019), und rät, `git status` vor dem Commit zu prüfen. Damit sinkt auch das
  Risiko, versehentlich etwas mitzucommitten. L5 leitet Funde auf den Seam `create_issue_idempotent` um und umgeht ihn
  nicht. L2 verschärft das Aufräumen von Wegwerf-Dateien. Kein Handlungsbedarf.
- [x] [Secrets / Sensitive Data] Diff gescannt auf Token-, Passwort-, Key-, Private-Key- und E-Mail-Muster: keine Treffer.
  Keine personenbezogenen Daten.
- [x] [Herkunftsbegriffe, AK9] Keine der gesperrten Herkunftsbegriffe in den hinzugefügten Zeilen. Jedes `tch-gastro`
  steht entweder als qualifizierter Verweis `nothra/tch-gastro-services#<nr>` oder als dessen Platzhalter in Spec bzw.
  Task-Datei.
- [x] [Wegwerf-Artefakte] Im Arbeitsbaum liegt `tasks/telemetry-raw-60-20261129T080431Z.tmp.txt`. Die Datei ist
  gitignoret und nicht im Diff, also kein Commit-Risiko. Die Pipeline erzeugt sie, diese Review hat sie nicht angelegt.
  Die Review hat selbst keine Wegwerf-Dateien angelegt.
- [x] [Dependencies / Error Handling] Nicht betroffen: keine neuen Abhängigkeiten, kein Code mit Fehlerausgabe.

## Out-of-Scope-Funde

Keine. Der Kleinfund in `docs/factory/kleinfunde.md` (fehlende Nachträge zu den Wegwerf-Vorkommnissen) ist reine
Doku-Drift ohne Sicherheitsbezug und liegt richtig in der Sammeldatei (Schritt B).

## Ergebnis
PASSED
