# Security Review: Task 46

Gegenstand: `git diff origin/main...HEAD` – Entscheidungs-Task ohne Produktionscode (ADR-068, Spec 46, Banner/Hinweise in
ADR-008/013/045/063/064, `CHANGELOG.md`, Task-/Review-Datei, Telemetrie-CSV, eine Zahl in der ADR-Nummernliste des Guards
`#426 AK-B1` in `scripts/checks/tests/run-tests.sh`).

## Kritische Findings (Blocker)
- keine

## Wichtige Findings
- keine

## Hinweise
- [ ] [Secret-Hygiene / Folge-Task A] ADR-068 §2 (`docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md`,
  Zeilen 55–60, 76–78) regelt, dass Konsumenten das Environment `factory-poll` nicht mehr neu einrichten. Für Konsumenten,
  die Environment und `FACTORY_CREATE_ISSUE_TOKEN` schon eingerichtet haben, fehlt eine Aufräum-Anweisung. Sonst bleibt
  nach der Entfernung ein ungenutztes Token mit Schreibrecht auf Issues im Konsumenten-Repo liegen. Empfehlung: Folge-Task A
  nimmt in den `CHANGELOG`-Eintrag die Anweisung auf, das Token zu widerrufen und Environment samt Secret zu löschen.
- [ ] [Gate-Niveau / Folge-Task B] ADR-068 §5 Punkt 4 und „Offen für B“ (Zeilen 115–117, 130): Das gesenkte Gate-Niveau
  beim Konsumenten stützt sich auf die Release-Bedingung „Tag nur von grünem `factory-self-test`“, die heute nicht
  erzwungen ist. Die Reihenfolge ist nicht festgelegt. Empfehlung: Folge-Task B verkleinert den Konsumenten-Check erst,
  wenn die Release-Bedingung erzwungen ist. Sonst sichert in der Zwischenzeit nur `factory-integrity` die Merges der
  Konsumenten ab.
- [x] [Secrets / personenbezogene Daten] Keine Secrets, Token-Werte, E-Mail-Adressen, Hostnamen oder Home-Pfade im Diff.
  `tasks/telemetry-46-20261212T183506Z.csv` ist personenfrei (Zeitstempel, Task, Schritt, Metrik, Modell, Agent-Typ, Wert;
  keine Nutzer-, Host- oder Session-ID) und entspricht damit Factory-ADR-049. Treffer auf „token“ sind nur der Variablenname
  `FACTORY_CREATE_ISSUE_TOKEN` und der Metrikname `claude_code.token.usage`.
- [x] [Wegfall von Kontrollen] ADR-068 entfernt keine Kontrolle sofort; die Banner halten fest, dass bis zum Merge von
  Folge-Task A alles gilt. Die `factory::`-Denylist (`scripts/lib/create-issue.sh`) hat nur `factory::run` als Begründung
  (andere Workflows werten `factory::`-Labels nicht aus). „Behalten oder entfernen“ ist samt aller betroffenen Tests und
  Skill-Texte für A festgehalten. Die Ruleset-Änderung (ADR-029) ist für B als Pflicht mit ADR-Nachtrag und `gh api`-Abgleich
  vermerkt.
- [x] [Injection] Keine ausführbaren Marker, keine Anweisungen an Agenten und keine Befehlsersetzungen in den neuen
  Markdown-Texten; die einzigen HTML-Kommentare sind Template-Platzhalter der Task-Datei.
- [x] [Test-Guard] `run-tests.sh` hängt nur `068` an die feste Liste der ADR-Nummern – kein Risiko.

Out-of-Scope: Beide offenen Hinweise sind keine ausnutzbaren Risiken im heutigen Stand. Sie gehören in den Umfang der
Folge-Tasks A und B (ADR-068 §7), die nur nach Freigabe angelegt werden. Deshalb gibt es kein eigenes Issue und keinen
Kleinfund.

## Ergebnis
PASSED
