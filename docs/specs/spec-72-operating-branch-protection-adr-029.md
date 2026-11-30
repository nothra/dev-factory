# Spec: OPERATING-Anhang „Branch-Protection richtig einordnen" an Factory-ADR-029 und §0.7 angleichen (#72)

## Kontext

Out-of-Scope-Fund aus dem Review von #62 (PR #71, `tasks/review-62.md`, Runde 1 und 2; `tasks/codify-62.md`).

Der Anhang „Branch-Protection richtig einordnen" am Ende von `docs/factory/OPERATING.md` stammt aus dem Ursprungs-Repo
und stuft Branch-Protection auf `main` als **optionale Hygiene mit niedriger Priorität** ein („Komfort obendrauf, kein
fehlender Schutzwall"). Begründet wird das mit dem Deploy-Gate des Ursprungs-Projekts (entkoppelter
`production`-Branch, E2E-Gate, nothra/tch-gastro-services#38). Das widerspricht zwei kanonischen Stellen der Factory:

- **Factory-ADR-029:** Das Repository-Ruleset `protect-main` ist die einzige serverseitige, auch für Admins gültige
  Durchsetzung von PR-Pflicht, Squash-Merge und Required Checks; der pre-push-Hook ist umgehbar (`--no-verify`, zweiter
  Clone).
- **`OPERATING.md` §0.7 (seit #62):** Konsumenten-Repos tragen `factory-integrity` als Required Check in `protect-main`
  ein, sonst ist das Integritäts-Gate wirkungslos. Ohne Ruleset gibt es keinen Required Check.

Dazu kommt: Der Anhang macht projektspezifische Aussagen (Production-Branch, INT-E2E, PRD-Migration) in einer
ausgelieferten Datei. Solche Aussagen gehören ins Betriebsdokument des jeweiligen Projekts (`docs/project/betrieb.md`),
auf das `OPERATING.md` in §0.2/§0.3 schon verweist.

## Scope

**Inbegriffen:**

- Den Anhang in `docs/factory/OPERATING.md` inhaltlich neu fassen. Kernaussagen:
  1. Das Ruleset `protect-main` ist **Voraussetzung** für den Factory-Betrieb, nicht optional: einzige fail-closed
     Durchsetzung (auch für Admins); der pre-push-Hook ist nur lokales, umgehbares Feedback.
  2. Was es trägt: PR-Pflicht (0 Approvals, damit der autonome Auto-Merge erhalten bleibt), Squash-only, Required
     Checks, Schutz vor Force-Push und Löschung – die exakte Definition und Check-Liste stehen **kanonisch in
     Factory-ADR-029** (Verweis, keine Kopie).
  3. Im Konsumenten-Repo hängt das Integritäts-Gate davon ab: `factory-integrity` als Required Check (Verweis auf §0.7).
  4. Ein etwaiges Deploy-Gate eines Projekts ist eine **zusätzliche, nachgelagerte** Sicherung und ersetzt das Ruleset
     nicht; projektspezifische Details dazu stehen in `docs/project/betrieb.md` des Projekts.
- Überschrift des Anhangs bleibt „Branch-Protection richtig einordnen" (Anker im Inhaltsverzeichnis, Zeile 32, bleibt
  stabil).
- Ein Content-Guard in der **ausgelieferten** Suite `scripts/checks/tests/run-tests.sh` (OPERATING.md ist eine
  ausgelieferte Datei und konsumenten-neutral), der die Kernaussagen des Anhangs prüft und die widersprechenden
  Formulierungen ausschließt; Mehrwort-Anker über `flat_286()` (bestehendes Muster für OPERATING-Drift-Guards).
  Mutationsbeleg: der Guard ist gegen den heutigen Anhang rot.

**Nicht inbegriffen:**

- Änderungen an Factory-ADR-029 selbst oder an §0.7 (sie sind die Referenz, nicht der Gegenstand).
- Ein neuer Einmal-Setup-Schritt „Ruleset `protect-main` anlegen" in §0 für Konsumenten. Fällt beim Umsetzen auf, dass
  er fehlt, ist das ein eigener Fund (Schwelle Issue/`kleinfunde.md` nach `git-workflow.md`).
- Das Übertragen der entfernten Deploy-Gate-Aussagen in das Betriebsdokument des Ursprungs-Repos – das ist Sache jenes
  Repos (`docs/project/betrieb.md` dort), nicht dieser Datei.
- Andere Stellen in `OPERATING.md`, die das Deploy-Gate erwähnen (§1, §1.4, §5.3) – sie widersprechen ADR-029 nicht.
- Prüfung des tatsächlichen Ruleset-Zustands per `gh api` (kein IaC-/Drift-Tooling, ADR-029 Decision).

## Akzeptanzkriterien

- [ ] **AK1 – Ruleset als Voraussetzung:** GIVEN der Anhang „Branch-Protection richtig einordnen" in
  `docs/factory/OPERATING.md`, WHEN man ihn liest, THEN stuft er das Ruleset `protect-main` als Voraussetzung und
  einzige serverseitige, fail-closed Durchsetzung (auch für Admins) ein und nennt den pre-push-Hook als lokales,
  umgehbares Feedback – mit Verweis auf Factory-ADR-029.
- [ ] **AK2 – Keine Kopie der Ruleset-Definition:** GIVEN derselbe Anhang, WHEN man nach der Liste der Required Checks
  oder dem Ruleset-JSON sucht, THEN steht dort keine eigene Check-Liste und kein JSON, sondern ein Verweis auf
  Factory-ADR-029 als kanonische Quelle (PR-Pflicht mit 0 Approvals, Squash-only und Force-Push-/Löschschutz dürfen
  als Stichworte genannt werden).
- [ ] **AK3 – Bezug zu §0.7:** GIVEN derselbe Anhang, WHEN man ihn liest, THEN nennt er, dass im Konsumenten-Repo
  `factory-integrity` als Required Check von `protect-main` eingetragen sein muss, und verweist auf §0.7
  (`#07-required-check-factory-integrity-eintragen-je-konsumenten-repo-nach-dem-ersten-merge` oder gleichwertiger
  Abschnittsverweis).
- [ ] **AK4 – Deploy-Gate nur generisch:** GIVEN derselbe Anhang, WHEN man nach projektspezifischen Aussagen sucht,
  THEN enthält er weder `production`-Branch, E2E-/INT-/PRD-Begriffe noch einen Verweis auf
  nothra/tch-gastro-services#38; ein Deploy-Gate wird höchstens generisch als zusätzliche, nachgelagerte Sicherung
  erwähnt, die das Ruleset nicht ersetzt, mit Verweis auf `docs/project/betrieb.md`.
- [ ] **AK5 – Widerspruch beseitigt:** GIVEN derselbe Anhang, WHEN man nach den bisherigen Einstufungen sucht, THEN
  kommen „optional", „Priorität: niedrig", „Komfort obendrauf" und „kein Produktions-Sicherheitsthema" (bzw.
  sinngleiche Herabstufungen) nicht mehr vor.
- [ ] **AK6 – Anker stabil:** GIVEN `docs/factory/OPERATING.md`, WHEN man den Inhaltsverzeichnis-Eintrag
  `[Anhang: Branch-Protection richtig einordnen](#anhang-branch-protection-richtig-einordnen)` anklickt, THEN führt er
  weiterhin auf den Anhang (Überschrift unverändert).
- [ ] **AK7 – Guard (TDD):** GIVEN `scripts/checks/tests/run-tests.sh`, WHEN die Suite läuft, THEN prüft ein Guard
  „#72" die Aussagen aus AK1, AK3, AK4 und AK5 auf dem ausgeschnittenen Anhang (von der Anhang-Überschrift bis zur
  nächsten `## `-Überschrift bzw. Dateiende) – positive Anker über `flat_286()`; der Guard war vor der Textänderung
  rot (Mutationsbeleg in der Task-Datei, Technische Notizen). Die positiven Anker haben eine
  Anwesenheits-Vorbedingung (Anhang-Ausschnitt nicht leer), damit die Abwesenheits-Assertionen aus AK4/AK5 nicht auf
  leerer Eingabe grün werden.
- [ ] **AK8 – Herkunftsbegriffe:** GIVEN alle geänderten Dateien, WHEN der C1-Guard
  (`scripts/project/tests/run-tests.sh`) läuft, THEN ist er grün; keiner der Herkunftsbegriffe aus
  `PROJECT-CONTEXT.md` → „Konventionen" kommt im neuen Anhang vor.
- [ ] **AK9 – Gates grün:** GIVEN der fertige Branch, WHEN `bash scripts/checks/tests/run-tests.sh`,
  `bash scripts/project/tests/run-tests.sh` und `scripts/checks/pre-push.sh` laufen, THEN sind sie grün.
- [ ] **AK10 – PR schließt das Issue:** GIVEN PR #78, WHEN man den PR-Body liest, THEN enthält er `Closes #72`.

## Fehlerszenarien

- [ ] Der Anhang wird beim Ausschneiden für den Guard nicht gefunden (Überschrift umbenannt) → der Guard schlägt fehl
  (Anwesenheits-Vorbedingung), statt still grün zu werden.
- [ ] Beim Umsetzen fällt eine weitere Stelle in `OPERATING.md` oder einer anderen ausgelieferten Datei auf, die
  ADR-029 widerspricht → nicht in dieser Task beheben; Schwelle Issue/`kleinfunde.md` nach `git-workflow.md`.
- [ ] Die Check-Liste in ADR-029 ändert sich später → der Anhang bleibt richtig, weil er nur verweist (AK2).

## Offene Fragen

- [x] Anhang neu fassen oder streichen? → Neu fassen mit stabiler Überschrift: der Abschnitt beantwortet weiterhin eine
  echte Frage („Wie wichtig ist Branch-Protection?"), und Inhaltsverzeichnis-Links bleiben gültig.
- [x] Guard in welcher Suite? → Ausgelieferte Suite: `OPERATING.md` ist Seite `factory` und wird ausgeliefert; der
  Guard setzt keine Datei voraus, die nur dieses Repo hat.
- [x] Branch-Typ: `start-work.sh` hat `feature/` vergeben; nach der Tabelle in `git-workflow.md` wäre `docs/` passend.
  Kein Gate prüft den Typ nach dem Push; der Branch bleibt, um PR #78 nicht neu anlegen zu müssen.
