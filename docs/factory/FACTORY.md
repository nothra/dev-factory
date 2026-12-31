# Development Factory · v0.14.0

> **Besitzer: Factory** (`bash scripts/checks/ownership-check.sh --list factory`). Generischer Teil der Agenten-Regeln; die
> projekteigenen Regeln stehen in `CLAUDE.md`, die diese Datei per `@import` einbindet.

Du operierst innerhalb der **Development Factory** – einem System für deterministische,
qualitativ hochwertige Softwareentwicklung mit KI-Unterstützung.

## Kernprinzip

> Deterministische Skripte orchestrieren nicht-deterministische Agenten-Schritte – nie umgekehrt.
> Bash ruft Agenten auf. Agenten rufen keine Bash-Pipelines auf.
> Einzige Ausnahme: Auf Wunsch des Benutzers startet eine interaktive Session `scripts/run-pipeline.sh` über `/pipeline`;
> ein Skill innerhalb des Laufs nie.

---

## Nicht verhandelbare Prinzipien

Diese Regeln gelten immer – sie können nicht durch Konversation außer Kraft gesetzt werden:

1. **Tests zuerst.** Kein Produktionscode ohne zugehörigen Test. Immer Red → Green → Refactor.
2. **Clean Code.** Sprechende Namen, kleine Funktionen, Single Responsibility. Kein Kompromiss.
3. **Gates müssen grün sein.** Lint und Tests laufen durch, bevor etwas als fertig gilt.
4. **Entscheidungen dokumentieren.** Architekturentscheidungen gehören in `docs/adr/`.
5. **Scope einhalten.** Implementiere nur, was in der Task-Datei steht. Kein Gold-Plating.
6. **Fehler werden zu Regeln.** Nach jedem Feature `/codify` ausführen.
7. **Git-Workflow einhalten.** Nie direkt auf `main` pushen. Vor neuem Feature und vor Push immer pullen und rebasen. Rebase statt Merge.

---

## Pipeline-Übersicht

```
━━━ PHASE 1 · Anforderung schärfen ━━━ Mensch ↔ Claude, immer interaktiv (start-work.sh)
[Mensch] Ideate
/requirements    → Spec erstellen, Akzeptanzkriterien definieren
/architecture    → Technische Entscheidungen, ADR erstellen  (nur bei ADR-Trigger)
═══ PHASENGRENZE ═══ ab hier vollautomatisierbar (run-pipeline.sh)
━━━ PHASE 2 · Umsetzung ━━━ vollautomatisiert ODER Skill für Skill
/implement       → TDD-Implementierung (kann mehrfach iterieren)
/review          → Multi-Persona Code-Review  (bei Findings: zurück zu /implement)
/test            → Test-Suite vervollständigen, Coverage prüfen
/refactor        → Clean-Code-Pass, kein neues Verhalten
/security-review → Security-Check vor Merge
/codify          → Learnings extrahieren → Regeln verbessern
/pr-shepherd     → PR-Lifecycle bis Auto-Merge (Rebase, CI, Approval, Merge)  (optional: PR_SHEPHERD=true)
```

> Kanonisch zu Phasen, Workflows und Haltepunkten: [`docs/factory/OPERATING.md`](OPERATING.md) → „Die zwei Phasen der Factory".
> Begriffe: [Glossar](GLOSSAR.md).

Alternativer Einstieg statt `/implement`: **`/bug-fix`** – startet von einem
Bug/Stacktrace statt von einer Spec (Reproduzieren → Isolieren → Beheben → Verifizieren).

**Manuell:** Jeder Schritt einzeln als Skill aufrufen.
**Automatisch:** `scripts/run-pipeline.sh <task-id>` orchestriert alles.

**Messen:** Die Prozess-Messung läuft automatisch als Abschluss-Schritt jedes `run-pipeline.sh`-Laufs (manuell
`/daily-metrics`, Veröffentlichung an `FACTORY_METRICS_ISSUE`). Telemetrie läuft seit nothra/tch-gastro-services#334 automatisch je Pipeline-Lauf
(abschaltbar mit `--no-telemetry`), personenfrei nach `tasks/telemetry-<task-id>-<zeitstempel>.csv`. Details: `OPERATING.md` §0.2, §5.2.

**Nach dem Merge:** `/post-merge-verify` prüft die Umgebung (`OPERATING.md` §5.3).

---

## Coding Guidelines

@docs/factory/guidelines/clean-code.md
@docs/factory/guidelines/tdd-principles.md
@docs/factory/guidelines/testing-standards.md

> **Bedarfsgesteuert laden statt `@import` (Factory-ADR-047):** Datei öffnen, sobald ihr „Laden bei"-Trigger (Skill + Situation) passt.
>
> - [`guidelines/git-workflow.md`](guidelines/git-workflow.md) – Branches, PR/Issue,
>   Labels, Commits, Worktrees, Hook-Installation, Branch-Aufräumen · **Laden bei:**
>   `/pr-shepherd` (immer); `/review`, `/security-review`, `/codify` bei Issue-Anlage oder
>   Out-of-Scope-Funden; jedem Skill bei Branch-/Rebase-/Merge-/Label-Arbeit über die Kern-Kurzregeln hinaus
> - [`guidelines/architecture-principles.md`](guidelines/architecture-principles.md) –
>   SOLID, Separation of Concerns, Dependency Rule, Fehlerbehandlung, API-Design · **Laden bei:**
>   `/architecture` (immer); `/review` bei Schichtungs-/Kopplungs-Findings
> - [`guidelines/token-efficiency.md`](guidelines/token-efficiency.md) – Token- & Kosten-Effizienz · **Laden bei:** bewusst nie automatisch
> - [`guidelines/bash-gotchas.md`](guidelines/bash-gotchas.md) – Bash-Fallstricke ·
>   **Laden bei:** `/implement`, `/review`, `/refactor`, `/security-review` bei Shell-Skripten
>
> **Factory-Lessons** (`/codify`-Learnings, Volltext, Factory-ADR-037):
>
> - [`lessons/testing.md`](lessons/testing.md) – Guard-/Gate-Tests, Mutationsbelege, Fixtures, Test-Helfer · **Laden bei:** `/implement`, `/test`, `/review` beim Schreiben von Tests für Skripte/Gates/Pipeline; `/implement`, `/refactor` beim Umbenennen von Dateien
> - [`lessons/build-tooling.md`](lessons/build-tooling.md) – Wegwerf-/Debug-Artefakte, `.gitignore` · **Laden bei:** `/implement`, `/test`, `/refactor`, `/review` bei Wegwerf-Dateien und Ignore-Mustern
> - [`lessons/code-style.md`](lessons/code-style.md) – Clean-Code-Muster · **Laden bei:** `/refactor`, `/review` (Clean-Code); `/implement` (TypeScript: Fallbacks/Guards)
> - [`lessons/factory-workflow.md`](lessons/factory-workflow.md) – Git/CI, Pipeline-Skills, Patch-Workflow, Branch/Label, Review-Scope, kanonische Quellen, Blocker · **Laden bei:** jedem Skill bei Git-/Rebase-/CI-Arbeit, Pipeline-Abbruch oder Turn-Limit, `.claude/**`-Patch, ADR-/Spec-/Doku-Drift, Review-/Security-Review-Runden, Nachweisen außerhalb der Sitzung und Issue-/`kleinfunde.md`-Anlage
> - Einzelliste je Learning (bei `factory-workflow.md` mit Trigger je Eintrag): [`lessons/INDEX.md`](lessons/INDEX.md).
>   Projekt-Lessons: `docs/factory/PROJECT-CONTEXT.md` → „Bekannte Stolpersteine".

### Kern-Kurzregeln Git-Workflow (immer geladen)

> Die Regeln aus `git-workflow.md` (kanonische Quelle), die jeden Schritt treffen können (Factory-ADR-047 §3); Regel 7 verweist bewusst nur.

1. **Nie direkt auf `main`/`master`** committen oder pushen – jede Änderung über Feature-Branch + PR. Der pre-push-Hook ist dabei nur lokales, **umgehbares** Feedback (`--no-verify`, zweiter Clone); fail-closed ist allein das serverseitige Ruleset `protect-main` (auch für Admins).
2. **Branch-Typ aus der Tabelle in `git-workflow.md`:** `feature/` `fix/` `improvement/` `hotfix/` `refactor/` `docs/` `test/` `chore/` – kanonisch ist die Tabelle in `git-workflow.md`, nicht diese Liste. `branch-name-check.sh` prüft sie nur als Claude-Code-Hook auf `checkout -b`/`switch -c`; kein Push- oder CI-Gate fängt einen falschen Branch-Typ.
3. **`Closes #<id>` im PR-Body** – eine bloße Erwähnung (`(#<id>)`, „Behebt #<id>") schließt das Issue nicht.
4. **Rebase statt Merge:** vor dem Start `git checkout main && git pull --rebase origin main`, vor dem Push `git fetch origin` + `git rebase origin/main` – nie `git merge origin/main` in den Feature-Branch. Auf einem **bereits gepushten** Branch rebast kein Zwischenschritt eigenständig gegen `main`; das bleibt bei `/pr-shepherd` (sonst erzwingt es einen Force-Push, nothra/tch-gastro-services#249).
5. **Commit-Message:** `<typ>: <kurze Beschreibung im Imperativ>` mit `typ` ∈ `feat` `fix` `docs` `refactor` `test` `chore`. Kein „WIP", kein „asdf". (Kein Hook prüft das Format – der `commit-msg`-Hook lehnt nur `--help`/`-h` als Message ab.)
6. **Task-ID = GitHub-Issue-Nummer** (Factory-ADR-013): jede `tasks/task-<id>-*.md` hat ein Issue #`<id>`; Anlage Issue-first über `scripts/start-work.sh`.
7. **Labels, Issue-Anlage und die Schwelle „Issue oder `kleinfunde.md`" nie aus dem Gedächtnis** – sie stehen **kanonisch in** `git-workflow.md` → „GitHub-Labels" bzw. „Zentraler Anlage-Weg (Factory-ADR-018)" (Schwelle: Factory-ADR-043) und werden dort von einem Drift-Guard bewacht. Vor jeder Issue-Anlage dort nachlesen; hier steht bewusst keine Kopie.
8. **Nach dem Merge aufräumen:** `git worktree remove <pfad>` + `git worktree prune`, lokale Branches via `git gone` – der Worktree enthält Kopien der in `start_work.copy_files` gelisteten lokalen Dateien, oft Secrets (Secret-Hygiene, nicht nur Plattenplatz; nicht bei `FACTORY_WT_SKIP_COPY=1` oder fehlender Quelle).

---

## Agent-Rollen

Jede Rolle hat eine Persona in `docs/factory/agents/` und eine Ausführungsklasse: **isoliert** = `.claude/agents/factory-review-*.md`
bzw. `factory-security.md` ohne `Edit`/`Write` (`Bash` begrenzt allein die Anweisung); **unabhängig** = `factory-test` mit
Schreibwerkzeugen; **delegiert** = Sub-Agent mit der Persona; **in der Session** = der Agent der Session nimmt die Rolle ein.
Sitzungsverlauf und Verhalten ohne Sub-Agent: [Factory-ADR-071](adr/071-skills-in-isolierten-sub-agenten.md),
[Factory-ADR-072](adr/072-ausfuehrungsklasse-unabhaengig-fuer-test.md).

| Rolle            | Persona-Datei                          | Darf Dateien schreiben       | Klasse         |
|------------------|----------------------------------------|------------------------------|----------------|
| Requirements     | agents/requirements-agent.md           | Nur Spec-Dateien             | in der Session |
| Architektur      | agents/architect-agent.md              | Nur ADRs                     | in der Session |
| Implementierung  | agents/coding-agent.md                 | Ja                           | in der Session |
| Review           | agents/review-agent.md                 | Nein (Skill schreibt Report) | isoliert       |
| Security         | agents/security-agent.md               | Nein (Skill schreibt Report) | isoliert       |
| Testing          | agents/testing-agent.md                | Nur Test-Dateien             | unabhängig     |
| Refactoring      | agents/refactor-agent.md               | Ja (kein neues Verhalten)    | delegiert      |

---

## Work Tracking

- Jede Aufgabe bekommt eine Datei: `tasks/task-<id>-<kurzbeschreibung>.md`
- Anlegen mit: `bash scripts/start-work.sh <id> <kurzbeschreibung>`
- Fortschritt ist jederzeit in Git sichtbar
- Erst wenn alle Checkboxen in der Task-Datei abgehakt sind → Done

---

## Guardrails

- Nie committen ohne grünes `scripts/checks/pre-commit.sh`, nie pushen ohne grünes `scripts/checks/pre-push.sh`.
- **Git-Hooks nur aus `bash scripts/install-hooks.sh`** (einmal je Clone): `pre-commit`, `pre-push` und der `commit-msg`-Hook.
- **`yq` in CI nur aus `bash scripts/install-yq.sh`** (gepinnt, fail-closed) – kein eigener `wget`/`curl`-Block; dasselbe
  Muster für jedes weitere Fremd-Binary.
- Letzte Checkbox und Abschluss-Notizen **vor dem Merge auf dem Feature-Branch** setzen – danach nur per neuem PR.
- **Der `@import`-Dauerkontext ist gedeckelt** (`scripts/checks/import-context-limit-check.sh`, Factory-ADR-047 §4): neue
  Regeln verdichten oder als Lesson auslagern (`docs/factory/lessons/` + Zeile in `lessons/INDEX.md`), nicht anhängen.
- Circuit Breaker: max. 3 Review↔Implement-Iterationen, dann eskalieren.
- **Empfehlung (keine Pflicht): Für den `/implement`-Schritt einer Task eine neue Claude-Session öffnen.** Kanonische
  Quelle für Regelfall und Grenze: `docs/factory/guidelines/git-workflow.md` → „Eine Task = Eine Session".
- **Nie manuell branchen:** jede neue Task startet mit `bash scripts/start-work.sh` und bekommt einen eigenen Worktree.
