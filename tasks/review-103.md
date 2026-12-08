# Review: Task 103

Grundlage: `git diff origin/main...HEAD` (9 Dateien, +616/−2), Spec `docs/specs/spec-103-factory-create-issue-token.md`,
Factory-ADR-063 Nachtrag 2026-12-08 (E67–E72). Verifikation: `bash scripts/checks/tests/factory-lock-103-tests.sh` → 46 grün / 0 rot.

## Kritische Findings (müssen behoben werden)

_(keine)_

## Wichtige Findings (sollten behoben werden)

_(keine)_

## Nitpicks (optional)

- [ ] [scripts/lib/create-issue.sh:401] Die F8-Meldung bei gesetztem Token nennt nur Token-Ursachen („abgelaufen, widerrufen
  oder Rechte zu knapp?"). Scheitert die Anlage aus einem anderen Grund (`gh` fehlt, Netz), führt sie auf eine falsche Spur.
  Vorschlag: die alten Ursachen mitnennen, z. B. „… gescheitert (Token abgelaufen/widerrufen/zu knappe Rechte, gh fehlt
  oder Repo nicht erreichbar)". Der FS103.1-Test (Variable genannt, Wert nicht) bliebe grün.
- [ ] [docs/factory/adr/063-factory-eigenes-repo-vendored-manifest.md:E68 / docs/factory/OPERATING.md §0.6 „Test-Lauf"]
  Die Wirkung der Branch-Regel ist unterschiedlich beschrieben. Laut ADR „erhält [der Lauf] das Secret dann nicht", laut
  OPERATING wird er „abgelehnt". GitHub lehnt den Job tatsächlich ab, weil er das Environment nicht betreten darf. Für eine
  einheitliche Beschreibung im ADR „wird abgelehnt (und erhält damit das Secret nicht)" schreiben.
- [ ] [.github/workflows/factory-poll.yml:58] Mit `environment:` legt jeder Poll-Lauf einen Deployment-Eintrag im
  Environment `factory-poll` an, nach Wiedereinschalten des `schedule` also sehr viele. Das ADR nennt diesen Effekt nur als
  Grund gegen `factory-update`. Ein Satz dazu in OPERATING §0.6 (oder, falls GitHub das unterstützt, Deployments für den Job
  abschalten) würde Überraschungen vermeiden.

## Positives

- **Minimaler, korrekter Seam:** Der Override steckt allein in der vorhandenen Befehlssubstitution um
  `create_issue_idempotent`. Die Aufrufer-Shell und `gh pr view` sehen ihn deshalb strukturell nie (E67). Für das set-e-feste
  `_cri_use_issue_token` (immer Rückgabe 0) war kein zusätzlicher Zustand nötig.
- **Kein Rückfall (E69):** Kein Rückfall auf den Login, sauber umgesetzt. Ohne Token bleibt die Meldung wortgleich (AK103.3).
- **Starke Tests:** Der gh-Stub protokolliert `GH_TOKEN` je Aufruf und unterscheidet dabei gesetzt und ungesetzt. Der
  Token-Wert entsteht zur Laufzeit. `FAKE_REJECT_TOKEN` lehnt nur genau das Token ab, ein Rückfall auf den Login würde also
  sichtbar. Beide E72-Mutanten haben eine Positivkontrolle. Abgedeckt sind auch alle drei Label-Stufen, der Gesetzt-Zustand
  der Aufrufer-Shell, der leere Secret-Wert und `set -euo pipefail` samt unveränderter Shell-Optionen.
- **Strukturtest AK103.6:** Er liest den kommentarfreien `jobs:`-Block. Fünf Mutanten haben je eine Positivkontrolle, eine
  Erwähnung nur im Kommentar bleibt grün, und eine nicht lesbare Datei lässt den Test fehlschlagen.
- **Doku-Test AK103.7:** Er ankert am eigenen Unterabschnitt. Dadurch erfüllen gleichlautende Fragmente aus dem Sync-Token-Teil
  die Prüfung nicht vorab.
- **Projektregeln eingehalten:** Die neue Testdatei ist über `scripts/checks/tests/**` im OWNERSHIP erfasst. Verweise auf das
  Ursprungs-Repo sind qualifiziert, und es gibt keine Herkunftsbegriffe in Skript, Test oder ADR. Der CHANGELOG-Eintrag nennt
  den Konsumenten-Folgeschritt (Environment anlegen, Secret umziehen).
- **Die ausgelieferte Suite bleibt konsumenten-neutral:** Die Fixture definiert `upstream.repo` selbst.

## Empfehlung

APPROVED
