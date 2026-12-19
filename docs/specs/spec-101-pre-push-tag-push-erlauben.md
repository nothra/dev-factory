# Spec: pre-push bewertet die Ziel-Refs statt des aktuellen Branches

> Task: `tasks/task-101-pre-push-tag-push-erlauben.md` · Issue #101

## Kontext

Check 7 in `scripts/checks/pre-push.sh` („Direkter Push auf main nicht erlaubt") prüft den **aktuellen Branch** des
Arbeitsbaums. Wohin tatsächlich gepusht wird, sieht er nicht. Daraus entstehen falsche Ergebnisse in beide Richtungen:

| Situation | Gepusht wird | Heute | Soll |
|---|---|---|---|
| Checkout auf `main`, `git push origin v0.12.0` | nur ein Tag | blockiert | erlaubt |
| Checkout auf `main`, `git push origin fix/xyz` | ein Feature-Branch | blockiert | erlaubt |
| Checkout auf `fix/xyz`, `git push origin HEAD:main` | ein Branch auf `main` | erlaubt | blockiert |

Der Release-Ablauf (Factory-ADR-063 D6, `release.yml`) setzt den Tag auf `main` und pusht ihn. Beim Release v0.10.0
(#97 / PR #98) ging das nur aus einem zusätzlichen Worktree mit detached HEAD. Dort liefen beide Suiten ein zweites Mal,
obwohl ein Tag-Push keinen neuen Code bringt und `release.yml` auf dem Server ohnehin prüft.

Fail-closed bleibt unverändert beim Ruleset `protect-main` (Factory-ADR-029). Der Hook ist lokales Feedback, das einen
Fehler früher melden soll und keinen korrekten Push behindern darf.

## Scope

**Inbegriffen:**
- Check 7 bewertet die Ziel-Refs, die git dem pre-push-Hook übergibt, statt des aktuellen Branches.
- Ein Push, dessen Ziel-Refs ausschließlich Tags sind, überspringt die Suiten: die Test-Suite (`commands.test`) und in
  diesem Repo die Projekt-Suite. Alle übrigen Checks laufen weiter.
- Ein Aufruf ohne Ref-Angaben (Handaufruf als Gate) verhält sich bei Check 7 wie heute.
- Tests in der ausgelieferten Suite `scripts/checks/tests/run-tests.sh`, mit Mutationsbeleg.
- Die Release-Doku nennt den Tag-Push vom Checkout auf `main` als regulären Weg, falls sie den Tag-Push beschreibt.

**Nicht inbegriffen:**
- Änderungen an `protect-main`, `release.yml` oder anderen CI-Workflows.
- Eine Prüfung der Tag-Namen (z. B. SemVer-Format) oder der Frage, ob ein Tag auf einem `main`-Commit liegt.
- Weitere Skip-Regeln für andere Push-Arten, z. B. das Löschen eines Feature-Branches.
- Änderungen an der Docker- und Container-Weiche (#55) und an der Skip-Regel für reine Spec-/Task-Diffs (#51).

## Akzeptanzkriterien

Ziel-Refs: die Refs, die git dem Hook für den laufenden Push meldet. „Handaufruf": `pre-push.sh` wird ohne diese Angaben
gestartet.

- [ ] AK1 GIVEN Checkout auf `main` WHEN ein Push nur einen Tag (`refs/tags/*`) als Ziel hat THEN meldet Check 7 keinen
  Fehler und der Push wird nicht wegen Check 7 blockiert
- [ ] AK2 GIVEN ein beliebiger Checkout WHEN ein Push `refs/heads/main` oder `refs/heads/master` als Ziel hat (auch über
  `<lokal>:main` von einem Feature-Branch) THEN ist Check 7 rot, nennt den Ziel-Branch und der Push wird blockiert
- [ ] AK3 GIVEN Checkout auf `main` WHEN ein Push nur einen anderen Branch (z. B. `refs/heads/fix/xyz`) als Ziel hat
  THEN ist Check 7 grün
- [ ] AK4 GIVEN ein Push mit mehreren Ziel-Refs WHEN mindestens einer davon `main` oder `master` ist THEN ist Check 7
  rot, auch wenn die übrigen Ziele Tags oder andere Branches sind
- [ ] AK5 GIVEN ein Push WHEN er das Löschen von `main` oder `master` auf dem Remote anfordert THEN ist Check 7 rot
- [ ] AK6 GIVEN ein Push, dessen Ziel-Refs ausschließlich Tags sind (Anlegen oder Löschen) WHEN der Hook läuft THEN
  laufen weder die Test-Suite (`commands.test`) noch die Projekt-Suite; die Ausgabe sagt, dass und warum sie übersprungen
  wurden, und alle übrigen Checks laufen wie bisher
- [ ] AK7 GIVEN ein Push mit mindestens einem Branch-Ziel (auch gemischt mit Tags) WHEN der Hook läuft THEN laufen die
  Suiten wie bisher
- [ ] AK8 GIVEN ein Handaufruf ohne Ref-Angaben WHEN der aktuelle Branch `main` oder `master` ist THEN ist Check 7 rot;
  sonst grün – wie heute. Die Suiten laufen wie bisher.
- [ ] AK9 GIVEN ein Handaufruf aus einem interaktiven Terminal WHEN `pre-push.sh` startet THEN wartet es nicht auf eine
  Eingabe
- [ ] AK10 GIVEN die ausgelieferte Suite WHEN die neue Logik entfernt oder verfälscht wird (Mutation) THEN wird
  mindestens ein Test rot; der Mutationsbeleg steht in der Task-Datei
- [ ] AK11 GIVEN die Release-Doku (Factory-ADR-063 D6, `OPERATING.md`) WHEN sie den Tag-Push beschreibt THEN nennt sie
  den Push vom Checkout auf `main` ohne Hilfs-Worktree; beschreibt sie ihn nicht, ist das in der Task-Datei vermerkt
- [ ] AK12 Ausgelieferte Suite, Projekt-Suite und `pre-push.sh` grün

## Fehlerszenarien

- [ ] Die Ref-Angaben sind unlesbar oder fehlerhaft (unerwartetes Zeilenformat) → Check 7 entscheidet nicht still auf
  grün; er ist rot oder fällt auf die Bewertung des aktuellen Branches zurück. Die Suiten werden dann nicht übersprungen.
- [ ] Ein Ziel-Ref ist weder Branch noch Tag (z. B. `refs/notes/*`) → zählt nicht als reiner Tag-Push; die Suiten laufen.
- [ ] Ein projekteigener Check in `pre-push.d/`, der keine Suite ist, läuft auch bei einem reinen Tag-Push.

## Offene Fragen

- [x] Für `/architecture` bzw. `/implement`: Wie erfährt die Projekt-Suite in `pre-push.d/` (bzw. allgemein ein
  Konsumenten-Check), dass ein reiner Tag-Push vorliegt? Der Mechanismus muss für Konsumenten neutral sein.
  → `FACTORY_PUSH_TAGS_ONLY=1` (Factory-ADR-070 §3)
- [x] Braucht die neue Hook-Semantik einen Nachtrag zu Factory-ADR-029 oder Factory-ADR-063 D6, oder reicht die Doku
  im Skript und im Release-Ablauf?
  → eigenes Factory-ADR-070; ADR-029 und ADR-063 D6 bleiben unverändert
