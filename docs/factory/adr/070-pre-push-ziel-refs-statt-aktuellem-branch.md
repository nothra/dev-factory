# ADR 070: pre-push bewertet die Ziel-Refs statt des aktuellen Branches

## Status

Accepted (2026-12-19, Spec #101, umgesetzt in #101). Ergänzt Factory-ADR-042 (Hook-Rumpf aus
`install-hooks.sh`) und das `pre-*.d`-Muster aus Factory-ADR-063/-064. Factory-ADR-029 bleibt unverändert: fail-closed
schützt `main` allein das Ruleset `protect-main`.

## Kontext

Check 7 in `scripts/checks/pre-push.sh` lehnt einen Push ab, wenn der **aktuelle Branch** `main` oder `master` ist. Wohin
gepusht wird, sieht er nicht:

- Ein reiner Tag-Push vom Checkout auf `main` wird abgelehnt. Der Release-Ablauf (Factory-ADR-063 D6) sieht genau diesen
  Push vor. Beim Release v0.10.0 ging er nur aus einem Hilfs-Worktree mit detached HEAD, und beide Suiten liefen dabei
  ein zweites Mal.
- `git push origin HEAD:main` von einem Feature-Branch läuft grün durch, erst der Server lehnt ab.

git übergibt dem pre-push-Hook die Ziele auf stdin, eine Zeile je Ref (`<local ref> <local sha> <remote ref> <remote sha>`),
und als Argumente Remote-Name und URL. Der heutige Hook-Rumpf (`bash scripts/checks/pre-push.sh`) reicht stdin durch, die
Argumente nicht.

`pre-push.sh` wird außerdem **von Hand** aufgerufen: als AK-Gate in Tasks, aus Skripten und echt aus der ausgelieferten
Suite. Dort kommt stdin von irgendwoher, z. B. ein Terminal, ein offener Pipe des Aufrufers oder `/dev/null`.

Spec #101 verlangt, dass ein Handaufruf sich wie heute verhält und nicht auf Eingabe wartet (AK8, AK9). Bei einem reinen
Tag-Push sollen die Suiten entfallen, die übrigen Checks aber laufen (AK6). Die Projekt-Suite dieses Repos hängt als
Skript in `pre-push.d/`, also muss das Signal konsumenten-neutral dorthin gelangen.

## Entscheidung

### §1 Der Hook kennzeichnet seinen Aufruf ausdrücklich

`install-hooks.sh` installiert den pre-push-Rumpf als `bash scripts/checks/pre-push.sh --hook "$@"`. Nur mit `--hook`
liest `pre-push.sh` stdin, und zwar vollständig: git schließt stdin nach der letzten Zeile. Ohne `--hook` liest es stdin
nie.

### §2 Klassifikation der Ziele

Maßgeblich ist allein der `remote ref` jeder Zeile, auch beim Löschen (`local sha` aus Nullen):

| `remote ref` | Klasse |
|---|---|
| `refs/heads/main`, `refs/heads/master` | Haupt-Branch |
| `refs/tags/*` | Tag |
| alles andere (`refs/heads/*`, `refs/notes/*` …) | sonstiges Ziel |

- **Check 7** ist rot, sobald mindestens ein Ziel ein Haupt-Branch ist, und nennt ihn. Sonst ist er grün.
- **Reiner Tag-Push**: Jede Zeile hat die Klasse Tag und es gibt mindestens eine Zeile.
- Eine Zeile mit falscher Feldzahl oder einem `remote ref` ohne `refs/` ist **fehlerhaft**. Dann ist Check 7 rot
  („Ref-Angaben nicht auswertbar"), und es gibt keinen Suiten-Skip. Das ist fail-closed: Ein kaputtes Signal darf nie zu
  einem grünen Check oder einem übersprungenen Gate führen.
- Kommt mit `--hook` keine einzige Zeile, wird Check 7 wie beim Handaufruf (§4) entschieden, und die Suiten laufen.

### §3 Suiten-Skip und Signal an `pre-push.d/`

Bei einem reinen Tag-Push

- überspringt `pre-push.sh` Check 1 (`commands.test`) mit einer Meldung, die den Grund nennt;
- exportiert `pre-push.sh` `FACTORY_PUSH_TAGS_ONLY=1` an die Skripte aus `pre-push.d/`. Ein Skript, das eine Suite
  startet, darf darauf mit Exit 0 und einer Meldung reagieren. Alle anderen Skripte ignorieren die Variable und laufen
  wie bisher.

In jedem anderen Fall setzt `pre-push.sh` die Variable **nicht** und entfernt einen geerbten Wert vor den Projekt-Checks
(`unset`). Eine von außen gesetzte Variable kann so keine Suite abschalten.

In diesem Repo wertet `scripts/project/checks/pre-push.d/10-project-tests.sh` die Variable aus.
`factory-suite-gate.sh` braucht keine Änderung, weil es über Check 1 gar nicht erst startet.

### §4 Handaufruf und alter Hook

Ohne `--hook` gilt das heutige Verhalten: Check 7 ist rot auf `main`/`master`, sonst grün, und die Suiten laufen.
`pre-push.sh` liest stdin nicht und wartet deshalb nie auf eine Eingabe.

Ein Clone mit dem **alten** Hook-Rumpf ruft `pre-push.sh` ohne `--hook` auf. Dann gilt bis zum erneuten
`bash scripts/install-hooks.sh` das alte Verhalten. Das ist die sichere Richtung: nichts wird lockerer, nur der Tag-Push
bleibt blockiert. CHANGELOG und Release-Hinweis nennen den Schritt.

## Alternativen

### Option A: stdin lesen, wenn es kein Terminal ist (`[ ! -t 0 ]`)

**Vorteile:** Der Hook-Rumpf bleibt unverändert, also ist kein erneutes `install-hooks.sh` nötig.
**Nachteile:** Ein Handaufruf aus einem Skript oder Agenten hat oft einen Pipe als stdin. `pre-push.sh` würde dann fremde
Daten als Refs deuten oder auf einem offenen Pipe hängen. Ein Timeout (`read -t`) macht das Verhalten zeitabhängig.
Verletzt AK8 außerhalb des Terminals. Verworfen.

### Option B: Hook-Kontext aus der Umgebung erraten (Elternprozess, git-Variablen)

**Vorteile:** Ebenfalls keine Änderung am Hook.
**Nachteile:** git setzt für pre-push keine verlässliche Kennung, und der Elternprozess-Name ist plattformabhängig.
Verworfen.

### Option C: Bei reinem Tag-Push das ganze `pre-push.d/` überspringen

**Vorteile:** Kein neues Signal, keine Änderung an Projekt-Checks.
**Nachteile:** Schaltet auch Checks ab, die keine Suiten sind. Ein Konsument verlöre still seine eigenen Prüfungen.
Widerspricht der Spec (Fehlerszenario 3). Verworfen.

### Option D: Die Ref-Liste als Datei an alle Projekt-Checks reichen (`FACTORY_PUSH_REFS_FILE`)

**Vorteile:** Jeder Check kann beliebig fein entscheiden.
**Nachteile:** Jeder Check müsste das Format selbst parsen, mit eigenem Fehlerverhalten. Für den einzigen heutigen
Bedarf („reiner Tag-Push?") ist das zu viel. Später nachrüstbar, ohne §3 zu brechen. Zurückgestellt.

## Begründung

§1 mit ausdrücklicher Kennzeichnung ist die einzige Variante, die Hook- und Handaufruf ohne Heuristik trennt. Der Preis
ist ein einmaliges `install-hooks.sh`, das ohnehin der vorgesehene Weg ist (Factory-ADR-042), und ein alter Hook fällt
in die sichere Richtung. §3 mit einer einzigen abgeleiteten Variable hält die Klassifikation an einer Stelle und lässt
unbekannte Projekt-Checks unberührt.

## Konsequenzen

**Positiv:**
- Ein Release-Tag lässt sich direkt vom Checkout auf `main` pushen, ohne Hilfs-Worktree und ohne doppelten Suiten-Lauf.
- `HEAD:main` und das Löschen von `main` werden lokal früher gemeldet.
- `pre-push.d/` erhält ein dokumentiertes Signal für Suiten-Skripte.

**Negativ / Trade-offs:**
- Bestehende Clones brauchen ein erneutes `install-hooks.sh`, um die Neuerung zu nutzen. `hooks-installed-check.sh`
  vergleicht keinen Inhalt und meldet einen alten Rumpf deshalb nicht.
- Ein reiner Tag-Push läuft lokal ohne Suiten. Die Annahme „ein Tag bringt keinen neuen Code" gilt nur, wenn der
  getaggte Commit schon auf dem Remote liegt. Zeigt der Tag auf einen lokalen, noch nicht gepushten Commit, überträgt
  `git push origin vX` diesen Commit, ohne dass lokal eine Suite lief. Im Factory-Repo fängt das `release.yml` ab: es
  wartet auf einen grünen `factory-self-test` des Tag-Commits. Ein Konsument hat diese Absicherung nur, wenn seine CI
  auch auf Tags läuft; die Vorlage `templates/.github/workflows/ci.yml` hat keinen Tag-Trigger. Bewusster Trade-off:
  Der lokale Hook ist ohnehin nur Feedback (Factory-ADR-029), und ein Release-Tag entsteht im vorgesehenen Ablauf auf
  dem gepushten `main`. Eine Einschränkung des Skips auf Tags, deren Commit auf dem Remote erreichbar ist, ist
  nachrüstbar, ohne §3 zu ändern.
- Bekannte Grenze: `--hook` ohne Zeilen fällt auf den aktuellen Branch zurück (§2). git ruft den Hook so auf, wenn es
  nichts zu übertragen gibt, z. B. beim zweiten `git push origin vX` („Everything up-to-date"). Auf `main` ist Check 7
  dann rot und die Suiten laufen. Das ist keine Regression gegenüber dem alten Verhalten.
- `pre-push.sh` liest mit `--hook` stdin vollständig. `commands.test` und die Skripte aus `pre-push.d/` sehen danach
  nur EOF, nicht die Ref-Zeilen. Bisher bekamen sie die Zeilen theoretisch mit; kein Skript der Factory nutzte sie.
- Die Grenze aus `factory-suite-gate.sh` bleibt bestehen: Die Spec-/Task-Skip-Regel (#51) bewertet weiterhin HEAD, nicht
  die gepushten Refs.
