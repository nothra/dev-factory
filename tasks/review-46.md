# Review: Task 46

> Drei Runden (Logik · Code-Qualität · Architektur), 2026-12-12. Diff: ADR-068, `adr/README.md`, Spec 46,
> Guard `#426 AK-B1` in `scripts/checks/tests/run-tests.sh`, Task-Datei.

## Kritische Findings (müssen behoben werden)

_keine_

## Wichtige Findings (sollten behoben werden)

- [x] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:47-57] §2 nennt nicht alles, was Folge-Task A entfernt (AK3 verlangt das aber). Es fehlen: `OPERATING.md` „Zweites Token“ (Z. 238-275, mit dem Environment `factory-poll` beim Konsumenten, dem Testlauf `workflow_dispatch` und der Rotation) sowie die Denylist für das Präfix `factory::` im Issue-Seam (`scripts/lib/create-issue.sh:86-96`, ADR-018 Z. 70-73, Test `factory-lock-91-tests.sh:186`). Deren einzige Begründung ist `factory::run`; behalten oder entfernen muss die Folge-Task entscheiden. Dazu kommen Verweise, die veralten: Kommentar `scripts/run-pipeline.sh:205`, Kopf von `scripts/install-yq.sh:15-16`, Projekt-Guard `scripts/project/tests/run-tests.sh:379` (#431 AK-F4) und die Asserts AK103.6/103.7 (`run-tests.sh:600-630`, `factory-lock-103-tests.sh:261-268`).
- [x] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:84-93] Laut ADR stützt sich das gesenkte Gate-Niveau beim Konsumenten auf die Release-Bedingung §5.4 („Tag nur bei grünem `factory-self-test`“). Erzwungen ist sie aber nirgends: weder `release.yml` noch `factory-release-check.sh` prüfen einen Lauf. Das gehört als vierter Punkt in „Offen für die Umsetzungs-Task (§7, B)“.
- [x] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:76-83] §5 klärt nicht, wie die Teilmenge zum Kriterium aus ADR-064 D6 steht. D6 verlangt: Die ausgelieferte Suite ist konsumenten-neutral, und was den Zustand projekteigener Dateien prüft, gehört in die Projekt-Suite. Die Teilmenge prüft aber „`commands.*` und Gates mit der Konsumenten-Config“. „Ergänzt D6“ reicht hier nicht. Die Abgrenzung (Fixture oder echte Config) gehört als offener Punkt zu B.
- [x] [docs/factory/adr/008-async-trigger-mechanism.md:3-4] ADR-008 bleibt bis zum Merge von A „Accepted“, ohne Hinweis auf den Beschluss. `FACTORY.md` verweist weiter darauf. Vorschlag: jetzt ein Banner im Status-Block, Muster wie ADR-038 Z. 6 („> **Ablösung beschlossen in ADR-068 §2**“), oder Status `Deprecated` (`adr/README.md:38`). `Superseded` bleibt bei A.
- [x] [docs/factory/adr/063-*.md:91, docs/factory/adr/064-*.md:64-69] ADR-068 „ergänzt“ ADR-063 und ADR-064 D6, aber keine der beiden hat einen Gegenverweis (sonst üblich, z. B. `063:456` „Nachtrag … Verweis auf ADR-064“). ADR-063 Z. 91 sagt weiter, dass beim Konsumenten die volle Suite läuft.
- [x] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:32, docs/specs/spec-46-feature-inventur-zusatzfunktionen.md:54-55, tasks/task-46-feature-inventur-zusatzfunktionen.md:34] Unqualifizierte Verweise auf das Ursprungs-Repo verstoßen gegen die CLAUDE.md-Regel „Referenzen qualifizieren“: `#312` (ADR, in diesem Repo nicht vorhanden), `#290, #336, #342, #275, #359, #178, #323` (Spec) und `#288/#290` (Task). Jeweils als `nothra/tch-gastro-services#<nr>` schreiben. Die Testnamen `#426 AK-B*` sind ausgenommen.
- [x] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:103] Die Funktion heißt in §6 „Turn-Limit-Retry“, in §1 aber „Turn-Budget“. Damit lässt sich die Deckung §6 ↔ §1 (AK4) für diese Zeile nicht direkt prüfen. Vorschlag: „Turn-Budget (Turn-Limit-Retry)“.
- [x] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:15 ↔ docs/specs/spec-46-feature-inventur-zusatzfunktionen.md:10] Die Herkunft der Messung widerspricht sich. ADR: „Messung in #46 …, Details in #55“. Spec: „Kostentabelle in #46, Messung in #55“.

## Nitpicks (optional)

- [x] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:6] „Löst ADR-008 ab“ steht im Präsens. Besser: „… sobald Folge-Task A gemergt ist (§2)“.
- [ ] (offen, Entscheidung des Maintainers) [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:42-43] Das Kriterium für die Neubewertung hat weder einen Auslöser bzw. Termin für die „nächste Inventur“ noch eine Folge, wenn es erfüllt ist.
- [x] (teilweise: CSV-Zahl nach Repo aufgeschlüsselt) [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:29-38] Die Quellen stehen nur gesammelt (Z. 21-23). Bei Zahlen wie 64 Aufrufe, 444 Läufe oder 19 CSVs fehlt das Repo bzw. der Befehl. Im Factory-Repo sind 17 CSVs getrackt.
- [x] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:95] „AK3.1“ lässt sich mit AK3 dieser Spec verwechseln. Besser „T3-AK3.1“.
- [x] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:14] „~475 Asserts ≈ 16 %“ ohne Bezugsstand. Die Task nennt 3628 Asserts (dann ~13 %); den Messstand 2026-12-01 dazuschreiben.
- [ ] (bewusst offen, inhaltlich vertretbar) [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md] Es fehlt der Abschnitt „Begründung“ der README-Vorlage, und die Alternativen stehen als Liste statt als `### Option`. Inhaltlich ist es vertretbar, weil die Begründung in §1 und §5 steckt.
- [x] [Spec:16,86 · ADR:5,41,119 · Task:39] Die Rolle heißt uneinheitlich „Entwickler“ bzw. „Maintainer“; einen Begriff wählen.
- [ ] (offen, Wortlaut der Empfehlung kennt nur der Maintainer) [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:117-119 ↔ Spec:21] Wer „optional“ bzw. „entfällt“ empfohlen hat und für welche Funktion, ist zwischen ADR und Spec unterschiedlich dargestellt.
- [x] [docs/specs/spec-46-feature-inventur-zusatzfunktionen.md:18-24,58-64] Entscheidungstabelle und Grundsatzliste stehen doppelt in Spec und ADR. Ein Halbsatz „maßgeblich ist ADR-068“ würde Drift ausschließen.
- [ ] (bewusst offen: bei 051/065 steht die Beziehung im ADR-Titel, den Guard B4 abgleicht – Titeländerung nicht nötig) [docs/factory/adr/README.md:125] In der Indexzeile fehlt die Beziehung („löst ADR-008 ab, ergänzt ADR-064 D6“), wie bei 051 und 065.
- [x] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:78,82-83] Als offene Fragen für B nennen: die Abgrenzung der Teilmenge „Config-Schichtung“ zum Required Check `config-validation` und die Einbindung der Teilmengen-Datei in den Gruppen- und Parallelmechanismus (ADR-066).

## Positives

- Die Belegtabelle ist ehrlich: Die Abweichung von der Beleglage ist ausdrücklich festgehalten, mit Gegenbelegen zur Telemetrie, und die kleine Einsparung (~19 s) wird nicht beschönigt.
- Die Testkosten summieren sich exakt: lokal 1359 s ≈ ~1360 s, in CI 54,8 s ≈ ~55 s.
- §6 deckt sich inhaltlich mit §1. Alle acht Issues sind offen, die Einordnung ist plausibel (#290 betrifft den einzigen Install in `factory-poll.yml`).
- Faktenstichproben stimmen: Interrupt-Log 5 Zeilen, #61 „4 von 6“, einziger CI-Aufrufer des Tokens ist `factory-poll.yml:61`, Nachträge E67–E72 in ADR-063.
- Alle 11 ADR-Links zeigen auf vorhandene Dateien. Herkunftsbegriffe kommen nur qualifiziert vor. OWNERSHIP ist über die Globs `docs/factory/adr/**`, `docs/specs/**` und `tasks/**` abgedeckt.
- Die Guard-Ergänzung `068` folgt dem Präzedenzfall ADR-067 (3dbcf1e). Zusammen mit B4 ist der Index abgesichert. Tabellen-Markdown und Indexformat sind sauber.
- Der Scope ist eingehalten: nichts Außenwirksames ohne Freigabe, `run-pipeline.sh` unverändert, CHANGELOG zu Recht unberührt.

## Empfehlung
NEEDS_REWORK
