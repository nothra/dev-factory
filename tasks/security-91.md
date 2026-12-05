# Security Review: Task 91

Geprüft: `git diff origin/main...HEAD` mit Stand `fba5d8a`. Gelesen wurden `scripts/lib/content-guard.sh`,
`scripts/lib/create-issue.sh`, `scripts/checks/pre-commit.sh` (verglichen mit `origin/main`), `fl_upstream_repo`, ADR-063
E42–E50, Spec FS91.1–4 und die geänderten Skill- und Guideline-Texte. Seam-Tests `factory-lock-91-tests.sh`: 109 grün / 0 rot.

## Kritische Findings (Blocker)

_(keine)_

## Wichtige Findings

_(keine)_

## Hinweise

- [ ] [Informationsabfluss] **H1: Herkunftsblock und Fund-Text werden im öffentlichen Factory-Repo sichtbar.**
  `_cri_herkunft` (`scripts/lib/create-issue.sh:375`) und `_cri_pr_url` (`:275`) schreiben den Slug des Konsumenten und
  die PR-URL in ein Issue im Factory-Repo. Das Factory-Repo ist öffentlich (ADR-063), ein Fund ist danach nicht rückholbar.
  Bei einem privaten Konsumenten werden damit sein Name, die Factory-Nutzung und der fachliche Inhalt des Funds öffentlich.
  Weder E45 noch die Spec regeln das. Die Entscheidung liegt beim Menschen: (a) akzeptieren und in
  `git-workflow.md` → „Fund-Ablage" ausdrücklich festhalten oder (b) ein Config-Schalter, der Slug und PR-URL auf
  `unbekannt` setzt. Spätestens vor T2b-3 (nothra/tch-gastro-services#441) klären. → Out-of-Scope, **Issue**
  (siehe „Ablage").
- [ ] [Secret-Handling] **H2: Die Credential-Heuristik ist schmal.** `CONTENT_GUARD_CREDENTIAL_RE`
  (`scripts/lib/content-guard.sh:18`) erkennt keine Token mit festem Präfix (GitHub-PAT, `sk-`, AWS-Key-ID,
  Slack), keine PEM-Kopfzeilen, kein `Authorization: Bearer` und keine Zuweisungen ohne Anführungszeichen. Das Muster
  stand vorher genauso in `pre-commit.sh`. Seit diesem PR schützt es zusätzlich den Weg in ein öffentliches Repo. Die
  Grenze ist bewusst akzeptiert (W1-Entscheidung), dieser Diff hat sie nicht eingeführt. → Out-of-Scope, **Issue**
  (zusammen mit H3).
- [ ] [Secret-Handling] **H3: Der Env-Abgleich entfällt ohne Meldung, wenn der Worktree keine `.env*` hat.**
  `_cg_env_files` (`scripts/lib/content-guard.sh:68`) liest nur die Wurzel aus `_cri_repo_root`
  (`scripts/lib/create-issue.sh:243`). Betroffen sind `FACTORY_WT_SKIP_COPY=1`, eine fehlende `.env` in
  `start_work.copy_files` und Env-Dateien in Unterverzeichnissen. Fix: mindestens eine Meldung auf stderr, optional die
  `.env*` des Haupt-Worktrees einbeziehen. → Out-of-Scope, **Issue** (zusammen mit H2, im Zweifel Issue).
- [ ] [Markdown-Injection] **H4: Der F8-Eintrag übernimmt die Labels ungekürzt.** `_cri_labels_text`
  (`scripts/lib/create-issue.sh:284`) normalisiert `art_label` und `aspect_csv` nicht auf eine Zeile. Ein Label mit
  Zeilenumbruch könnte deshalb eine Checkbox in die Task-Datei schreiben. Praktisch nicht auslösbar, weil Labels nach
  FS91.3 feste Literale sind. → Defense-in-depth, **Kleinfund** in `docs/factory/kleinfunde.md`.

**Ohne Fund geprüft:**

- **Injection:** Alle Werte gehen als einzelne Argumente an `gh`. Es gibt kein `eval`, kein `sh -c` und kein `echo -e`.
- **F8:** Geschrieben wird nur mit `printf '%s'`, jede Body-Zeile steht eingerückt mit `>`. Über Titel oder Body lässt
  sich weder eine Checkbox noch eine `##`-Überschrift einschleusen (E48, FS91.2).
- **Task-ID:** Sie muss `^[0-9]+$` erfüllen, bevor sie im Glob `tasks/task-<id>-*.md` landet. Das verhindert Path
  Traversal. `nullglob` wird nur lokal gesetzt und danach zurückgestellt.
- **Ziel-Repo:** `upstream.repo` läuft durch `FL_SLUG_RE` und den Ausschluss von `.`/`..`. Ein ungültiger Slug führt zu
  F8. Die Datei `factory.lock` schaltet nur den Modus um und liefert keinen Wert.
- **Prüfreihenfolge (E47):** Titel und Body werden vor jedem Aufruf von `gh` oder git und vor jedem Schreibzugriff
  geprüft. Bei Ablehnung endet der Aufruf mit Exit 3, abgelehnter Inhalt landet nie in F8 (FS91.4). Ein abgelehntes Feld
  des Herkunftsblocks wird durch `unbekannt` ersetzt.
- **Meldungen:** Sie nennen nur die Kategorie und das Feld, nie den Treffer. Env-Werte gelangen nie in argv oder die
  Prozessliste.
- **pre-commit.sh Check 4:** Das Muster stimmt Zeichen für Zeichen mit dem bisherigen Literal überein. Fehlt die Lib,
  bricht das Skript unter `set -euo pipefail` am `source` ab, der Check bleibt also fail-closed.
- **ReDoS:** nicht relevant (`grep -E` ohne Backtracking).
- **Skill-Texte:** Labels sind feste Literale. Bei Exit 3 wird der Fund umformuliert, der Treffer wird nie zitiert.
- **Dependencies:** keine neuen.

## Ablage der Out-of-Scope-Funde

Factory-Seite, Eigenbetrieb (kein `factory.lock`): Issues gehen über `create_issue_idempotent`, Kleinfunde in
`docs/factory/kleinfunde.md`.

- **H4** steht als Eintrag in `docs/factory/kleinfunde.md` („F8-Eintrag übernimmt Labels ungekürzt …").
- **H1 und H2+H3:** Die Anlage über den Seam ist **gescheitert**, weil die Freigabe für den Aufruf in dieser Session
  fehlte. Es wurde nichts angelegt. Die Funde stehen deshalb hier und müssen noch angelegt werden, beide mit
  `enhancement` + `security`:
  1. „Sichtbarkeit von Herkunftsblock und Fund-Text im öffentlichen Factory-Repo entscheiden" (H1)
  2. „Inhaltsprüfung um Token-Präfixe, Private Keys und Env-Fallback erweitern" (H2 + H3)

## Ergebnis

PASSED
