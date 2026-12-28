# Spec: Vertraulicher Meldeweg für Schwachstellen der Factory

## Kontext

Findet ein Skill eine ausnutzbare Schwachstelle der Factory außerhalb des aktuellen PRs, legt er sie heute als Issue im
öffentlichen Factory-Repo an. Die Schwellen-Tabelle in `git-workflow.md` verlangt das ausdrücklich („Echtes
Sicherheitsrisiko → Issue über den Seam"), die Zweifelsregel verstärkt es („im Zweifel Issue"). Die Schwachstelle ist damit
vor dem Fix für alle sichtbar. Auch wer von außen etwas findet, hat keinen anderen Weg: Eine `SECURITY.md` fehlt.

Reports (`tasks/security-<id>.md`, `tasks/review-<id>.md`) und Task-Dateien werden committet und sind ebenso öffentlich.
Nur das Issue wegzulassen reicht deshalb nicht.

**Ausgangslage am 2026-12-28:** `nothra/dev-factory` ist öffentlich, Private Vulnerability Reporting ist deaktiviert.

## Entscheidungen

- **D1 · Meldeweg** ist GitHub Private Vulnerability Reporting, kein eigener Kanal (Issue #157).
- **D2 · Übergabe an den Menschen.** Ein Skill legt den vertraulichen Bericht nicht selbst an. Er hält die Details nur
  lokal und uncommittet fest, der Mensch meldet sie (Entwickler, 2026-12-28).
- **D3 · Geltung.** Der Weg gilt für alle Schwachstellen in Dateien der Seite `factory`, im Konsumenten und im
  Eigenbetrieb. Projekt-Funde behalten den heutigen Weg (Entwickler, 2026-12-28).
- **D4 · Im Zweifel vertraulich.** Ist unklar, ob eine Factory-Schwachstelle ausnutzbar ist, gilt der vertrauliche Weg. Klar
  nicht ausnutzbare Härtungen bleiben Issues. Für alle anderen Zweifel gilt weiter „im Zweifel Issue" (Entwickler,
  2026-12-28).
- **D5 · Nur Hinweis, keine Blockade.** Ein noch nicht gemeldeter vertraulicher Fund blockiert den Merge nicht. Der neutrale
  Vermerk ist deshalb keine Checkbox. Weil die lokale Datei beim Entfernen des Worktrees verloren gehen kann, weist er
  darauf hin, vorher zu melden (Entwickler, 2026-12-28).

## Scope

**Inbegriffen:**
- Private Vulnerability Reporting im Repo aktivieren (Schritt durch einen Menschen)
- `SECURITY.md` nach dem Entwurf in Issue #157, Zeile in `docs/factory/OWNERSHIP.md` (Seite `project`)
- `git-workflow.md`: Schwellen-Tabelle, Zweifelsregel und „Fund-Ablage: Factory oder Projekt"
- Die fünf Skills, soweit ihr Text der neuen Regel widerspricht (`/security-review`, `/review`, `/codify` nennen
  „Sicherheitsrisiko → Schritt A"; `/test`, `/refactor` verweisen nur)
- Nachtrag in Factory-ADR-043, das „echtes Sicherheitsrisiko → Issue" und die Zweifelsregel festlegt
- Drift-Guards: Regel in der ausgelieferten Suite, `SECURITY.md` in der Projekt-Suite

**Nicht inbegriffen:**
- Anlage des Berichts über die GitHub-API, Änderungen an `scripts/lib/create-issue.sh`
- Meldeweg für Schwachstellen im Code eines Konsumenten
- Findings im Scope des aktuellen PRs: Sie blockieren wie bisher den Merge und werden dort behoben
- Ablauf von Fix und Veröffentlichung nach Eingang eines Berichts
- Bereits öffentlich angelegte Issues

## Akzeptanzkriterien

- [ ] **AK157.1 · Meldeweg aktiv** GIVEN das Repo `nothra/dev-factory` WHEN der PR gemergt werden soll THEN liefert
  `gh api repos/nothra/dev-factory/private-vulnerability-reporting` den Wert `{"enabled":true}`.
- [ ] **AK157.2 · `SECURITY.md`** GIVEN die Repo-Wurzel WHEN jemand eine Schwachstelle melden will THEN nennt `SECURITY.md`
  den Weg „Security" → „Report a vulnerability", rät von öffentlichen Issues, PRs und Diskussionen ab und beschreibt
  benötigte Angaben, Reaktion, Geltungsbereich und Offenlegung. `ownership-check.sh` ist grün.
- [ ] **AK157.3 · Schwelle** GIVEN die Schwellen-Tabelle WHEN ein Skill ein echtes Sicherheitsrisiko einordnet THEN führt ein
  Factory-Fund zum vertraulichen Weg und ein Projekt-Fund wie bisher zum Issue mit `security`.
- [ ] **AK157.4 · Zweifelsregel** GIVEN die Zweifelsregel WHEN unklar ist, ob eine Factory-Schwachstelle ausnutzbar ist THEN
  gilt „im Zweifel vertraulich"; für alle anderen Zweifelsfälle steht dort weiter „im Zweifel Issue".
- [ ] **AK157.5 · Fund-Ablage** GIVEN „Fund-Ablage: Factory oder Projekt" WHEN ein Skill eine ausnutzbare
  Factory-Schwachstelle ablegt THEN verbietet die Regel im Konsumenten und im Eigenbetrieb `create_factory_issue`,
  `create_issue_idempotent`, `kleinfunde.md` und Lessons und nennt den Meldeweg in `upstream.repo`.
- [ ] **AK157.6 · Details nur lokal** GIVEN ein vertraulicher Fund WHEN der Skill ihn festhält THEN stehen die Details in
  einer von Git ignorierten Datei, deren Ort die Regel nennt. Ein `git add -A` nimmt sie nicht auf, auch nicht im
  Konsumenten.
- [ ] **AK157.7 · Neutraler Vermerk** GIVEN ein vertraulicher Fund WHEN Report, Task-Datei, Commit-Message oder PR-Text
  entstehen THEN steht dort nur, dass ein vertraulicher Fund zu melden ist, ohne Datei, Kategorie, Angriffsweg oder
  Auswirkung. Der Vermerk in der Task-Datei ist keine Checkbox, lässt `task-checkboxes` also unberührt, und fordert auf,
  vor dem Entfernen des Worktrees zu melden (D5).
- [ ] **AK157.8 · Skills ohne Widerspruch** GIVEN die fünf Skills WHEN die Regel geändert ist THEN weist keiner mehr an, eine
  ausnutzbare Factory-Schwachstelle als Issue anzulegen, und keiner wiederholt die Regel; sie verweisen auf `git-workflow.md`.
- [ ] **AK157.9 · ADR-Nachtrag** GIVEN Factory-ADR-043 WHEN #157 gemergt ist THEN hält ein Nachtrag D1 bis D5 und die
  verworfenen Alternativen fest (Skill legt den Bericht selbst an; nur Funde aus
  Konsumenten; im Zweifel Issue; Merge-Blockade bis zur Meldung).
- [ ] **AK157.10 · Drift-Guard** GIVEN beide Suiten WHEN eine Aussage aus AK157.2 bis AK157.8 entfernt wird THEN wird die
  zuständige Suite rot (Beleg: Mutationsprobe je Stelle). Die ausgelieferte Suite setzt `SECURITY.md` nicht voraus.

## Fehlerszenarien

- [ ] **FS157.1 · Kanal im Ziel-Repo nicht aktiv** GIVEN `upstream.repo` bietet kein „Report a vulnerability" an WHEN der
  Mensch melden will THEN verlangt die Regel, die Maintainer ohne Details um einen vertraulichen Kanal zu bitten, und
  verbietet weiterhin ein Issue mit Details.
- [ ] **FS157.2 · Lokale Ablage scheitert** GIVEN die lokale Datei lässt sich nicht schreiben WHEN der Skill den Fund festhält
  THEN gibt er die Details nur in seiner Ausgabe an den Menschen aus, setzt den neutralen Vermerk und legt nichts
  öffentlich ab.
- [ ] **FS157.3 · Stage 3** GIVEN `FACTORY_STAGE=3` WHEN ein vertraulicher Fund entsteht THEN stellt der Skill keine
  Rückfrage; Details liegen lokal, der Vermerk steht in der Task-Datei, die übrigen Schritte laufen weiter.

## Hinweise für die Umsetzung

- `logs/` ist bereits ignoriert, auch im Konsumenten (ausgeliefertes Fragment `docs/factory/gitignore.factory`).
- `Edit` auf `.claude/**` ist gesperrt: Skill-Änderungen laufen über den Patch-Workflow der Factory-Lessons.
- Bestehende Guards zu nothra/tch-gastro-services#286 prüfen den Wortlaut von Tabelle, Zweifelsregel und Skills.

## Offene Fragen

- [x] **Skill meldet selbst oder übergibt?** → D2 (2026-12-28)
- [x] **Für welche Funde?** → D3 (2026-12-28)
- [x] **Was gilt im Zweifel?** → D4 (2026-12-28)
- [x] **Q1 · Soll ein nicht gemeldeter vertraulicher Fund den Merge blockieren?** → Nein, D5 (2026-12-28)
