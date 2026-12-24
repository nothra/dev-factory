# Task 138: ausfuehrungsklassen-nachschaerfen

## Status
- [ ] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Die Ausführungsklassen aus Factory-ADR-071 nachschärfen (Issue #138): `/test` arbeitet nachweisbar unabhängig in einem
eigenen Sub-Agenten, `/implement` und `/bug-fix` laufen in der Session, der Review-Report nennt je Finding die
Perspektive. Spec: [`docs/specs/spec-138-ausfuehrungsklassen-nachschaerfen.md`](../docs/specs/spec-138-ausfuehrungsklassen-nachschaerfen.md)

## Akzeptanzkriterien
Kurzfassung; verbindlich ist der Wortlaut der Spec.

- [ ] AK1 – `/test` läuft in eigenem Sub-Agenten ohne Implementierungsverlauf und ohne Einschätzung der Session
- [ ] AK2 – Nachweis der Unabhängigkeit in der Task-Datei, Fehlen maschinell feststellbar
- [ ] AK3 – Ohne Sub-Agent arbeitet die Session weiter und vermerkt „nicht unabhängig" mit Grund
- [ ] AK4 – Rückfragen: Neustart mit Frage, Antwort und Stand; Stage 3 unverändert Interrupt
- [ ] AK5 – `implement.md` und `bug-fix.md`: Rolle in der Session, keine Delegation
- [ ] AK6 – `/implement` und `/bug-fix` in Stage 3: Interrupt-Regeln unverändert
- [ ] AK7 – Review-Report nennt je Finding die Perspektive(n), maschinell auswertbar
- [ ] AK8 – Finding-Zählung und Verdict von `run-pipeline.sh` bleiben unverändert
- [ ] AK9 – ADR, `FACTORY.md`, Skills und Personas nennen je Skill dieselbe Klasse; Dauerkontext unter der Grenze
- [ ] AK10 – ADR begründet gleiche Modelle und verweist auf das angelegte Folge-Issue zur Auswertung
- [ ] AK11 – Guard-Tests mit Mutationsbeleg; alte Delegations-Guards für `/implement` und `/bug-fix` ersetzt

## Technische Notizen
- Entscheidungen Entwickler (2026-12-24): `/test` mit Nachweis, aber ohne Abbruch; `/implement` und `/bug-fix` in der
  Session; vorerst keine unterschiedlichen Modelle; nur die Datengrundlage der Messung, Auswertung als Folge-Issue.
- Änderungen unter `.claude/**` laufen über den Patch-Workflow (`tasks/patch-138.diff`, vom Menschen angewendet).
- Architektur: [Factory-ADR-072](../docs/factory/adr/072-ausfuehrungsklasse-unabhaengig-fuer-test.md) (Proposed, beim
  Umsetzen auf `Accepted`). Klasse „unabhängig" mit `factory-test`, Nachweis `## Testunabhängigkeit`, Perspektive nach
  der Checkbox. Umsetzungsschritte und betroffene Guards: dort „Implementierungs-Hinweise".
- Folge-Issue zur Auswertung ist angelegt: #140 (AK10).

## Offene Fragen
Keine. Die drei Fragen aus der Spec beantwortet Factory-ADR-072.

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/138-ausfuehrungsklassen-nachschaerfen`
Erstellt: 2026-12-24 12:27
