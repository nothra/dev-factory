# Review: Task 55

> **Runde 3** (2026-12-02): drei Personas (Logik, Code-Qualität, Architektur) gegen den Arbeitsstand
> `git diff origin/main` (Commits bis `6099061` plus die noch nicht committeten Korrekturen aus Runde 2 und 3).
> Die Zeilennummern beziehen sich auf diesen Arbeitsstand.
> Kein Finding gibt es bewusst zu den offenen Nachtests: echter Image-Bau (AK-B6) und die Messungen AK-A1/A10.
> **Nur statisch geprüft:** `bash -n`, die Suiten und `docker info` liefen in dieser Session nicht, die Freigabe fehlte.
> Die Implementierungs-Notizen von Runde 3 nennen keinen Suite-Lauf mit den neuen Tests (siehe Empfehlung).
> Alle vier wichtigen Funde aus Runde 2 sind nachgeprüft und behoben, Kurzfassung im Anhang.
> Circuit Breaker: Das ist der 3. Review auf diesem Code. Die Empfehlung ist APPROVED, deshalb gibt es keine Eskalation.

## Kritische Findings (müssen behoben werden)

_Keine._

## Wichtige Findings (sollten behoben werden)

_Keine._

## Nitpicks (optional)

- [ ] [scripts/project/lib/selftest-container.sh:145-156,184,203] **Bei Strg-C während des Image-Baus lautet die Meldung „Container … NICHT entfernt".** (Plausibel, nicht ausgeführt.)
  - `SELFTEST_CONTAINER_NAME` wird vor `ensure_selftest_image` gesetzt. Zu diesem Zeitpunkt gibt es den Container noch nicht.
  - `docker rm -f` auf einen unbekannten Namen kann je nach CLI-Version mit ≠ 0 enden, und dann folgt die Meldung „NICHT entfernt (docker rm -f fehlgeschlagen)".
  - **Vorschlag:** den Namen erst unmittelbar vor `docker run` merken, oder die Meldung auf „Aufräumen von … fehlgeschlagen" abschwächen.
- [ ] [scripts/project/lib/selftest-container.sh:154] **`kill -s "$sig" "$$"` setzt voraus, dass `run_in_selftest_container` nicht in einer Subshell läuft.**
  - In `$( … )` oder `( … )` ist `$$` die PID der Hauptshell. Das Signal träfe dann den Aufrufer statt die Subshell.
  - Die heutigen Aufrufer (Gate, Hook) halten diese Bedingung ein, der Kopf der Bibliothek nennt sie aber nicht.
  - **Vorschlag:** einen Satz im Kopf ergänzen, z. B. „nicht in einer Subshell aufrufen".
- [ ] [scripts/project/checks/pre-push.d/10-project-tests.sh:26] **Ist die Wurzel nicht erreichbar, endet der Hook ohne eigene Meldung.**
  - Unter `set -e` beendet der fehlgeschlagene `cd` den Hook mit ≠ 0, es erscheint nur die Fehlermeldung von `cd`.
  - Das Gate gibt an derselben Stelle „Wurzel … nicht erreichbar (fail-closed)" aus. Der Hook ist also fail-closed, nur uneinheitlich.
- [ ] **Bewusst offen aus Runde 2 (Begründung in der Task-Datei, „Implementierungs-Notizen Runde 3"):**
  - Der Warnungstext ist auf den Push zugeschnitten und erscheint auch in `run-pipeline.sh`.
  - Wettläufe beim Exit-Code der Kopie.
  - Exit 125 der Suite selbst wird als Startfehler gemeldet.
  - Die Logdatei des preflight bleibt auch nach einem Erfolg liegen.
  - `start_docker` ist zu groß.
  - `source … || exit 0` im preflight endet stumm.
  - Die Lage der Konstanten `PF_*_TIMEOUT_55`.
  - Ein langsamer Startbefehl kann den Test überleben.
  - Für den TTIN-Guard fehlt ein Mutationsbeleg.

## Positives

- **Strg-C-Pfad sauber gelöst:**
  - `_selftest_abort <signal>` räumt auf und stirbt dann am selben Signal (`trap - sig; kill -s sig $$`). Damit greift in `pre-push.sh` (`eval` als Vordergrund-Kind, Zeile 30) die bash-Regel „wait and cooperative exit", und der Push bricht ab.
  - Der neue Test (`scripts/project/tests/run-tests.sh:1251-1270`) stellt das Terminal realistisch nach: perl setzt eine eigene Prozessgruppe und INT auf Default, dann geht INT an die ganze Gruppe.
  - Der Test prüft genau das, was in Runde 2 der Fehler war: Im Stub-Log steht genau ein `run`, und „Tests fehlgeschlagen" erscheint nicht.
  - Ein zweiter Lauf bliebe dank `rm -f slow` nicht hängen, sondern stünde im Log. Der Test ist also gegen die Mutation `exit 130` scharf.
  - Die Meldung unterscheidet jetzt auch ein gescheitertes `docker rm -f`.
- **Pins und Versions-Bump ehrlich:**
  - Die Pin-Literale stehen einmal (`YQ_PIN_AMD64_55`, `YQ_PIN_ARM64_55`, `scripts/checks/tests/run-tests.sh:5102-5103`) und sind als unabhängiges Orakel begründet.
  - Die Version liest der Auswahl-Test aus dem Skript, mit eigener Vorbedingung. In der Suite steht kein weiteres `v4.53.3`.
  - Die Zusage „drei Zeilen plus zwei Literale" ist in `install-yq.sh`, `OPERATING.md`, ADR-067 und CHANGELOG gleich formuliert.
- **Spec und Doku stimmig:**
  - AK-A9 beschreibt jetzt das tatsächliche Verhalten. Die Assertions bei Zeile 1164-1176 und ihr Kommentar passen dazu.
  - Der Satz zu `commands.test`/`coverage` in der Spec ist präzisiert.
  - `OPERATING.md` engt die yq-Ausnahme auf den einen Job nach ADR-067 §6 ein und sagt ausdrücklich „keine allgemeine Erlaubnis". Der Kommentar in `ci.yml` verweist auf §6.
  - Die CHANGELOG-Verweise sind qualifiziert (`nothra/tch-gastro-services#96`, `#341`) und die Formatierung ist angeglichen.
- **Architektur:**
  - Keine neue Datei, keine neue Schichtverletzung. Die ausgelieferte Suite setzt weiter nichts unter `scripts/project/**` voraus.
  - Die neuen Pin-Variablen liegen im Hauptteil der Suite, nicht in einer der parallelen Testgruppen (Factory-ADR-066), und sind deshalb an beiden Verwendungsstellen sichtbar.

## Empfehlung

APPROVED

> **Hinweis für `/test`:** Vor dem Abhaken beide Suiten mit den Runde-3-Tests einmal grün laufen lassen. Bevorzugt geht das
> im Container, zusammen mit dem offenen Nachtest (AK-B6, AK-A1/A10). Dazu gehört `git ls-files -z '*.sh' | xargs -0 -n1 bash -n`.
> Das gilt besonders für den signalabhängigen Test „Strg-C beim Push" auf bash 3.2 (macOS) und unter Linux.

---

## Anhang: Runde 2 (2026-12-02) – NEEDS_REWORK, 0 kritisch / 4 wichtig / 15 Nitpicks

Alle vier wichtigen Funde sind in Runde 3 nachgeprüft und behoben:

- **Strg-C beim Push startete danach noch die Projekt-Suite.**
  - Grund: Das Gate endete per `exit 130` statt am Signal.
  - Behoben: Es stirbt jetzt am Signal, dazu gibt es einen Test über das echte `pre-push.sh` mit INT an die Prozessgruppe.
- **Der Wortlaut von AK-A9 widersprach dem gewollten Verhalten.**
  - Behoben: Die Spec ist präzisiert.
- **Die Zusage „Versions-Bump = drei Zeilen" stimmte nicht mehr.**
  - Behoben: Die Zusage nennt jetzt auch die zwei Literale. Die AK-G2-Assertion ist umbenannt und wird beim Bump nicht falsch.
- **CHANGELOG-Verweise auf `#96`/`#341` waren unqualifiziert.**
  - Behoben: Die Verweise sind qualifiziert.

Von den Nitpicks wurden der Gate-Kopf, der AK-A9-Testkommentar, die yq-Ausnahme in `OPERATING.md`, die CHANGELOG-Formatierung
und der Spec-Satz zu `commands.test`/`coverage` mitgenommen. Die übrigen Nitpicks stehen oben unter „Bewusst offen aus Runde 2".

## Anhang: Runde 1 (2026-12-02, Stand `6099061`) – NEEDS_REWORK, 0 kritisch / 15 wichtig / 20 Nitpicks

Alle Funde sind in Runde 2 behoben. Bewusst nicht umgesetzt wurden das gemeinsame Schleifengerüst in
`gate-config.sh` und die ungepinnten `apt-get`-Pakete (Begründung in der Task-Datei, „Implementierungs-Notizen Runde 2").

Out-of-Scope aus Runde 1: Actions sind per Tag statt per SHA gepinnt. Die Einstufung liegt bei `/security-review` (ADR-043).
