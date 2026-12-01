## Codify-Report: Task 43

### Neue Regeln hinzugefügt
- `docs/factory/lessons/factory-workflow.md` + Index-Zeile in `docs/factory/lessons/INDEX.md` – „Versionshebung: alten
  Versions-Token repo-weit suchen, nicht nur die Stelle aus der Spec; Aussagen zu Aufrufpfaden am Code belegen" – wegen:
  ADR-063 E21 nannte nach der Hebung noch `@v4` (nur E10 stand in der Spec), und der erste AK4-Text behauptete einen Push aus
  dem Worktree, obwohl `factory-poll.sh` im Workspace pusht. Beides fand erst `/review` Runde 1.

### Keine Änderungen nötig
- Mutationsbelege, fail-closed-Guard (Verzeichnis statt Datei) und die Trennung der beiden Suiten liefen ohne neue Lücke;
  die Nitpicks (awk-Fehlerzweig ohne Test, Zeilenlänge der Spec) sind Kleinfunde bzw. kosmetisch.

### Folge-Arbeit
- **Issue-Kandidat „Lieferkette der Workflows härten" (SHA-Pinning, claude-code-CLI-Version)** ist oberhalb der Schwelle
  (Sicherheit, Schritt A), aber **noch nicht angelegt**: `create_issue_idempotent` brauchte in der nicht-interaktiven Session
  eine Freigabe. Text und Labels (`enhancement`, `security`) stehen in `tasks/security-43.md` → „Issue-Kandidaten"; Anlage
  vor dem Merge per `/pr-shepherd` oder manuell, Nummer dann dort eintragen.
- Kleinfund awk-Operand (`node20_action_refs_43`) steht bereits in `docs/factory/kleinfunde.md`.

### Empfehlung für nächste Features
- Bei Hebungen den alten Token vor `/review` selbst per `git grep` abklopfen (neue Lesson).
- AK3 (PR-CI ohne Node-20-Annotation) bleibt für `/pr-shepherd` offen.
