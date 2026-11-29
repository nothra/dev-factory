# Review: Task 60

Geprüft: `git diff origin/main...HEAD` (8 Dateien, reine Doku), gegen `docs/specs/spec-60-lessons-nachtragen-427-428.md`
(AK1–AK11), `PROJECT-CONTEXT.md` → „Konventionen" und `CLAUDE.md`. Drei Perspektiven: Logik/Korrektheit, Qualität,
Architektur/Konsistenz. Belege wurden gegen den Repo-Stand nachgeprüft, nicht nur gelesen:

- `scripts/factory-commit.sh:10,37,89`: `git add -A`, kein `--force` (ADR-019) – L4 sachlich korrekt.
- `docs/factory/adr/019-stage3-commit-seam-report-guard.md` existiert – Verweis in L4 trägt.
- `build-tooling.md` führt Nachträge zu nothra/tch-gastro-services#324, #374, Factory-Task #24 – Lücken beim vierten
  (nothra/tch-gastro-services#372) und sechsten/siebten (Factory-Task #47) Vorkommnis bestätigt; der Kleinfund dazu in
  `docs/factory/kleinfunde.md` stimmt.
- `bash-gotchas.md` hatte noch keinen Abschnitt zu `< <(…)`; Nummer 21 schließt lückenlos an 20 an, steht vor der „Querregel".
- Herkunftsbegriffe: keiner in den hinzugefügten Zeilen. Unqualifizierte `#<nr>` nur als „Factory-Task #24/#37/#47"
  (= dieses Repo). `nothra/tch-gastro-services#447/#444` folgt vorhandener Schreibweise in `INDEX.md` (z. B. `#240/#249`).

## Kritische Findings (müssen behoben werden)

_keine_

## Wichtige Findings (sollten behoben werden)

_keine_

## Nitpicks (optional)

- [ ] [docs/factory/lessons/testing.md:874, docs/factory/lessons/factory-workflow.md:1886, :1898] Die neuen Einträge
  stehen als `###`, die unmittelbar vorangehenden Einträge beider Dateien (testing.md ab Z. 818, factory-workflow.md ab
  Z. 1862) als `##`. Damit erscheinen L1, L4 und L5 in Gliederung/Inhaltsverzeichnis als Unterabschnitte der jeweils
  vorherigen Lesson (z. B. „Floor-Bump" unter „Verhalten unverändert"). Die Spec schreibt `###` vor und beide Dateien sind
  ohnehin gemischt; trotzdem passt `##` zu den Nachbarn. Drei Zeichen Änderung.
- [ ] [docs/factory/guidelines/bash-gotchas.md:557–559] Das RICHTIG-Beispiel nutzt `die`, das die Datei nirgends definiert,
  und setzt `trap … EXIT`, was einen schon vorhandenen EXIT-Trap still ersetzt (vgl. Abschnitt 12). Für ein Kopier-Beispiel
  wäre `|| { echo "git ls-files fehlgeschlagen" >&2; exit 1; }` selbsterklärend; ein Halbsatz zum Trap genügt.
- [ ] [docs/factory/lessons/testing.md:792] Anker für L6 ist die Feindcode-Lesson (Begründung in der Task-Datei schlüssig:
  gleiche Fehlerklasse). AK7 spricht von einer „Mutationsbeleg-Lesson"; ein kurzer Querverweis auf „Positivkontrolle für
  einen Mutations-Fixture …" (testing.md:399) würde den Nachtrag auch von dort auffindbar machen.

## Positives

- Alle sechs Learnings stehen am in der Spec genannten Ziel, je mit Vorfall und **Regel:** in der Form der Ziel-Datei;
  AK1–AK9 inhaltlich erfüllt (AK10/AK11 laut Task-Datei bzw. PR-Body).
- Zählkonflikt bei L2 sauber gelöst: Abweichung von der Spec offen als Q3 dokumentiert, im Nachtrag selbst begründet
  („Gezählt nach der Einzelliste …") und die gefundene Drift korrekt als Kleinfund statt im Scope behoben.
- L3 macht den Test-Anspruch explizit (Producer per Stub brechen, Rot erwarten statt leerer Ausgabe) – genau der Teil,
  der in der Ursprungs-Task fehlte.
- L6 als Nachtrag statt neuem Eintrag, Trigger-Zeile und INDEX-Zeile um den Abwesenheits-Fall erweitert – keine Doppelung.
- L5 ist generisch formuliert („Task mit Änderungsverbot für Factory-Dateien") statt des Ursprungs-Bezeichners.
- INDEX-Zeilen für `factory-workflow.md` tragen Trigger im Gruppenformat (`→ <Skills> – bei <Situation>`).

## Empfehlung

APPROVED
