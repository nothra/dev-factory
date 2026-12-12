# Review: Task 83

Geprüft: `scripts/checks/tests/factory-lock-83-tests.sh` (neu), `tasks/patch-83.diff` (neu, 115 Zeilen), Spec/Task.
Grenze: `git apply --check` und der Lauf gegen den gepatchten Baum waren in dieser Session nicht freigegeben –
Patch statisch gegen die Live-Skills (Zeilennummern aus dem Guard-Lauf) und die Bestandstabelle geprüft.
Live-Lauf des Guards (ungepatcht): 4 grün, 19 rot – exakt der in der Task belegte RED-Stand.

## Kritische Findings (müssen behoben werden)
Keine.

## Wichtige Findings (sollten behoben werden)
- [ ] `tasks/patch-83.diff` – Der Patch ist noch nicht angewendet; AK1–AK4 sind bis dahin nicht belegt (19 rote
  Prüfungen). Der Mensch führt `git apply --check tasks/patch-83.diff`, `git apply tasks/patch-83.diff` und danach
  `bash scripts/checks/tests/factory-lock-83-tests.sh` (erwartet 23 grün) aus, committet die Skills und entfernt
  die Patch-Datei, bevor der PR entsteht (sonst liegt `patch-83.diff` im PR). Das ist der Blocker aus der Task-Datei,
  kein Code-Defekt.

## Nitpicks (optional)
- [ ] `factory-lock-83-tests.sh:27` – Die Regex fängt nur die Schreibweisen `$ARGUMENTS` und `<id>`. `${ARGUMENTS}`,
  `<task-id>` oder `$TASK_ID` würden durchrutschen. Für den Bestand reicht sie (Spec-Scope nennt genau diese zwei);
  bei künftigem Rückfall in einer anderen Schreibweise wäre eine Erweiterung ein Einzeiler.
- [ ] `factory-lock-83-tests.sh:92` – `hits=($REPO_83/$glob)` expandiert unquotiert; ein Pfad mit Leerzeichen im
  `mktemp`-Ergebnis würde splitten. Auf macOS/Linux unkritisch (`mktemp -d` liefert keine Leerzeichen), der
  `SC2206`-Disable ist begründet kommentiert.
- [ ] `factory-lock-83-tests.sh:117–125` – Die Mutationen nutzen `grep -nF | head -n1`: bei mehreren Stellen im Skill
  wird nur die erste zurückgesetzt. Genügt für den Beleg (ein Treffer reicht, damit der Guard rot wird).
- [ ] `factory-lock-83-tests.sh:72–73` – `grep -c` bei fehlender Datei liefert leer (durch `${…:-0}` abgefangen),
  die Meldung zeigt dann `0/0`; ein fehlender Skill ist damit rot, aber nicht als „fehlt" benannt. Kosmetisch.
- [ ] Der Patch lässt `tasks/review-$ARGUMENTS.md` unberührt (korrekt: ohne Namenszusatz, Spec „Nicht inbegriffen").

## Positives
- Bestandstabelle der Spec und Patch decken sich stellengenau (architecture 0/1, bug-fix 2/0, codify 1/0,
  implement 1/1, pipeline 2/1, pr-shepherd 1/0, refactor 1/0, release-notes `<id>`-Variante, requirements 1/0,
  review 1/1, security-review 1/0, test 1/1); die Zeilen im Guard-Lauf (z. B. `bug-fix.md:10`/`:59`,
  `pipeline.md:12/13/63`) passen zu den Hunk-Köpfen.
- Commit-Message-Bezeichner `(task-$ARGUMENTS)` bleiben unberührt (AK5, Scope).
- Guard scannt per Glob alle `*.md`, ist fail-closed (leeres/fehlendes Verzeichnis → rot) und hat Mutationsbelege auf
  das Muster mit Namenszusatz inkl. Datei:Zeile-Prüfung – die Mutation arbeitet auf einer Kopie, nie am echten Baum.
- AK2 prüft das Muster tatsächlich gegen ein Probe-Repo mit `task-6-…`/`task-67-…` statt nur den String.
- Eigene Testgruppe statt Verlängerung der 10 000-Zeilen-`run-tests.sh`; wird per Glob
  (`run-tests.sh:42`) gestartet; Ownership über `scripts/checks/tests/**` abgedeckt, keine neue OWNERSHIP-Zeile nötig.
- Keine projektspezifischen Begriffe, Spec-Entscheidung (Muster statt aufgelöster Pfad) schlüssig begründet.

## Empfehlung
APPROVED
