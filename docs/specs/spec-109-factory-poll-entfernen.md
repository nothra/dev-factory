# Spec: factory-poll und Label `factory::run` entfernen (ADR-068 Folge-Task A)

> Issue #109 · Architektur: Factory-ADR-068 §2 und Nachtrag 2026-12-12 (Entscheidungen der Folge-Task A) ·
> Vorgänger: Spec #46 (Feature-Inventur), Spec #103 (`FACTORY_CREATE_ISSUE_TOKEN`), Spec #91 (Seam, F8)

## Kontext

ADR-068 hat entschieden, dass der Async-Start über `factory-poll` und das Label `factory::run` entfällt: 444
Zeitplan-Läufe im Ursprungs-Repo waren alle Leerläufe, nie trug ein Issue `factory::run`, und das Design überspringt
Phase 1 (nothra/tch-gastro-services#288). Ausgelieferter, ungenutzter Code kostet Testzeit und verrottet.

Mit dem Job `factory-poll` entfällt außerdem der einzige CI-Aufrufer von `FACTORY_CREATE_ISSUE_TOKEN` (#103) und die
einzige Begründung der `factory::`-Denylist im Issue-Seam (ADR-018). Beide Punkte hat ADR-068 dieser Task zur
Entscheidung übertragen. **Entscheidungen des Maintainers (2026-12-12), dokumentiert im ADR-068-Nachtrag:**

- **E-A1 · Token ganz entfernen.** `FACTORY_CREATE_ISSUE_TOKEN` entfällt vollständig: Override im Seam, Tests aus #103,
  Abschnitt „Zweites Token“ in `OPERATING.md`. `create_factory_issue` nutzt im Konsumenten wieder nur das aktive
  `gh`-Login (Verhalten vor #103).
- **E-A2 · Denylist entfernen.** Der Seam verwirft `factory::`-Labels nicht mehr; der Präfix hat keine Bedeutung mehr.
- **E-A3 · Aufräumen in den Repos nach dem Merge.** Labels `factory::*` und das Environment `factory-poll` samt Secret
  werden nicht von der Pipeline gelöscht, sondern nach dem Merge einzeln mit Freigabe des Maintainers.

Konsumenten erhalten die Löschung über `factory-sync.sh`: Pfade des alten Locks, die das neue Manifest nicht mehr nennt,
werden beim Abholen gelöscht (ADR-063 D3/E3).

## Scope

**Inbegriffen** – maßgeblich ist die Grep-Regel aus ADR-068 §2: **alle** Treffer von
`git grep -e factory-poll -e 'factory::' -e FACTORY_CREATE_ISSUE_TOKEN` außerhalb der Historie (Definition in AK109.1).
Bekannte Stellen (Stand 2026-12-12, nicht abschließend):

1. **Löschen:** `scripts/factory-poll.sh`, `.github/workflows/factory-poll.yml`, ihre zwei Zeilen in
   `docs/factory/OWNERSHIP.md`.
2. **Ausgelieferte Suite `scripts/checks/tests/run-tests.sh`:** Testblöcke zu factory-poll (Existenz/Struktur,
   `poll_yaml_block`, #284 AK1–AK6, W-1/W-2, Materialisierung „A (ADR-013)“, Guard/Budget), AK103.6 samt Mutanten
   (`poll_issue_token_guard`, `poll_token_mutant_103`), #314 AK15 (`poll_permission_guard`) und der AK12-Assert auf
   „`pull-requests: read`“ in `OPERATING.md`, der Eintrag `factory-poll|$POLL_YML` in der yq-Abnehmerschleife (#258),
   `factory-poll.yml` in der Workflow-Schleife (#431, Zeile ~9141), Haupttest „13. Security-Guard“, die Kommentare,
   die factory-poll als Muster oder Aufrufer nennen (~1900, ~4328). Hilfsfunktionen, die danach keinen Aufrufer mehr
   haben, entfallen mit.
3. **`scripts/checks/tests/factory-lock-103-tests.sh`** entfällt ganz (samt Einbindung in Testgruppen/Runner und
   Ownership-Zeile); **`scripts/checks/tests/factory-lock-91-tests.sh`**: Nebentest AK91.2 „factory::-Guard“ entfällt,
   die Label-Degradation bleibt geprüft.
4. **Projekt-Suite `scripts/project/tests/run-tests.sh`:** Eintrag `factory|.github/workflows/factory-poll.yml` im Guard
   `#431 AK-F4`.
5. **Seam `scripts/lib/create-issue.sh`:** `_cri_is_reserved_label` und beide Verwerf-Zweige (Art- und Aspekt-Label),
   `_cri_use_issue_token`, der Token-Zweig in `_cri_warn_upstream_failed` und die Kopfkommentare dazu.
6. **Weitere Skripte:** Kommentar in `scripts/run-pipeline.sh` (~205), Kopf von `scripts/install-yq.sh` (~16).
7. **Skills (`.claude/**`, nur über Patch-Workflow):** den Satz zum `factory::`-Präfix in `.claude/commands/review.md`,
   `codify.md`, `security-review.md` streichen.
8. **Doku:** `docs/factory/FACTORY.md` Zeile „Async-Start“; `docs/factory/OPERATING.md` §0.4 (Async-Start), der
   Abschnitt „Zweites Token: `FACTORY_CREATE_ISSUE_TOKEN`“ (§0.6), die Verweise in §2 (Async-Trigger-Labels, ~512) und
   ~552, die yq-Abnehmerliste (~641) und der Hinweis, dass Prozess-Metriken nur noch lokal entstehen (AK109.6);
   `docs/factory/guidelines/git-workflow.md` Abschnitt „`factory::`-Labels“ und ADR-013-Satz zum Auto-Trigger (~97).
9. **ADR-Pflege:** ADR-008 Status „Superseded by ADR-068“ (auch in `docs/factory/adr/README.md`); Nachtrag
   „gegenstandslos seit ADR-068“ in ADR-013 (Entscheidung 4) und ADR-045 (Entscheidung 8); dieselbe Statusnotiz für
   ADR-018 (Ausnahme `factory::`-Präfix, E-A2) und ADR-063 Nachtrag E67–E72 (Token und Environment, E-A1). Die bisherigen
   Vorab-Hinweise („bis die Entfernung gemergt ist …“) werden durch den endgültigen Nachtrag ersetzt.
10. **`docs/factory/kleinfunde.md`:** die drei Kleinfunde, die nur factory-poll oder das Token betreffen (F8-Meldung bei
    gesetztem Token, Branch-Regel am Environment, Deployment-Einträge je Poll-Lauf), werden als gegenstandslos entfernt;
    im Kleinfund „Task-ID nicht auf Ziffern geprüft“ entfällt die Klammer zu `factory-poll.sh`.
11. **`CHANGELOG.md` „Unreleased“:** den #103-Eintrag (Token, Environment `factory-poll`) durch einen Eintrag zur
    Entfernung ersetzen, mit Konsumenten-Hinweis: factory-poll und `FACTORY_CREATE_ISSUE_TOKEN` entfallen; Environment
    `factory-poll` samt Secret und die Labels `factory::*` im eigenen Repo löschen; Funde aus CI landen wie vor #103
    in F8. Ältere, bereits releaste Einträge bleiben unverändert.

**Nicht inbegriffen:**
- Labels, Environments oder Secrets in irgendeinem Repo löschen (E-A3, menschlicher Schritt nach dem Merge).
- Änderungen an `run-pipeline.sh` über den Kommentar hinaus (ADR-068 Konsequenzen: factory-poll ruft die Pipeline nur
  von außen auf). Interrupt-Sentinel und Exit-Codes bleiben unverändert.
- Historie: `tasks/`, `docs/specs/`, `docs/factory/lessons/`, ältere ADR-Texte und -Nachträge, releaste
  CHANGELOG-Abschnitte (siehe AK109.1).
- Folge-Task B (Konsumenten-Teilmenge der Suite, #110) und die Randbefunde aus #46.
- Ein neuer CI-Weg für Factory-Funde aus Konsumenten-CI.

## Akzeptanzkriterien

- [ ] **AK109.1 · Grep-Regel erfüllt.** GIVEN der Branch nach der Umsetzung WHEN
  `git grep -l -e factory-poll -e 'factory::' -e FACTORY_CREATE_ISSUE_TOKEN -- ':!tasks/' ':!docs/specs/' ':!docs/factory/lessons/' ':!docs/factory/adr/'`
  läuft THEN ist der einzige Treffer `CHANGELOG.md`, und dort stehen die Begriffe nur im neuen „Unreleased“-Eintrag zur
  Entfernung und in bereits releasten Abschnitten. ADR-Texte unter `docs/factory/adr/` sind Historie und bleiben
  inhaltlich unverändert (z. B. Erwähnungen in ADR-012, -029, -065); dort ändern sich nur die Statusnotizen aus AK109.5.
- [ ] **AK109.2 · Dateien und Ownership entfernt.** GIVEN der Branch WHEN die Dateien und `OWNERSHIP.md` geprüft werden
  THEN existieren `scripts/factory-poll.sh`, `.github/workflows/factory-poll.yml` und
  `scripts/checks/tests/factory-lock-103-tests.sh` nicht mehr, `OWNERSHIP.md` nennt sie nicht, und der Ownership-Check
  (`bash scripts/checks/ownership-check.sh`) sowie die Manifest-Erzeugung laufen fehlerfrei.
- [ ] **AK109.3 · Seam ohne Token und ohne Denylist.** GIVEN ein Konsumenten-Aufruf von `create_factory_issue` mit
  `gh`-Stub WHEN eine Umgebungsvariable `FACTORY_CREATE_ISSUE_TOKEN` gesetzt ist THEN laufen die `gh`-Aufrufe mit dem
  unveränderten `GH_TOKEN`/Login (die Variable wird ignoriert); AND GIVEN `create_issue` mit einem Art- oder
  Aspekt-Label `factory::x` WHEN es aufgerufen wird THEN wird das Label wie jedes andere Label behandelt (kein Verwerfen,
  keine „reserviert“-Meldung). Belegt durch Tests in der ausgelieferten Suite.
- [ ] **AK109.4 · Skills ohne `factory::`-Satz.** GIVEN die Skills `review.md`, `codify.md`, `security-review.md` WHEN
  der Patch angewendet ist THEN enthält keiner den Satz zum `factory::`-Präfix; die übrigen Anweisungen zum Seam bleiben
  wortgleich.
- [ ] **AK109.5 · ADR-Pflege.** GIVEN `docs/factory/adr/` WHEN die ADRs gelesen werden THEN trägt ADR-008 den Status
  „Superseded by ADR-068“ (auch im ADR-Index `README.md`), ADR-013 (E4), ADR-045 (E8), ADR-018 (`factory::`-Ausnahme)
  und ADR-063 (Nachtrag E67–E72) je einen Nachtrag „gegenstandslos seit ADR-068“ mit Verweis auf #109, und die
  Vorab-Hinweise „bis die Entfernung gemergt ist“ sind ersetzt. ADR-068 nennt die Entscheidungen E-A1 bis E-A3.
- [ ] **AK109.6 · Betriebsdoku.** GIVEN `OPERATING.md`, `FACTORY.md`, `git-workflow.md` WHEN sie gelesen werden THEN
  gibt es keinen Async-Start-Abschnitt, keine Label-Zustandsmaschine `factory::*` und keinen Abschnitt zum zweiten
  Token mehr; `OPERATING.md` §5.2 (Prozess-Metriken) sagt ausdrücklich, dass die Messung nur noch aus lokalen
  Pipeline-Läufen entsteht; Verweise auf „§0.4“ zeigen nicht ins Leere.
- [ ] **AK109.7 · Konsumenten-Hinweis.** GIVEN `CHANGELOG.md` „Unreleased“ WHEN ein Konsument die Release-Notes liest
  THEN steht dort: factory-poll und `FACTORY_CREATE_ISSUE_TOKEN` entfallen (Factory-ADR-068, #109), die Dateien werden
  beim nächsten `factory-sync.sh` gelöscht, Environment `factory-poll` samt Secret und die Labels `factory::*` kann der
  Konsument löschen, Funde aus CI landen wieder in F8. Der #103-Eintrag zum Einrichten des Environments ist entfernt.
- [ ] **AK109.8 · Gates grün.** GIVEN der Branch WHEN `bash scripts/checks/tests/run-tests.sh`,
  `bash scripts/project/tests/run-tests.sh` und die Syntaxprüfung über alle `*.sh` laufen THEN sind alle grün, und kein
  verbleibender Test referenziert eine gelöschte Datei oder Hilfsfunktion.

## Fehlerszenarien

- [ ] **FS109.1 · Verwaiste Testhelfer.** Ein Helfer (`poll_yaml_block`, `poll_permission_guard`,
  `poll_issue_token_guard`, Mock-Bausteine) bleibt ohne Aufrufer oder ein Test ruft einen gelöschten Helfer auf → durch
  AK109.1-Grep und grüne Suite ausgeschlossen; Helfer ohne Aufrufer werden entfernt.
- [ ] **FS109.2 · Guard über alle getrackten Dateien** (Ownership, Manifest, `#431 AK-F4`, Workflow-Schleifen) findet
  die gelöschten Pfade nicht mehr und muss die Liste angepasst bekommen, statt rot zu werden → AK109.2, AK109.8.
- [ ] **FS109.3 · Gesperrte Pfade im Headless-Lauf.** Das Löschen getrackter Dateien und Änderungen unter `.claude/**`
  laufen in der Pipeline über `tasks/patch-109.diff` (Lessons #92, #45). Tests, die den Endzustand der Skills prüfen,
  bleiben bis zum Apply rot; der Push wird bis zur Freigabe des Patches zurückgehalten.
- [ ] **FS109.4 · Zahl-Asserts.** Asserts, die eine Anzahl von Workflows, Ownership-Zeilen oder Testgruppen zählen,
  werden angepasst statt umgangen.

## Offene Fragen

- [x] Token entfernen oder dokumentiert lassen → **ganz entfernen** (E-A1, Maintainer 2026-12-12).
- [x] Denylist `factory::` behalten oder entfernen → **entfernen** (E-A2, Maintainer 2026-12-12).
- [x] Labels/Environment/Secret in den Repos → **nach dem Merge, einzeln mit Freigabe** (E-A3, Maintainer 2026-12-12).
