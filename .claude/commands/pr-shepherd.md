# /pr-shepherd – PR-Lifecycle bis Auto-Merge

Führt den aktuellen Branch durch den vollständigen PR-Lifecycle: Review-Kommentare
auflösen, Rebase, CI-Status prüfen, Auto-Merge freigeben – oder deterministisch
stoppen, wenn menschliche Entscheidung nötig ist.

## Kontext laden

Lies zuerst:
- `docs/factory/PROJECT-CONTEXT.md` – Projekt-Name, Git-Remote, CI-Konfiguration
- `tasks/task-$ARGUMENTS-*.md` – Aufgaben-Details, Status
- Aktuellen Branch-Status: `git status`, `git fetch origin` (best-effort), `git log origin/main...HEAD --oneline`
- Offenen PR via `gh pr view`

## Shepherd-Prozess

### Schritt 1: Zustand erfassen

```bash
git status
git fetch origin   # best-effort: frischt origin/main, kein Abbruch bei Offline
git log origin/main...HEAD --oneline
gh pr view
```

Prüfe:
- Gibt es offene Review-Kommentare?
- Ist der Branch noch auf aktuellem `main` (oder hinter ihm)?
- Ist CI grün / laufend / rot?
- Stehen Approvals aus?

### Schritt 2: Review-Kommentare auflösen

Für jeden offenen Kommentar:

1. Kommentar lesen und Intention verstehen
2. Wenn eindeutig umsetzbar: Code ändern, Test anpassen, dann committen **und** pushen
   über den Commit/Push-Seam – nicht über rohes `git commit`/`git push` (fail-closed gegen
   main/master & `--force`, ADR-019):
   ```bash
   bash scripts/factory-commit.sh "fix: address review comment – [Kurzbeschreibung] (task-$ARGUMENTS)"
   ```
3. Wenn widersprüchlich oder unklar:
   ```bash
   bash scripts/raise-interrupt.sh $ARGUMENTS REVIEW_CONFLICT \
     "Widersprüchliche Review-Kommentare: [Kommentar A] vs [Kommentar B]" \
     "Widerspruch im Review klären, dann /pr-shepherd $ARGUMENTS ausführen"
   ```
   → Pipeline stoppt deterministisch. Kein stilles Weiterlaufen.

### Schritt 3: Rebase auf main

Server-seitig aktualisieren – kein lokaler Force-Push nötig (die Regel
„Nie force-pushen ohne Interrupt" bleibt gewahrt). Ein lokales `git rebase`
würde nie im Remote-PR landen, ohne force-zu-pushen:

```bash
gh pr update-branch   # führt den aktuellen main GitHub-seitig in den PR-Branch (kein Force-Push)
```

Bei Merge-Konflikt (Rebase nicht automatisch möglich):
```bash
bash scripts/raise-interrupt.sh $ARGUMENTS MERGE_CONFLICT \
  "Rebase-Konflikt in [Datei(en)] – manuelles Eingreifen nötig" \
  "Konflikt lokal auflösen und pushen, dann /pr-shepherd $ARGUMENTS ausführen"
```

### Schritt 4: CI-Status prüfen

```bash
gh pr checks   # Status der CI-Checks des PRs (oder: gh run list)
```

- **Grün:** weiter zu Schritt 5
- **Laufend:** `gh pr merge --auto` (Schritt 6) wartet ohnehin auf die Checks –
  kein aktives Warten in der Session nötig
- **Rot (flaky Test):** CI-Re-Run anstoßen (`gh run rerun --failed`)
  – max. 1 Re-Run, danach Interrupt
- **Rot (echter Fehler):**
  ```bash
  bash scripts/raise-interrupt.sh $ARGUMENTS CI_FAILURE \
    "CI rot nach Re-Run – [Check und Link aus gh pr checks]" \
    "Ursache des CI-Fehlers beheben und pushen, dann /pr-shepherd $ARGUMENTS ausführen"
  ```

### Schritt 5: Approval-Status prüfen

```bash
gh pr view --json reviewDecision
```

- Wenn alle erforderlichen Approvals vorhanden → weiter
- Wenn Approval aussteht:
  ```bash
  bash scripts/raise-interrupt.sh $ARGUMENTS APPROVAL_PENDING \
    "Approval von [Reviewer] steht noch aus" \
    "Approval einholen, dann /pr-shepherd $ARGUMENTS ausführen"
  ```

### Schritt 5b: Draft-Status – erst in Schritt 6.4

Der PR bleibt bis **nach** dem Push der Abschlussnotiz Draft. Das Auflösen des Drafts löst
den Workflow `factory-task-checkboxes.yml` aus; liefe er vor der Notiz, prüfte er einen Stand mit
offenem `Fertig / PR erstellt` und würde sicher rot (Factory-Issue #76).

### Schritt 6: Abschlussnotiz committen + pushen, dann Merge freigeben

Wenn Schritt 2–5 alle grün. **Reihenfolge ist kritisch (Squash-Merge):** Die
Abschlussnotiz muss auf dem Feature-Branch **committet und gepusht** sein, *bevor*
Auto-Merge aktiviert wird. Sonst landet eine nur lokal geschriebene Notiz **nie auf
`main`** – nach dem Merge liegt die Task-Datei auf `main` und ist nur noch über einen
neuen PR änderbar (Direkt-Commit auf `main` ist verboten). Vorfall: nothra/tch-gastro-services#112/#114.

1. Status-Haken `Fertig / PR erstellt` setzen (Zuständigkeit dieses Skills) und die Notiz in die
   Task-Datei schreiben. Sie nennt nur, was **jetzt** nachgewiesen ist – nie den Merge selbst, der
   erst in 6.5 angefordert und in 6.6 nachgewiesen wird (Factory-Issue #76):
   ```
   PR-Shepherd [Datum]: Gates grün – Draft wird nach diesem Commit aufgelöst und der Merge angefordert.
   ```
2. **Danach** das Merge-Gate lokal prüfen – dasselbe Skript wie der CI-Job `task-checkboxes`. Rot
   (eine Checkbox noch offen) → kein Commit, sondern Interrupt; die Task-Datei bleibt dann mit dem
   gesetzten Haken uncommittet zurück, der Interrupt-Text sagt das:
   ```bash
   bash scripts/checks/task-checkboxes-check.sh || bash scripts/raise-interrupt.sh $ARGUMENTS INCOMPLETE_OUTCOME \
     "Merge-Gate rot: offene Checkboxen in der Task-Datei (Haken und Notiz aus 6.1 noch uncommittet)" \
     "Offene Checkbox abhaken oder als eigene Task erfassen, Task-Datei committen, dann /pr-shepherd $ARGUMENTS ausführen"
   ```
3. Abschlussnotiz committen **und** pushen (Feature-Branch, *vor* dem Merge) – über den
   Commit/Push-Seam, nicht über rohes `git commit`/`git push` (ADR-019):
   ```bash
   bash scripts/factory-commit.sh "docs: pr-shepherd-Abschlussnotiz (task-$ARGUMENTS)"
   ```
4. Draft auflösen: `gh pr merge --auto` lehnt GitHub für einen **Draft-PR** ab. Idempotent, nur wenn
   nötig. Danach auf einen **bestandenen** Lauf von `task-checkboxes` warten: der Push aus 6.3 lief
   noch im Draft (Job übersprungen = grün), und direkt nach dem Auflösen kann der neue Lauf fehlen –
   ein `CLEAN` in 6.5 löste sonst einen Direkt-Merge ohne serverseitiges Gate aus:
   ```bash
   if [ "$(gh pr view --json isDraft -q .isDraft)" = "true" ]; then
     gh pr ready            # Draft → ready for review, bevor Auto-Merge aktiviert wird
   fi
   bash scripts/checks/pr-check-wait.sh task-checkboxes || bash scripts/raise-interrupt.sh $ARGUMENTS CI_FAILURE \
     "Merge-Gate task-checkboxes nicht bestanden oder nicht gelaufen" \
     "Check task-checkboxes im PR prüfen und Ursache beheben, dann /pr-shepherd $ARGUMENTS ausführen"
   ```
5. **Erst dann** den Merge freigeben. Merge-Modus nach PR-Zustand wählen (ADR-030):
   `--auto` lehnt GitHub bei einem **bereits mergebaren** PR (`mergeStateStatus: CLEAN`)
   ab (_„Pull request is in clean status“_) – typisch bei schnellem CI. Zustand vorher
   lesen und **fail-closed** verzweigen (alles außer `CLEAN` → `--auto`):
   ```bash
   MERGE_STATE="$(gh pr view --json mergeStateStatus -q .mergeStateStatus)"
   if [ "$MERGE_STATE" = "CLEAN" ]; then
     gh pr merge --squash          # bereits mergebar → direkt (--auto würde GitHub ablehnen)
   else
     gh pr merge --auto --squash   # Checks laufen noch → GitHub wartet server-seitig
   fi
   ```
6. **Endzustand nachweisen**, bevor eine Freigabe gemeldet wird – mit derselben Prüfung, die
   `run-pipeline.sh` am Ende fährt (Wrapper über `scripts/lib/verify-final-state.sh`, ADR-040): sauber,
   gepusht, nicht Draft, und gemergt **oder** Auto-Merge server-seitig eingeschaltet. Sonst nichts
   melden, sondern eskalieren:
   ```bash
   FINAL_STATE="$(bash scripts/checks/final-state-check.sh)" || \
     bash scripts/raise-interrupt.sh $ARGUMENTS INCOMPLETE_OUTCOME "Endzustand nicht erreicht: $FINAL_STATE" \
       "Genannten Grund beheben, dann /pr-shepherd $ARGUMENTS ausführen"
   ```

## Regeln

- Kein Schritt überspringen
- Nie force-pushen ohne vorherigen Interrupt
- Kein Merge, wenn CI rot oder Approval fehlt
- Widersprüchliche Review-Kommentare immer zu einem Interrupt eskalieren
- **Turns sparen (#171):**
  - Nur die hier dokumentierten Befehle nutzen; andere sind im automatischen Lauf oft nicht freigegeben.
    Review-Kommentare liest `gh pr view --comments`, den Link zum roten Lauf nennt `gh pr checks`.
  - Nicht beobachtend auf die CI warten, außer über `scripts/checks/pr-check-wait.sh` (Schritt 6.4).
  - Einen abgelehnten Befehl nicht in Varianten wiederholen. Geht es ohne ihn nicht weiter: `scripts/raise-interrupt.sh`.
  - Nach bestandenem `final-state-check.sh` berichten und beenden, nicht auf die CI von `main` warten.
- **Jeder Interrupt nennt als viertes Argument die Aktion des Menschen**, endend auf „dann /pr-shepherd $ARGUMENTS
  ausführen" – auch wo der Aufruf hier nur beschrieben ist. Ohne sie empfiehlt `raise-interrupt.sh` einen neuen
  Pipeline-Lauf, der nach einem Stopp in diesem Skill nicht nötig ist (#171).
- **Unter `FACTORY_RUN_MODE=AUTOMATIC` (nicht-interaktiv) niemals eine interaktive Freigabe-/Rückfrage
  stellen.** Jeder nicht autonom auflösbare Blocker wird über `scripts/raise-interrupt.sh`
  eskaliert (deterministischer Stopp, ADR-004). Auf eine Antwort zu warten, die niemand gibt,
  endet sonst als stiller Exit 0 mit ungemergtem PR (Vorfall nothra/tch-gastro-services#212).
- **Keine index-/history-mutierenden Git-Operationen außerhalb der dokumentierten Schritte** –
  insbesondere **kein autonomes `git rm --cached`** o. Ä. Trifft der Push-Gate auf ein fremdes,
  ihn blockierendes getracktes Artefakt (z. B. versehentlich committete Coverage-Ausgaben),
  ist das ein Blocker → `scripts/raise-interrupt.sh` (Typ `PUSH_GATE_BLOCKED`), nicht eine
  eigenmächtige Bereinigung.

## Output

- Offene Review-Kommentare adressiert (committed)
- Branch rebased auf aktuellem main
- CI grün oder Interrupt ausgelöst
- Merge freigegeben oder Interrupt mit Grund

## Hinweis für den automatischen Lauf

Input: Task-ID
Output: Branch merge-ready, Merge freigegeben
Nicht-automatisierbare Zustände (Konflikte, CI-Fehler, fehlende Approvals, ein den
Push-Gate blockierendes fremdes getracktes Artefakt):
→ `scripts/raise-interrupt.sh` aufrufen – Pipeline stoppt deterministisch (ADR-004).
**Nie** stattdessen interaktiv nach Freigabe fragen oder autonom `git rm --cached` ausführen.
