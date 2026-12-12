# Review: Task 46

> Zweiter Durchgang (Iteration 2 von max. 3), drei Runden (Logik · Code-Qualität · Architektur), 2026-12-12.
> Geprüft: Diff `origin/main...HEAD` nach der Nacharbeit (9c3e818). Der erste Durchgang steht in der Git-Historie dieser
> Datei (Commit 9c3e818). Seine 8 wichtigen Findings sind tatsächlich umgesetzt, nicht nur abgehakt. Die 4 dort bewusst
> offenen Nitpicks werden hier nicht wiederholt.

## Kritische Findings (müssen behoben werden)

_keine_

## Wichtige Findings (sollten behoben werden)

- [ ] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:59-62] §2 nennt bei der `factory::`-Denylist noch nicht alles, was die Folge-Task A anfasst, und AK3 verlangt „alles“. Es fehlen (1) die Skill-Texte `.claude/commands/review.md:99`, `.claude/commands/codify.md:94` und `.claude/commands/security-review.md:101` („Der `factory::`-Präfix ist der Pipeline vorbehalten und wird vom Seam verworfen“) und (2) der Haupttest der Denylist `scripts/checks/tests/run-tests.sh:949-957` („13. Security-Guard …“). Genannt ist nur der Nebentest in `factory-lock-91-tests.sh`. Wird die Denylist entfernt, werden beide falsch bzw. rot.
- [ ] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:102-103] §5.6 sagt „So steht es in der Doku und in `/setup-project`“. Das stimmt nicht: Der Begriff „Produkt-Suite“ kommt nur in `docs/specs/spec-51-pre-push-suite-skip.md:18` und im Kommentar `scripts/project/checks/factory-suite-gate.sh:16` vor. `setup-project.md:126` sagt nur, dass `ci.yml` dieselben Kommandos wie `commands.test` nutzt; `OPERATING.md` sagt dazu nichts. Entweder als Soll formulieren und den Doku-Nachtrag unter „Offen für B“ aufnehmen oder den Halbsatz streichen.
- [ ] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:105-112] §5 ändert den Satz der Required Checks beim Konsumenten (Teilmenge, eventuell neuer Check-Name, „Migration im Ruleset“), nennt aber ADR-029 (`docs/factory/adr/029-branch-protection-main-ruleset.md`) nicht. ADR-029:145 und :220 verlangen für Ruleset-Änderungen „einen neuen ADR + den dokumentierten `gh api`-Befehl“, und ADR-029 führt die Check-Liste der Konsumenten. Vorschlag für „Offen für B“: „Nachtrag in ADR-029 (Check-Liste der Konsumenten, Soll-Ist-Abgleich), falls Name oder Umfang des Checks sich ändern“.
- [ ] [docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:6-8, CHANGELOG.md:10-20] Der Banner in ADR-063 nennt nur §5. ADR-068 betrifft ADR-063 aber noch an zwei Stellen: §2 macht den Nachtrag E67–E72 (Environment `factory-poll`, #103) hinfällig, und §5.4 verschärft D6 (ADR-063:145-152 kennt das Release als menschlichen Tag-Schritt ohne CI-Bedingung). Dazu kommt das Release: #103 ist noch unveröffentlicht, und `CHANGELOG.md` „Unreleased“ fordert Konsumenten auf, das Environment `factory-poll` samt Secret einzurichten. Ohne Hinweis liefert das nächste Release diese Anleitung zusammen mit „factory-poll entfällt“ aus. Vorschlag: Banner um §2 (E67–E72) und §5.4 (D6) erweitern und unter „Unreleased“ einen Satz „Ablösung beschlossen (Factory-ADR-068 §2)“ ergänzen, oder festhalten, dass A vor dem nächsten Release gemergt wird.

## Nitpicks (optional)

- [ ] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:45-65] Weitere Verweise, die mit A veralten und in §2 fehlen: `docs/factory/kleinfunde.md:455-460` (zwei Kleinfunde zum Environment `factory-poll`), `docs/factory/OPERATING.md:641` (yq-Abnehmerliste nennt `factory-poll`), `docs/factory/guidelines/git-workflow.md:97` (ADR-013-Abschnitt, „für den Auto-Trigger (`factory::run`) erreichbar“).
- [ ] [docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:6-8] Der Banner legt den Check-Namen `factory-self-test` fest, den ADR-068 §5 offen lässt, und ist grammatisch schief („soll `factory-self-test` … als Required Check laufen“). Vorschlag: „Beim Konsumenten soll künftig nur eine Teilmenge der Suite als Required Check laufen (Check-Name offen, ADR-068 §5)“.
- [ ] [docs/factory/adr/068-…:7, 063-…:8] „Tabelle `factory-ci.yml`“: Eine eigene Tabelle gibt es nicht. Gemeint ist die Zeile `factory-ci.yml` (ADR-063:95) in der Mischdatei-Tabelle von D3.
- [ ] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:13-16] Der Kontext-Satz ist überladen (vier Klammern, Messstand doppelt). „~13 % bei heute 3628 Asserts“ mischt Zählweisen: 475 ist statisch gezählt (2894 statische Asserts laut #46 → 16,4 %), 3628 sind grüne Asserts eines Laufs. „50 % des Hauptteils“ übernimmt einen Begriff aus der Kostentabelle in #46, ohne ihn zu erklären; die Spec (Z. 8) sagt „Hälfte der lokalen Suite-Laufzeit“. Vorschlag: zwei Sätze, „bei heute 3628 Asserts“ streichen, „Hauptteil der Suite (Wanduhrzeit, macOS)“.
- [ ] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:13] Gemischte Anführungszeichen: `„Bash orchestriert Skills"` schließt mit ASCII-`"`, sonst überall `“`.
- [ ] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:37, 73-76] Post-Merge-Verify ist doppelt begründet: Nur diese Zeile der §1-Tabelle hat Fließtext in der Spalte „Entscheidung“, derselbe Inhalt steht in §4.
- [ ] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:28-38] Funktionsnamen: §1 nutzt Langformen („Stale-Verdict-Fingerprints“, „Telemetrie-CSV“, „Prozess-Metriken je Lauf“), §3, §6 und Spec Kurzformen. Vorschlag: Kurzname fett, Zusatz danach.
- [ ] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:47-65, 106-112] Aufzählungen uneinheitlich: in §2 nur die neuen Punkte mit fettem Einstieg; in „Offen für B“ wechselnde Groß-/Kleinschreibung am Punktanfang.
- [ ] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:124-125] Zwei gleichartige Fälle verschieden eingeordnet: nothra/tch-gastro-services#178 („nicht betroffen, T3 ordnet regulär ein“) und nothra/tch-gastro-services#323 („übertragen“) betreffen beide keine der acht Funktionen. Ein Halbsatz, dass für #323 zusätzlich schon entschieden ist, reicht.
- [ ] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:22-23, 32-33] Unklarer Bezug „Im Factory-Repo sind das 17 Pipeline-Läufe“; „in über 13 Tasks“ und „mehrfach“ statt einer Zahl.
- [ ] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:101] „Kein ‚Job, aber nicht required‘ (vgl. ADR-064, #26)“: Der Grundsatz stammt aus ADR-041 Option C (ADR-041:71), den ADR-064:118 zitiert. Besser „vgl. ADR-041 Option C, ADR-064“.
- [ ] [docs/factory/adr/064-konsumenten-vertrag-lock-als-ownership-quelle.md:154-157] Der neue Punkt steht vor ADR-063 statt nach Nummer; die Leerzeile danach macht die Liste in CommonMark „locker“.
- [ ] [docs/specs/spec-46-feature-inventur-zusatzfunktionen.md:68-70] AK6 („WHEN die Suiten laufen THEN … Herkunftsbegriffe nur qualifiziert“) verspricht einen Guard, den es für Herkunftsbegriffe nicht gibt; geprüft wurde von Hand. Sprachlich trennen: Index per Guard, Herkunftsbegriffe per Review.
- [ ] [tasks/task-46-feature-inventur-zusatzfunktionen.md:35] „Alle 11 ADR-Links“ ist veraltet. ADR-068 hat nach der Nacharbeit 14 verschiedene relative ADR-Links; alle zeigen auf vorhandene Dateien.
- [ ] [Spec, Task, tasks/review-46.md] Factory-ADRs stehen ohne Präfix `Factory-ADR-`, das `adr/README.md:28-29` in Projekt-Dateien (`docs/specs/**`, `tasks/**`) verlangt. Kein Guard prüft das, Präzedenzfälle sind uneinheitlich (Spec 55 hält sich daran, Spec 52 nicht).
- [ ] [Commit 37ebb5b] Der Betreff enthält einen Herkunftsbegriff (Kurzname des Ursprungs-Repos vor „-Issue 323“). Keine Datei betroffen; beim Squash die Commit-Liste aus der Message kürzen.

## Positives

- Die Nacharbeit aus dem ersten Durchgang ist sauber: Alle in §2 genannten Stellen existieren (`_cri_is_reserved_label` in `scripts/lib/create-issue.sh:57-62`, `#431 AK-F4` in `scripts/project/tests/run-tests.sh:379`, AK103.6/103.7, „Zweites Token“ in `OPERATING.md:238`, `run-pipeline.sh:205`, `install-yq.sh:15-16`).
- §5.4 benennt ehrlich, dass die Release-Bedingung heute nicht erzwungen ist (geprüft: weder `release.yml` noch `factory-release-check.sh` fragen einen Lauf ab), statt sie vorauszusetzen.
- AK1–AK7 sind inhaltlich erfüllt (AK3 bis auf das erste wichtige Finding). §6 deckt sich mit §1, die Messherkunft ist in Spec und ADR jetzt gleich, „Maintainer“ ist einheitlich.
- Der Banner in ADR-008 folgt dem Muster von ADR-038:6 und ist klar befristet. Der Statusanker aus ADR-012 bleibt gültig.
- Drift-Guards bleiben statisch grün (#426 AK-B1 mit `068`, B3, B4, B6); `ownership-check.sh` meldet vollständig und eindeutig. Herkunftsbegriffe stehen in allen hinzugefügten Zeilen nur qualifiziert.
- Kernprinzip, Phasengrenze und Scope sind gewahrt: `run-pipeline.sh` unverändert, nichts Außenwirksames ohne Freigabe.

## Empfehlung
NEEDS_REWORK
