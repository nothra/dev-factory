# Spec: `/pr-shepherd` scheitert nicht mehr am Turn-Limit, wenn der Endzustand erreicht ist (#171)

## Kontext

Im Pipeline-Lauf zu Task 113 (2027-01-01, `PR_SHEPHERD=true`) endete `/pr-shepherd` in allen drei Versuchen mit
`Reached max turns (8)`. Die Pipeline brach mit Exit 1 ab, obwohl der PR (#170) gemergt war. Ursachen:

1. **Limit zu knapp:** `factory.defaults.yml` → `skills.pr-shepherd.max_turns: 8` reicht für einen vollständigen Ablauf nicht.
2. **Retry ohne Endzustands-Prüfung:** `run_skill()` wertet bei `/pr-shepherd` nur den Exit-Code aus. Ein am Limit
   gescheiterter Versuch zählt als Fehler, auch wenn der PR gemergt oder Auto-Merge eingeschaltet ist. Die
   Endzustands-Verifikation am Pipeline-Ende (Factory-ADR-040) wird dann nicht mehr erreicht.
3. **Vergeudete Turns:** Der Agent probiert Befehle, die im unbeaufsichtigten Lauf nicht freigegeben sind, und wartet
   nach erreichtem Endzustand weiter auf die CI.

**Messung zum Bedarf** (lokale Session-Transkripte eines Rechners, 2026-11-22 bis 2027-01-01, Turns = Assistant-Nachrichten
mit eigener ID): Die 10 Sitzungen mit mehr als 8 Turns brauchten 13, 14, 15, 15, 15, 16, 17, 18, 21 und 25. Sie liefen ohne
das Limit von 8; nicht jede ist nachweislich bis zum Merge gelaufen. Alle übrigen Sitzungen endeten bei höchstens 8.

## Entscheidungen (mit dem Entwickler, 2027-01-01)

- **E1 – Turn-Limit 30:** deckt alle gemessenen Sitzungen mit Reserve; 20 hätten zwei der 10 gerissen.
- **E2 – Interrupt stoppt sofort:** Löst ein Versuch einen Interrupt aus und scheitert am Limit, startet kein weiterer
  Versuch. Der Blocker braucht einen Menschen, ein Retry löst ihn nicht.
- **E3 – Fortsetzen ohne neuen Pipeline-Lauf:** `run-pipeline.sh` kennt keinen Wiedereinstieg. Da `/pr-shepherd` der letzte
  Skill ist, genügt nach dem Beheben `/pr-shepherd <id>` in einer Session; die Ausgabe sagt das.
- **E4 – Abgelehnte Befehle nur per Skill-Hinweis:** keine Änderung an Freigaben.

## Scope

**Inbegriffen:**
- `scripts/run-pipeline.sh`: Auswertung eines gescheiterten `/pr-shepherd`-Versuchs und Hinweis zum Fortsetzen.
- `factory.defaults.yml`: `skills.pr-shepherd.max_turns` samt `@reason`; die Tests, die heute den Wert 8 festschreiben.
- `.claude/commands/pr-shepherd.md`: Regeln zu Befehlen und zum Beenden.
- Dokumentation, die das Retry-Verhalten oder das Fortsetzen nach einem Interrupt beschreibt (`OPERATING.md` Interrupt-Tabelle,
  Nachtrag in Factory-ADR-040).

**Nicht inbegriffen:**
- Retry-Verhalten anderer Skills (`/implement`, `/refactor`): #116.
- Wiedereinstieg in `run-pipeline.sh` an einer beliebigen Stelle.
- Änderungen an Permissions oder `settings`.
- Die Definition von „Endzustand erreicht" (`scripts/lib/verify-final-state.sh`) und die Prüfung am Pipeline-Ende.
- Telemetrie-Kosten von `/pr-shepherd` (bekannte Lücke, Factory-ADR-049).

## Akzeptanzkriterien

> „Endzustand erreicht" heißt überall: `verify_final_state` mit PR-Invarianten liefert Exit 0 (Arbeitsbaum sauber, und PR
> gemergt oder gepusht, nicht Draft und Auto-Merge eingeschaltet). „Gescheitert" heißt: `claude` endet mit Exit ≠ 0, gleich
> aus welchem Grund.

- [ ] **AK1 – Endzustand erreicht:** GIVEN ein gescheiterter `/pr-shepherd`-Versuch ohne Interrupt WHEN der Endzustand
  erreicht ist (PR gemergt oder Auto-Merge eingeschaltet) THEN startet kein weiterer Versuch, der Schritt zählt als Erfolg, die
  Ausgabe nennt den tolerierten Abbruch, und die Pipeline läuft bis zur Endzustands-Verifikation weiter.
- [ ] **AK2 – auch im letzten Versuch:** GIVEN die Versuche 1 und 2 sind ohne Endzustand gescheitert WHEN Versuch 3 scheitert und
  der Endzustand danach erreicht ist THEN zählt der Schritt als Erfolg.
- [ ] **AK3 – Endzustand nicht erreicht:** GIVEN ein gescheiterter Versuch ohne Interrupt WHEN der Endzustand nicht erreicht ist
  THEN bleibt das bisherige Verhalten (bis zu 3 Versuche mit Wartezeit, danach Exit 1), und die Ausgabe nennt je Versuch den
  Grund aus `verify_final_state`.
- [ ] **AK4 – Interrupt hat Vorrang:** GIVEN ein gescheiterter Versuch WHEN ein Interrupt signalisiert ist THEN stoppt die Pipeline
  sofort mit Exit ≠ 0 und Blocker-Eintrag in der Task-Datei, ohne weiteren Versuch und auch bei erreichtem Endzustand.
- [ ] **AK5 – Hinweis zum Fortsetzen:** GIVEN die Pipeline stoppt im Schritt `/pr-shepherd` durch einen Interrupt oder nach drei
  gescheiterten Versuchen WHEN die Abschlussmeldung erscheint THEN nennt sie `/pr-shepherd <task-id>` als nächsten Schritt nach dem
  Beheben und sagt, dass kein neuer Pipeline-Lauf nötig ist.
- [ ] **AK6 – andere Skills unverändert:** GIVEN ein gescheiterter Versuch eines anderen Skills WHEN der Endzustand zufällig
  erreicht wäre THEN ändert das nichts am bisherigen Retry-Verhalten dieses Skills.
- [ ] **AK7 – Turn-Limit 30:** GIVEN die Defaults ohne Override WHEN die Pipeline `/pr-shepherd` startet THEN gilt ein Limit von 30
  Turns, `MAX_TURNS` hat weiterhin Vorrang, und das `@reason` in `factory.defaults.yml` nennt die Messung.
- [ ] **AK8 – Skill-Regeln:** GIVEN der Skill-Text von `/pr-shepherd` WHEN ein Agent ihn im automatischen Lauf ausführt THEN steht dort
  ausdrücklich: (a) nur die dokumentierten Befehle nutzen und nicht beobachtend auf die CI warten, außer über
  `pr-check-wait.sh`; (b) einen abgelehnten Befehl nicht in Varianten wiederholen; (c) nach bestandenem `final-state-check.sh`
  berichten und beenden, nicht auf die CI von `main` warten.

## Fehlerszenarien

- **`gh` nicht erreichbar oder PR-Zustand unklar:** gilt als „nicht erreicht" (fail-closed) → AK3, nie ein stiller Erfolg.
- **PR gemergt, Arbeitsbaum aber nicht sauber:** gilt nach der bestehenden Definition als „nicht erreicht" → AK3; der genannte
  Grund macht die Ursache sichtbar.
- **Remote-Branch nach dem Merge gelöscht** (`deleteBranchOnMerge`): zählt als erreicht, weil `MERGED` vor der Push-Prüfung greift → AK1.
- **Exit 0 ohne erreichten Endzustand:** unverändert, das fängt die Endzustands-Verifikation am Pipeline-Ende.

## Hinweise für `/implement`

- Für `.claude/**` gilt auf diesem Rechner eine Deny-Regel auf `Edit`; AK8 läuft daher über den Patch-Workflow
  (`docs/factory/lessons/factory-workflow.md`).
- Kein ADR-Trigger: keine neue Technologie, kein neuer Vertrag. Die bestehende Prüfung aus Factory-ADR-040 wird an einer weiteren
  Stelle genutzt; ein Nachtrag dort genügt.

## Offene Fragen

Keine.
