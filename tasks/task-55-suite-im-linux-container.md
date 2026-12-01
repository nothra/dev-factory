# Task 55: suite-im-linux-container

## Status
- [x] In Bearbeitung
- [ ] Review bestanden
- [ ] Tests vollständig
- [ ] Security-Review bestanden
- [ ] Refactoring abgeschlossen
- [ ] Codify ausgeführt
- [ ] Fertig / PR erstellt

## Beschreibung
Volle Suite und Projekt-Suite laufen lokal in einem Linux-Container (Docker/colima), damit `git push` lokal
unter 3 min bleibt. Lokal ~48 min wegen der Defender-Prüfung jedes Prozessstarts, im Container ~97 s gemessen.
Spec: [`docs/specs/spec-55-suite-im-linux-container.md`](../docs/specs/spec-55-suite-im-linux-container.md);
Grundlage sind die Kommentare in #55 vom 2026-12-01 (Messung, Festlegung Variante B, Messung Variante B).

Entscheidungen `/requirements`: coverage auch über den Container (E1), Locale-Fix in dieser Task (E2),
macOS-CI-Job nur Hinweis und nur bei Shell-Änderungen (E3), Messung mit vorhandenem Image (E4).

## Akzeptanzkriterien
<!-- Volltext GIVEN/WHEN/THEN in der Spec -->
- [ ] A · Container-Lauf: AK-A1 Push < 3 min (Median 3 Läufe, Messung im Task-Abschluss)
- [ ] A · AK-A2/A3 beide Suiten im Container, auch für `commands.coverage`
- [ ] A · AK-A4/A5/A6 Arbeitsstand als Kopie, Hooks im Container
- [ ] A · AK-A7/A8 Exit-Code durchgereicht, Startfehler nie grün
- [ ] A · AK-A9 Skip-Regel #51 bleibt; AK-A10 gleiche Tests; AK-A11 kein verschachtelter Container
- [ ] B · Image: Digest-Pin, yq nur aus install-yq.sh, Wiederverwendung/Neubau, unprivilegiert, de_DE-Locale (AK-B1–B6)
- [ ] C · Rückfall ohne Docker (Skip + Warnung, Exit 0), keine Frage beim Push, Override FACTORY_FORCE_FULL_SUITE=1 (AK-C1–C3)
- [ ] D · Docker-Prüfung beim Start über preflight.d, Startangebot via /dev/tty, nie blockierend, Stub-Tests (AK-D1–D10)
- [ ] E · Locale-Erkennung beide Schreibweisen (AK-E1/E2)
- [ ] F · Erweiterungspunkt preflight.d in start-work.sh/run-pipeline.sh, nur warnend, Tests ausgeliefert (AK-F1–F7)
- [ ] G · yq-Pin linux/arm64 in install-yq.sh, fail-closed, Tests (AK-G1–G4)
- [ ] H · CI-Job macos-latest, nur bei Shell-Änderungen, kein Required Check, nur dieses Repo (AK-H1–H4)
- [ ] I · ADR/Nachtrag, OWNERSHIP-Zeilen, Bedienhinweis, keine Herkunftsbegriffe (AK-I1–I4)
- [ ] Fehlerszenarien der Spec abgedeckt

## Technische Notizen
<!-- Von /architecture befüllt oder eigene Notizen -->

## Offene Fragen
Für `/architecture`: siehe Spec → „Offene Fragen".

## Review-Findings
<!-- Wird durch /review befüllt -->

## Codify-Notizen
<!-- Wird durch /codify befüllt – Learnings dieser Task -->

---
Branch: `feature/55-suite-im-linux-container`
Erstellt: 2026-12-01 21:38
