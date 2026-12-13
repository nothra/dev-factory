# Review: Task 124

Geprüft: `git diff origin/main...HEAD` (11 Dateien, +349/−17) gegen Spec 124 und Factory-ADR-063 Nachtrag 2026-12-13
(E73/E74). Drei Perspektiven: Logik/Korrektheit, Code-Qualität, Architektur/Konsistenz. Die Diff-Größe ist klein,
deshalb liefen die drei Runden ohne Sub-Agenten nacheinander in einer Session.

## Kritische Findings (müssen behoben werden)

_Keine._

## Wichtige Findings (sollten behoben werden)

_Keine._

## Nitpicks (optional)

- [ ] `scripts/start-work.sh:186` – Die Meldung „Unbekannte Aspekt-Labels: ${unknown[*]}" gibt die Labels ohne
  Anführungszeichen aus. Bei `--labels "security, test"` lautet sie „Unbekannte Aspekt-Labels:  test", und das
  führende Leerzeichen als eigentliche Ursache ist nicht zu sehen. Vorschlag: jedes Label quotiert ausgeben
  (`'%s' `). Das Verhalten selbst (kein Trimmen) ist richtig und passt zum Seam.
- [ ] `scripts/start-work.sh:187` – Ist `labels.aspects` ∪ `labels.aspects_extra` leer (Config setzt beide auf `[]`),
  steht hinter „Erlaubt (…):" nichts. Vorschlag: in dem Fall „(keine)" ausgeben. Das ist ein Randfall ohne
  Fehlverhalten, denn der Abbruch stimmt.
- [ ] `scripts/start-work.sh:174` – `2>/dev/null` verwirft die yq-Fehlermeldung. Der Hinweis „(yq? factory.config.yml?)"
  hilft, aber die konkrete Ursache (Zeile im YAML) geht verloren. Andere `factory_cfg_list`-Aufrufe im Skript machen es
  genauso, deshalb ist das hier konsistent und nur ein Kandidat für später.

## Positives

- **Platzierung richtig:** Die Prüfung steht direkt nach dem Argument-Parsing (Z. 207) und damit vor
  `preflight.d` (Z. 255), Fetch, Issue und Worktree. AK124.5 und FS124.3 („in beiden Modi") gelten damit strukturell.
- **CSV-Zerlegung wie im Seam:** dieselbe `%%,*`/`#*,`-Schleife ohne IFS-Änderung, leere Felder werden übersprungen
  (FS124.1). `grep -qxF --` vergleicht wörtlich und ganzzeilig, also ohne Regex- oder Teilstring-Treffer und ohne
  Case-Normalisierung (FS124.4).
- **Fail-closed sauber gelöst:** `a && b` in der Command-Substitution sorgt dafür, dass ein Fehler in einer der beiden
  Listen zum Abbruch führt (FS124.2). Ohne Labels wird die Config gar nicht erst gelesen (AK124.6). Das belegt der Test
  mit kaputter Config ohne `--labels`.
- **Starke Tests:** `assert_rejected_124` prüft Exit, Label, beide Teile der erlaubten Menge, „kein gh-Aufruf" (neues
  `GH_ALL_LOG` im Stub), „kein Worktree" und „kein Branch". Das geschieht für alle drei Eingabewege plus den ID-Modus.
  Der Mutationsbeleg stellt zuerst sicher, dass die Prüfzeile genau einmal vorkommt, und erst dann, dass die Mutante
  durchlässt. So kann er nicht durch eine umformulierte Zeile still grün werden (Lesson Factory-Task #23).
- **Fixture-Hygiene:** `factory.config.yml` der Fixture wird am Blockende per `git checkout` zurückgesetzt, und jeder
  Lauf nutzt eine eigene Worktree-Basis und Beschreibung.
- **Guard AK-I3 nachgezogen statt gelöscht:** Er bewacht jetzt nur noch den Seam (E74). Der Kommentar verweist auf
  die neuen Tests.
- **Architektur:** E73/E74 sind sauber begründet (Seam bekommt `kleinfund`/`lesson-vorschlag` über
  `create_factory_issue`). Die verworfenen Alternativen sind genannt, und D3 ist ausdrücklich eingeschränkt.
- **Projektregeln eingehalten:** Neue Dateien (`docs/specs/**`, `tasks/**`) sind über die vorhandenen
  OWNERSHIP-Globs abgedeckt. Herkunftsverweise sind qualifiziert (`nothra/tch-gastro-services#…`). Der CHANGELOG-
  Eintrag enthält einen konkreten Migrationshinweis für Konsumenten (`labels.aspects_extra` oder weglassen).
  `git-workflow.md` als kanonische Quelle ist mitgezogen.
- **Patch-Workflow für `.claude/**`** wurde eingehalten und in der Task-Datei dokumentiert.

## Empfehlung

APPROVED
