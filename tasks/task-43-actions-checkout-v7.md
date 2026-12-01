# Task 43: actions-checkout-v7

## Status
- [x] In Bearbeitung
- [x] Review bestanden
- [x] Tests vollständig
- [x] Security-Review bestanden
- [x] Refactoring abgeschlossen
- [x] Codify ausgeführt
- [x] Fertig / PR erstellt

## Beschreibung
GitHub-Actions mit `node20`-Laufzeit auf Node-24-Majors heben: `actions/checkout@v4` → `@v7` (15 Stellen in 5 Workflows),
`actions/upload-artifact@v4` → `@v7` und `actions/download-artifact@v4` → `@v8` (`factory-update.yml`). Spec:
`docs/specs/spec-43-actions-checkout-v7.md`.

## Akzeptanzkriterien
<!-- Von /requirements befüllt – Volltext in der Spec -->
- [x] AK1 – alle `actions/checkout@v4` → `@v7`, `with:`-Eingaben unverändert
- [x] AK2 – `upload-artifact@v7`, `download-artifact@v8` in `factory-update.yml`
- [x] AK3 – PR-CI grün ohne Node-20-Annotation (Beleg hier); `factory-update`/`factory-poll` über `runs.using: node24`
  - **Beleg (2026-12-01, PR-Kopf `911e42a`; später nur `tasks/`/`docs/`-Commits):** alle 9 Checks grün bzw. übersprungen
    (`post-merge-verify`), **0 Annotationen** an allen Check-Runs (`gh api …/check-runs/<id>`), also keine Node-20-Warnung.
    `factory-integrity` war einmal rot (Netzfehler beim Prüfsummen-Download in `install-yq.sh`) und lief im Neustart grün.
    `action.yml` ist `runs.using: node24` bei `actions/checkout@v7`, `actions/upload-artifact@v7`, `actions/download-artifact@v8`;
    `factory-poll.yml` nutzt `checkout@v7`, `factory-update.yml` `checkout@v7`, `upload-artifact@v7`, `download-artifact@v8`.
- [x] AK4 – Push-Pfad `factory-poll.yml` mit v6-Credential-Ablage begründet (includeIf `.git` + `.git/worktrees/*`)
- [x] AK5 – `wf_fetch_ok_41`/`ci_smoke_ok_41` auf neue Versionen, grün; Mutationen rot
- [x] AK6 – Guard „#43" gegen Majors < v5 (ausgelieferte Suite: `factory-*.yml`; Projekt-Suite: `ci.yml`/`release.yml`), Mutationsbeleg
- [x] AK7 – Prosa in ADR-063 (Z. 567) und `lessons/factory-workflow.md` (Z. 28) nachgezogen; `tasks/security-*.md` unverändert
- [x] AK8 – CHANGELOG „Unreleased": drei Actions, Mindest-Runner 2.327.1, Digest-Default von `download-artifact@v8`

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->
- Kein ADR-Trigger: reine Versionshebung, Verdrahtung aus Factory-ADR-063 bleibt.
- `runs.using` der Ziel-Tags per `gh api repos/actions/<a>/contents/action.yml?ref=<tag>` geprüft: checkout v7.0.1,
  upload-artifact v7.0.2, download-artifact v8.0.2 = `node24`; alle `@v4` = `node20`.
- **AK4 – Push-Pfad `factory-poll.yml`:** Der Job checkt ohne `persist-credentials: false` aus; ab checkout v6 liegt das
  Token in einer Datei unter `$RUNNER_TEMP`, eingebunden per `includeIf.gitdir:<workspace>/.git.path` und
  `includeIf.gitdir:<workspace>/.git/worktrees/*.path` (`src/git-auth-helper.ts`, v7.0.1, Z. 370–379). `factory-poll.sh`
  ruft `run-pipeline.sh` direkt im Checkout-Workspace auf (kein `start-work.sh`, kein Worktree) und pusht von dort
  (`run-pipeline.sh`, `git -C "$FACTORY_DIR" push`) – Hauptpfad ist der erste Eintrag (`<workspace>/.git`); der
  Worktree-Eintrag deckt zusätzlich einen Push aus `.git/worktrees/<name>` ab (Korrektur aus Review Runde 1). `git grep -nE
  'extraheader|includeIf|credential\.helper' -- scripts .github` findet nur `factory-update.sh` (eigener Credential-Helper für
  `FACTORY_SYNC_TOKEN`, Jobs mit `persist-credentials: false`) und dessen Test – kein Skript erwartet die Checkout-Credentials
  in `.git/config`.
- **AK5/AK6 – Belege (2026-12-01):** Ausgelieferte Suite 2894 grün / 0 rot (`/test`, 2026-12-01; darunter `#41 AK1.1/AK2.1/AK4.1`, `#41 AK4.3`
  samt Mutation und alle `#43`-Prüfungen); Projekt-Suite 253 grün / 0 rot, darunter #43 AK6 für `ci.yml`/`release.yml` und je ein
  `checkout@v4`-Mutant → rot. Der RED-Stand ist Commit `d8ff5df` (Guard vor der Hebung, 17 `@v4`-Fundstellen in
  `.github/workflows/`); die Mutanten der ausgelieferten Suite (`checkout`/`upload-artifact`/`download-artifact` auf `@v4`,
  `@v4.2.2`, gequotet) bilden diesen Stand nach und sind rot, die Kontrolle `@v10`/`@v8.1.0` grün.
- **AK7:** ADR-063 nennt `@v7` (mit Hinweis „vorher `@v4`"), die Lesson ist versionsneutral (Shallow-Default gilt in jedem
  Major); `tasks/security-*.md` unverändert.
- **AK3 offen:** Beleg erst mit der PR-CI (Annotationen per `gh run view`), nachzutragen in `/pr-shepherd`.

## Offene Fragen
<!-- Fragen, die noch geklärt werden müssen -->
- Keine offen (Artifact-Actions im Scope, SHA-Pinning außerhalb – siehe Spec).

## Review-Findings
<!-- Wird durch /review befüllt -->
- Runde 1 (2026-12-01): NEEDS_REWORK – 0 kritisch, 3 wichtig (ADR-063 E21 noch `@v4`, AK4-Push-Pfad Workspace statt
  Worktree, Helfer-Liste in `assert-helpers.sh`), 9 Nitpicks. Details: `tasks/review-43.md`.
- Rework Runde 1 (2026-12-01, `/implement`): alle 3 wichtigen behoben (ADR-063 E21 auf `checkout@v7`/`upload-artifact@v7`/
  `download-artifact@v8`; AK4 in Task und Spec: Hauptpfad Workspace `<workspace>/.git`, Worktree-Eintrag als Zusatz; Helfer in
  der Kopfliste). Nitpicks: Guard fail-closed auch bei Verzeichnis (`[ -f ]`, RED belegt: vorher exit 0) und bei awk-Fehler;
  Grenze als `-v first_node24_major=5`; blinde Flecken im Kopfkommentar; Token `keine-eingabe` (Stil `keine-lessons:`),
  `UNLESBAR:` bleibt (Konvention der Guards #28/#44); Mutant mit einfachen Quotes; `$WF_UPDATE_43` statt doppeltem Pfad;
  Projekt-Suite ohne doppelte Mutation, dafür Vorbedingung je Workflow; CHANGELOG „**Breaking für selbst gehostete Runner
  unter Version 2.327.1:**". Bewusst nicht: Satz in `OPERATING.md` §0.6 (Spec beschränkt die Doku auf das CHANGELOG).

## Refactoring-Notizen
- **Refactoring (2026-12-01, `/refactor`):** Diff gegen `origin/main` geprüft (Helfer `node20_action_refs_43`, Testblöcke in beiden
  Suiten, Workflow-Hebungen). Keine Änderung nötig: der Helfer hat eine Aufgabe, die Grenze steht als benannte awk-Variable, `mut_43`
  bündelt die Mutationen, die Kommentare erklären das Warum. Die zwei Vorbedingungs-Zeilen je Suite bleiben getrennt, weil die
  Suiten verschiedene Workflow-Mengen prüfen (Factory-ADR-064 D6). Kein Code geändert, daher Teststand unverändert (2894/253 grün, `/test`).

## Security-Review
- **`/security-review` (2026-12-01): PASSED** – 0 kritisch, 0 wichtig, 3 Hinweise. Details: `tasks/security-43.md`.
  Lieferketten-Fund (SHA-Pinning der Actions, ungepinnte claude-code-CLI in `factory-poll.yml`, vorbestehend und laut Spec
  außerhalb des Scopes) als Issue-Kandidat – Anlage über den Seam steht noch aus (brauchte eine Freigabe). awk-Operand im Guard
  `node20_action_refs_43` als Kleinfund in `docs/factory/kleinfunde.md`.

## Codify-Notizen
- **`/codify` (2026-12-01):** eine neue Lesson (Versionshebung: alten Token repo-weit suchen, Pfad-Aussagen am Code belegen) in
  `lessons/factory-workflow.md` + `INDEX.md`. Issue „Lieferkette härten" weiter nicht angelegt (Freigabe nötig, Text in
  `tasks/security-43.md`). Details: `tasks/codify-43.md`.

---
Branch: `feature/43-actions-checkout-v7`
Erstellt: 2026-11-30 19:00
