# Spec: Feature-Inventur der Pipeline-Zusatzfunktionen vor dem Issue-Umzug

> Issue #46. Entscheidungs-Task: Ergebnis ist [ADR-068](../factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md),
> nicht Code. Zeitpunkt: vor nothra/tch-gastro-services#429 (T3), damit keine Issues für gestrichene Funktionen umziehen.

## Kontext

Acht Zusatzfunktionen der Pipeline kosten zusammen etwa die Hälfte der lokalen Suite-Laufzeit:
Telemetrie, factory-poll, Modell-Tier, Turn-Budget, Prozess-Metriken, Post-Merge-Verify, Interrupt und Stale-Verdict.
Ihr Nutzen im Ein-Maintainer-Setup war nie belegt (Kostentabelle in #46, Messung in #55, Messstand 2026-12-01). Je Funktion braucht es eine
Entscheidung mit Beleg: bleibt / optional (Default aus) / entfällt.

Zusätzlich verlangt der erste Kommentar in #46 eine Bewertung, ob ein Konsument die volle Self-Test-Suite als
Required Check laufen lassen muss.

## Entscheidungen des Maintainers (2026-12-12)

> Zusammenfassung; maßgeblich sind ADR-068 §1 und §5.

| Funktion | Entscheidung |
|---|---|
| Interrupt, Stale-Verdict, Turn-Budget | bleibt |
| Modell-Tier, Telemetrie, Prozess-Metriken | bleibt (gegen die Empfehlung „entfällt“ bzw. „optional“) |
| Post-Merge-Verify | optional (Default aus) = Ist-Zustand |
| factory-poll / `factory::run` | entfällt |
| Self-Test-Suite beim Konsumenten | Grundsatz „Teilmenge“ in derselben ADR, Details in der Umsetzungs-Task |

## Scope

**Inbegriffen:**
- ADR-068 mit Beleg, Testkosten und Entscheidung je Funktion
- Index-Zeile in `docs/factory/adr/README.md`
- Einordnung der offenen Issues aus dem Ursprungs-Repo für T3 (schließen / übertragen / nicht betroffen)
- Grundsatz der Konsumenten-Teilmenge (ADR-068 §5)
- Benennung der Folge-Tasks

**Nicht inbegriffen:**
- Entfernen von factory-poll (Skript, Workflow, Tests, Labels, Doku, CI-Weg des Tokens) → Folge-Task A.
  Begründung: Der Umfang berührt ausgelieferte Doku, Ownership, Drift-Guards und den gerade gemergten Token-Weg aus #103.
  Klein ist das nicht.
- Herausschneiden der Konsumenten-Teilmenge, Anpassen von `factory-ci.yml`, Ruleset-Migration → Folge-Task B
- Statuswechsel von ADR-008 auf „Superseded“: erst mit dem Merge von Folge-Task A
- Schließen oder Übertragen von Issues und Anlage der Folge-Issues: nach außen sichtbar, nur mit Freigabe im Chat
- Laufzeit-Maßnahmen an der Suite (#55)

## Akzeptanzkriterien

- [ ] **AK1 · Entscheidung je Funktion** GIVEN die acht Funktionen aus #46 WHEN ADR-068 gelesen wird THEN steht für jede
  Funktion genau eine Entscheidung (bleibt / optional (Default aus) / entfällt). Daneben stehen ein Nutzungsbeleg mit
  Quelle und die Testkosten (lokal/CI). Die Entscheidungen entsprechen der Tabelle oben.
- [ ] **AK2 · Abweichung von der Beleglage begründet** GIVEN eine Funktion, die ohne belegte Auswertung bleibt
  (Telemetrie, Modell-Tier, Prozess-Metriken) WHEN ADR-068 gelesen wird THEN hält die ADR die Beleglücke und ein Kriterium
  für die Neubewertung fest.
- [ ] **AK3 · Umfang von „entfällt“** GIVEN factory-poll entfällt WHEN ADR-068 §2 gelesen wird THEN nennt sie alles, was
  die Folge-Task entfernt. Ausdrücklich gehört dazu der CI-Weg von `FACTORY_CREATE_ISSUE_TOKEN` im Job `factory-poll`.
- [ ] **AK4 · Issue-Einordnung für T3** GIVEN die offenen Issues nothra/tch-gastro-services#288, nothra/tch-gastro-services#290,
  nothra/tch-gastro-services#336, nothra/tch-gastro-services#342, nothra/tch-gastro-services#275,
  nothra/tch-gastro-services#359, nothra/tch-gastro-services#178, nothra/tch-gastro-services#323 WHEN ADR-068 §6 gelesen wird THEN hat jedes genau eine Einordnung: schließen statt übertragen,
  übertragen oder nicht betroffen. Für „entfällt“ steht „schließen statt übertragen“.
- [ ] **AK5 · Grundsatz Konsumenten-Teilmenge** GIVEN die Frage aus #46 nach der vollen Suite beim Konsumenten WHEN
  ADR-068 §5 gelesen wird THEN ist festgehalten:
  - volle Suite nur im Factory-Repo
  - Teilmenge als Required Check beim Konsumenten, in eigener Datei
  - Release-Tag nur von grünem `main`
  - kein „Job, aber nicht required“
  - `commands.test` beim Konsumenten ist seine Produkt-Suite
  - offene Punkte (Check-Name, Schnitt, Ruleset-Migration) an Folge-Task B übergeben
- [ ] **AK6 · Index und Konventionen** GIVEN ADR-068 WHEN die Suiten laufen THEN listet `docs/factory/adr/README.md` sie
  (Guards „#426 AK-B1“ mit `068` in der festen Nummernliste und „#426 AK-B4“ grün). Die ADR enthält Herkunftsbegriffe nur in der qualifizierten Form
  `nothra/tch-gastro-services#<nr>`, und alle relativen ADR-Links zeigen auf vorhandene Dateien.
- [ ] **AK7 · Folge-Tasks benannt** GIVEN die Entscheidungen WHEN ADR-068 §7 gelesen wird THEN sind Folge-Task A
  (factory-poll entfernen) und B (Konsumenten-Teilmenge) beschrieben. Angelegt werden sie erst nach Freigabe.

## Fehlerszenarien

- [ ] Eine Einordnung in §6 widerspricht der Entscheidung in §1, z. B. ein Issue zu einer Funktion mit „entfällt“ steht
  auf „übertragen“ → Review-Finding. AK4 prüft die Deckung.

## Randbefunde (nicht Scope, Anlage nur nach Freigabe)

- **Turn-Budget invertiert bei statischem Override:** Setzt ein Konsument `skills.implement.max_turns` höher als die
  Default-Stufen (z. B. 80), nutzt `select_max_turns` diesen Wert nur unterhalb von `mid.from`. Ab 6 AK greifen
  `mid`=40 und `high`=60 aus den Defaults. Große Tasks bekommen dann weniger Turns als kleine
  (`scripts/lib/tier-select.sh:80`, `scripts/run-pipeline.sh:275`).
- **`/codify` mit `max_turns: 8` reißt wiederholt:** Belege in `tasks/codify-55.md`, `codify-66.md` und `codify-92.md`.

## Offene Fragen

- [x] Entscheidung je Funktion → vom Maintainer am 2026-12-12 getroffen (Tabelle oben)
- [x] Konsumenten-Teilmenge in derselben ADR? → ja, als Grundsatz
