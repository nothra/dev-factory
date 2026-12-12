# Review: Task 46

> Dritter Durchgang (Iteration 3 von max. 3, **Circuit Breaker erreicht**), drei Runden (Logik · Code-Qualität ·
> Architektur), 2026-12-12. Geprüft: Diff `origin/main...HEAD` nach der Nacharbeit (9076405). Durchgang 1 und 2 stehen
> in der Git-Historie dieser Datei (Commits 9c3e818, 50fd829). Die 4 wichtigen Findings aus Durchgang 2 sind tatsächlich
> umgesetzt. Bewusst abgelehnte Punkte aus Durchgang 2 werden nicht wiederholt.

## Kritische Findings (müssen behoben werden)

_keine_

## Wichtige Findings (sollten behoben werden)

- [x] [docs/factory/adr/068-feature-inventur-pipeline-zusatzfunktionen.md:5-9, :45-74, Konsequenzen] Folge-Task A macht
  zwei **Entscheidungen** anderer ADRs gegenstandslos, die ADR-068 nicht nennt: ADR-013 Entscheidung 4
  (`docs/factory/adr/013-task-issue-invariant.md:46-48`, Issue → Task über `factory-poll.sh`) und ADR-045
  Entscheidung 8 (`docs/factory/adr/045-prozess-messung-je-pipeline-lauf.md:76`, Rechte von `factory-poll.yml`).
  Für ADR-063 E67–E72 ist derselbe Fall per Status-Satz und Banner abgebildet, für 013/045 nicht – das Muster ist
  uneinheitlich, AK3 („alles“) nicht ganz erfüllt. Dazu fehlt die Konsequenz für einen behaltenen Teil: ADR-045:172
  nennt factory-poll als einzigen CI-Ort der Prozess-Messung; nach A misst die Pipeline nur noch lokal (§1 behält die
  Prozess-Metriken). Vorschlag (Logik- und Architektur-Runde übereinstimmend):
  1. ADR-013 E4 und ADR-045 E8 im Status-Satz und in §2 ausdrücklich nennen; Banner in 013/045 nach ADR-008-Muster
     jetzt oder als ausdrücklicher Punkt von A.
  2. In „Konsequenzen“ ein Satz: Prozess-Metriken laufen nach A nur noch lokal.
  3. Statt die Liste in §2 ein viertes Mal zu verlängern, eine Regel: „A arbeitet alle Treffer von
     `git grep -e factory-poll -e 'factory::'` außerhalb der Historie (ältere Nachträge, Lessons, `tasks/`) ab; die
     Liste oben ist nicht abschließend.“ Die Regel deckt die übrigen Fundstellen ab, die heute fehlen, u. a.
     `scripts/checks/tests/run-tests.sh` (#314 AK12/AK15, #258-Schleife, #431 AK-F4 in der ausgelieferten Suite;
     38 Treffer `factory-poll`), `OPERATING.md` §1.3/§3/§4.4, ADR-012, ADR-018, ADR-029:212, ADR-065:37,
     `kleinfunde.md:361`.

## Nitpicks (optional)

- [ ] [docs/factory/adr/068-…:6-9, 063-…:6] Der Status-Satz verbindet E67–E72 grammatisch mit der Konsumenten-Teilmenge,
  und „ergänzt“ passt nur zu §5. Vorschlag: „Ergänzt ADR-063 D3/D6 und ADR-064 D6 (§5); löst ADR-063 Nachtrag
  E67–E72 mit Folge-Task A ab (§2).“
- [ ] [docs/factory/adr/068-…:47, 114, 139; 064-…:158-160; CHANGELOG.md:21] „Folge-Task“ und „Umsetzungs-Task“ für
  dieselbe Sache; einheitlich „Folge-Task B“. In ADR-064 die Abgrenzung bedingt formulieren wie in §5.3 („klärt B,
  falls …“).
- [ ] [docs/factory/adr/068-…:70-72] Der Release-Hinweis ist bedingt formuliert, obwohl `CHANGELOG.md` „Unreleased“ ihn
  in diesem PR schon trägt; präziser „steht seit #46 in ‚Unreleased‘, A streicht …“. In `CHANGELOG.md:21` ist der
  Bezug von „wartet darauf“ unklar.
- [ ] [docs/factory/adr/068-…:58] „je nach Entscheidung zum Token (Punkt davor)“ verweist über die Listenposition;
  besser „zu `FACTORY_CREATE_ISSUE_TOKEN`“.
- [ ] [docs/factory/adr/068-…:99-104] §5 Punkt 3 trägt Dateiaufteilung und „Verhältnis zu ADR-064 D6“ samt offener
  Frage; die Abgrenzung wäre ein eigener Punkt. Verweisstil „(B, unten)“ vs. „(offen für B)“.
- [ ] [docs/factory/adr/068-…:74] Der Statuswechsel von ADR-008 auf „Superseded“ nennt die Index-Zeile
  `docs/factory/adr/README.md` nicht; Guard #426 AK-B4 prüft die Status-Spalte nicht. Als Punkt von A ergänzen (erster
  `Superseded`-Status im Repo).
- [ ] [docs/factory/adr/068-…, Gliederung] Kein Abschnitt „Begründung“ wie im Template und in ADR-064–067; inhaltlich
  tragen §1 und die Alternativen ihn.

## Positives

- Alle 4 wichtigen Findings aus Durchgang 2 sind belegt umgesetzt: Skill-Texte und Haupttest „13. Security-Guard“ in
  §2 existieren (`.claude/commands/review.md:99`, `codify.md:94`, `security-review.md:101`, `run-tests.sh:949-957`);
  §5.6 ist als Soll formuliert, Doku- und ADR-029-Nachtrag stehen unter „Offen für B“; Banner in ADR-063 nennt §2 und
  §5; `CHANGELOG.md` „Unreleased“ trägt den Ablösungshinweis.
- Die in Durchgang 2 gelisteten, umgesetzten Nitpicks sind sauber (Anführungszeichen, Kontext-Satz mit statischer
  Zählweise, Banner-Wortlaut, ADR-041 Option C, Listenreihenfolge in ADR-064, #323-Halbsatz).
- Guard-Änderung minimal und korrekt: nur `068` in `FACTORY_ADR_NUMS_426`; die Projekt-Suite leitet die Liste dynamisch ab.
- Supersede-Mechanik zu ADR-008 sauber zeitversetzt (Status und Index bleiben „Accepted“, Banner nach ADR-038:6).
  ADR-063 mit Banner, ADR-064 nur mit Bezugseintrag – begründete Asymmetrie.
- Alle 15 relativen ADR-Links gültig; `ownership-check.sh` vollständig und eindeutig; Ursprungs-Referenzen durchweg
  qualifiziert. Kernprinzip, Phasengrenze und Scope gewahrt (`run-pipeline.sh` unverändert, nichts Außenwirksames).
- ADR-068 ist trotz drei Nacharbeitsrunden lesbar; §1, §3, §4, §6, §7 flüssig. Die Grep-Regel würde §2 entlasten.

## Circuit Breaker

Dritter Review-Durchgang auf denselben Code: keine weitere Implement↔Review-Iteration. **Eskalation an den
Maintainer.** Der offene Punkt ist kein Konflikt, sondern eine Lücke in der Abdeckung, die mit jeder Runde neue
Fundstellen zeigte (Durchgang 1: Token/Denylist, 2: Skill-Texte/Haupttest, 3: ADR-013/045). Zu entscheiden:

1. Gezielter Text-Fix nach Vorschlag 1–3 oben, ohne vierten Review-Durchgang (Sichtprüfung des Fix-Diffs), dann
   APPROVED – **empfohlen**; die Grep-Regel beendet das Nachlisten.
2. Oder Annahme wie ist und Übergabe der Lücke an Folge-Task A.

## Maintainer-Entscheidung nach dem Circuit Breaker

Der Maintainer hat am 2026-12-12 Option 1 gewählt: gezielter Text-Fix nach Vorschlag 1–3, ohne vierten
Review-Durchgang. Umgesetzt und per Sichtprüfung des Fix-Diffs abgenommen:

1. ADR-068 nennt ADR-013 Entscheidung 4 und ADR-045 Entscheidung 8 im Status-Satz und in §2; ADR-013 und ADR-045
   tragen einen Hinweis nach dem Muster von ADR-008.
2. „Konsequenzen“: Die Prozess-Metriken laufen nach A nur noch lokal.
3. §2 schließt mit der Grep-Regel; die Aufzählung ist ausdrücklich nicht abschließend.

Damit ist das letzte wichtige Finding behoben; kritische Findings gab es in keinem Durchgang.

## Empfehlung
APPROVED
