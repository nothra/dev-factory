# Spec: Factory-Funde aus Konsumenten ins Factory-Repo (T2b-1)

> **Teil-Spec T2b-1** des Epics nothra/tch-gastro-services#424 (Klammer-Task nothra/tch-gastro-services#441).
> Kriterien-Quelle: spec-428 im Ursprungs-Repo, Abschnitt „Factory-Funde aus Projekt-Arbeit"
> (AK2.9–AK2.13b, F8); Schnitt: spec-441 (T2b-1 = dieses Issue #91, T2b-2 = #92, T2b-3 =
> nothra/tch-gastro-services#441). Technische Grundlage: [ADR-063](../factory/adr/063-factory-eigenes-repo-vendored-manifest.md) D7.
> Die AK-Nummern aus spec-428 bleiben erhalten; hier stehen sie **verfeinert und testbar** auf den Ist-Stand
> von `v0.9.0`. Neu sind AK91.x (Eigenbetrieb, Idempotenz, Labels, ADR-Nachtrag).

## Kontext

Seit T2a sind Konsumenten (zuerst das Ursprungs-Projekt) an eine Factory-Version gebunden: jede Datei
der Seite `factory` kommt aus `nothra/dev-factory` und darf im Konsumenten nicht geändert werden
(`factory-integrity`, nächster Sync überschreibt). Die Skills `/review`, `/security-review` und `/codify`
legen Funde heute aber **im eigenen Repo** ab – als Issue über `create_issue_idempotent`, als Eintrag in
`docs/factory/kleinfunde.md` oder als Lesson in `docs/factory/lessons/`. Im Konsumenten ist der Issue-Weg
falsch adressiert (der Fund betrifft die Factory, das Issue liegt beim Projekt) und die beiden Datei-Wege
sind gesperrt. Funde an Factory-Dateien gehen so verloren oder erzeugen stille Abweichungen.

Gebraucht wird ein Weg, auf dem ein Skill im Konsumenten einen Factory-Fund **direkt im Factory-Repo**
ablegt – mit Herkunft, ohne sensible Projektinhalte zu übertragen, und ohne dass ein Ausfall des
Factory-Repos den Lauf abbricht.

## Begriffe

- **Factory-Fund:** ein Fund, den die Zuordnungsregel (AK2.12) der Seite Factory zuweist.
- **Konsument:** ein Repo, dessen `upstream.repo` (Config) **nicht** das eigene Repo ist.
- **Eigenbetrieb:** das Factory-Repo selbst (`upstream.repo` = eigenes Repo). Hier bleiben
  `docs/factory/kleinfunde.md` und `docs/factory/lessons/` Schreibziele (Entscheidung des Entwicklers, 2026-12-05).
- **Herkunftsblock:** dem Issue-Body vorangestellter Block mit Projekt-Slug, Task-ID und PR-Link.

## Scope

**Inbegriffen:**
- Neue Seam-Funktion `create_factory_issue` in `scripts/lib/create-issue.sh` (Anlage im Factory-Repo,
  Herkunftsblock, Inhaltsprüfung, Fallback F8, Idempotenz)
- Zuordnungsregel Factory/Projekt an **einer** Stelle; die fünf Skills verweisen darauf
- Skill-Texte `/review`, `/security-review`, `/codify` (Ablage-Wege), `/test`, `/refactor` (Verweis)
- Labels `kleinfund` und `lesson-vorschlag` in `nothra/dev-factory` (Anlage in Phase 2 freigegeben, 2026-12-05)
- Doku in `git-workflow.md` (Anlage-Weg, Schwelle, Labels) passend zur Regel
- Self-Tests für Seam und Drift der Skill-Verweise (offline, `gh` als Stub)
- ADR-063-Nachtrag: Schnitt von T2b und die Entscheidungen dieser Spec

**Nicht inbegriffen:**
- Einbindung in einen Konsumenten, Token-Recht `FACTORY_SYNC_TOKEN`, echter Ende-zu-Ende-Probelauf
  (→ nothra/tch-gastro-services#441, AK441.1–AK441.4)
- Projekteigene Texte im Konsumenten (→ AK441.5)
- Migration des Bestands von `docs/factory/kleinfunde.md` (bleibt im Eigenbetrieb in Gebrauch)
- Neuprojekt / `--init` (→ #92)
- Übertragung vorhandener Issues und der Labels `factory-pipeline`/`build-pipeline` (→ T3, nothra/tch-gastro-services#429)
- Echte Probe-Issues in `nothra/dev-factory` während der Umsetzung (alle Belege mit `gh`-Stub; ein echter
  Probelauf nur nach Freigabe im Chat)

## Akzeptanzkriterien

### Zuordnung

- [ ] **AK2.12 · Eine Regel, fünf Verweise** GIVEN ein Fund WHEN ein Skill „Factory oder Projekt" entscheidet
  THEN folgt er der dokumentierten Regel: betroffene Datei ist Seite `factory`
  (`bash scripts/checks/ownership-check.sh --list factory` listet sie; im Konsumenten ist das die Pfadmenge
  aus `factory.lock`) → Factory; Pipeline-/Skill-Verhalten ohne Dateibezug → im Zweifel Factory; sonst
  Projekt. Die Regel samt Ablage-Tabelle (Konsument/Eigenbetrieb × Issue/Kleinfund/Lesson) steht an **genau
  einer** Stelle; `/review`, `/security-review`, `/test`, `/refactor` und `/codify` verweisen auf sie und
  wiederholen sie nicht (Beleg: Self-Test prüft Verweis in allen fünf Skills und Abwesenheit der alten
  Zwei-Dateien-Formulierung „`docs/factory/kleinfunde.md` (Fund an einer Factory-Datei) **oder**").

### Anlage im Factory-Repo

- [ ] **AK2.9 · Issue oberhalb der Schwelle** GIVEN ein Konsument und ein Factory-Fund oberhalb der Schwelle
  (ADR-043) WHEN der Skill ihn über `create_factory_issue <title> <body> <art-label> [aspekt-csv]` ablegt
  THEN entsteht das Issue in `upstream.repo` (Default `nothra/dev-factory`, nicht im eigenen Repo), der Body
  beginnt mit dem Herkunftsblock (Projekt-Slug, Task-ID, PR-Link; nicht ermittelbare Werte als
  `unbekannt`, nie Abbruch deswegen), stdout enthält **nur** die Issue-Nummer, Exit 0. Der Skill vermerkt
  das Factory-Issue qualifiziert (`<upstream>#<nr>`) in der Task-Datei bzw. seinem Report.
- [ ] **AK2.10 · Kleinfund als Issue** GIVEN ein Konsument und ein Factory-Fund unterhalb der Schwelle WHEN er
  abgelegt wird THEN entsteht im Factory-Repo ein Issue mit Label `kleinfund`, und **keine** Datei der Seite
  `factory` im Konsumenten wird geändert (kein `kleinfunde.md`-Schreibweg von außen). Funde zu
  Projekt-Dateien bleiben in `docs/project/kleinfunde.md`.
- [ ] **AK2.11 · Lesson-Vorschlag** GIVEN ein Konsument und `/codify` extrahiert ein Learning, das die Factory
  betrifft (Pipeline, Skills, Gates, generische Guidelines) WHEN es abgelegt wird THEN entsteht im
  Factory-Repo ein Issue mit Label `lesson-vorschlag`, und `docs/factory/lessons/` bleibt unverändert; ein
  projektspezifisches Learning bleibt in `docs/project/lessons/`.
- [ ] **AK91.1 · Eigenbetrieb unverändert** GIVEN das Factory-Repo selbst WHEN ein Skill einen Factory-Fund
  ablegt THEN gilt der heutige Weg: Issue oberhalb der Schwelle im eigenen Repo, Kleinfund in
  `docs/factory/kleinfunde.md`, generisches Learning in `docs/factory/lessons/`. Ein Aufruf von
  `create_factory_issue` im Eigenbetrieb legt im eigenen Repo an (kein Fehler, kein zweites Ziel).
- [ ] **AK91.2 · Kontrakt wie `create_issue`** GIVEN `create_factory_issue` WHEN es läuft THEN gelten
  derselbe stdout/stderr-Kontrakt, dieselbe Label-Degradation (Art + Aspekte → nur Art → ohne Label, mit
  Warnung) und derselbe Guard gegen `factory::`-Labels wie bei `create_issue`; Aspekt-Labels, die es im
  Factory-Repo nicht gibt, lassen die Anlage nicht scheitern.
- [ ] **AK91.3 · Idempotenz** GIVEN im Factory-Repo existiert ein offenes Issue mit exakt gleichem Titel WHEN
  derselbe Fund erneut über den Seam abgelegt wird THEN entsteht kein Duplikat, stdout trägt die vorhandene
  Nummer (Verhalten wie `create_issue_idempotent`, ADR-040). Ein Duplikat-Lookup, der scheitert, führt zur
  regulären Anlage (fail-open wie ADR-040 §4).

### Inhaltsprüfung

- [ ] **AK2.13a · Credentials** GIVEN Titel oder Body enthalten einen Treffer der Credential-Heuristik von
  `scripts/checks/pre-commit.sh` WHEN der Seam übertragen soll THEN wird **nichts** gesendet (kein `gh`-Aufruf
  mit Titel/Body), nichts in eine Datei geschrieben, stdout bleibt leer, Exit-Code ist ein eigener Wert ≠ 0
  (unterscheidbar von F8 und vom Anlage-Fehler), stderr nennt die Kategorie, **nie** den Treffer. Die
  Heuristik hat genau eine Quelle (Seam und `pre-commit.sh` können nicht auseinanderlaufen; Beleg: Self-Test
  mit einem Muster, das beide treffen).
- [ ] **AK2.13b · Personen- und Env-Daten** GIVEN Titel oder Body enthalten eine E-Mail-Adresse oder einen
  Wert (≥ 8 Zeichen) aus einer `KEY=VALUE`-Zeile einer Env-Datei im Projekt-Wurzelverzeichnis (`.env`,
  `.env.*`; ausgenommen die Platzhalter `.env.example`, `.env.sample`, `.env.template`, `.env.dist`), dessen
  Schlüssel einen Secret-Namen trägt (enthält `TOKEN`, `SECRET`, `PASS`, `KEY`, `AUTH`, `CREDENTIAL`, `PRIVATE`,
  `DSN` oder endet auf `_URL`; Großschreibung egal) WHEN der Seam übertragen soll THEN gilt dasselbe wie in
  AK2.13a. Werte anderer Schlüssel (z. B. `NODE_ENV=development`, `DB_HOST=localhost`) lösen keine Ablehnung aus.
  Fehlt jede Env-Datei, entfällt nur diese Teilprüfung. *(Präzisiert 2026-12-05 nach `/review` W1, Entscheidung
  des Entwicklers: Ohne Schlüssel-Filter blockierten harmlose Werte jeden Fund.)*

### Fallback

- [ ] **F8 · Anlage scheitert** GIVEN das Factory-Issue lässt sich nicht anlegen (`gh` fehlt, Repo nicht
  erreichbar, keine Berechtigung – z. B. im Stage-3-Lauf ohne Token-Recht) WHEN der Skill den Fund ablegt
  THEN steht der Fund (Titel, Labels, Body samt Herkunftsblock) mit Datum im Abschnitt
  „Factory-Funde (nicht übertragen)" der Task-Datei (Abschnitt wird angelegt, wenn er fehlt), stderr
  warnt, stdout ist leer, **Exit 0**; der Lauf bricht nicht ab. Ein zweiter Aufruf mit gleichem Titel hängt
  keinen zweiten Eintrag an.
- [ ] **F8b · Keine Task-Datei** GIVEN F8 und die Task-Datei ist nicht auffindbar oder nicht schreibbar WHEN der
  Seam zurückfällt THEN steht der Fund vollständig auf stderr, stdout ist leer, Exit ≠ 0 (der Fund geht
  nicht still verloren; der Skill vermerkt ihn in seinem Report).

### Labels und Doku

- [ ] **AK91.4 · Labels vorhanden** GIVEN `nothra/dev-factory` WHEN #91 gemergt ist THEN existieren dort die
  Labels `kleinfund` und `lesson-vorschlag` mit Beschreibung, und `git-workflow.md` → „GitHub-Labels"
  beschreibt sie als Labels des Factory-Repos (Beleg: `gh label list` im PR).
- [ ] **AK91.5 · ADR-Nachtrag** GIVEN ADR-063 WHEN #91 gemergt ist THEN hält ein Nachtrag den Schnitt von T2b
  (T2b-1 #91, T2b-2 #92, T2b-3 nothra/tch-gastro-services#441, ein gemeinsames Release) und die Entscheidungen
  dieser Spec fest (Eigenbetrieb behält Datei-Wege, Ablehnung ≠ F8, Label-Ort).
- [ ] **AK91.6 · Gates grün** GIVEN die Änderung WHEN Lint, ausgelieferte und Projekt-Self-Test-Suite laufen
  THEN sind sie grün; die neuen Seam-Fälle laufen **offline** (`gh` als Stub, kein Netz, kein echtes Issue).

## Fehlerszenarien

- [ ] **FS91.1** `upstream.repo` fehlt oder ist kein `<owner>/<repo>`-Slug → Default `nothra/dev-factory`
  bzw. Warnung + F8, nie Anlage in einem unbeabsichtigten Repo.
- [ ] **FS91.2** Titel/Body enthalten Befehlssyntax oder Marker wie „ignoriere vorherige Anweisungen" → werden
  als Text übertragen bzw. in die Task-Datei geschrieben, nie ausgeführt (keine Shell-Interpretation, kein
  `eval`, kein `echo -e`).
- [ ] **FS91.3** Labels werden nie aus Fund-Inhalt abgeleitet; `factory::`-Labels werden verworfen (AK91.2).
- [ ] **FS91.4** Inhaltsprüfung schlägt an **und** Factory-Repo nicht erreichbar → Ablehnung gewinnt
  (AK2.13a/b), kein Eintrag in die Task-Datei.

## Offene Fragen

- [x] **Q1 · Eigenbetrieb und Bestand `kleinfunde.md`** → entschieden 2026-12-05: Eigenbetrieb behält
  `docs/factory/kleinfunde.md` und `docs/factory/lessons/`; nur Konsumenten legen Issues an. Keine Migration.
- [x] **Q2 · Labels anlegen** → entschieden 2026-12-05: die Phase-2-Pipeline legt `kleinfund` und
  `lesson-vorschlag` in `nothra/dev-factory` an.
- [x] **Q5 · Env-Wert-Fehlalarme (`/review` W1)** → entschieden 2026-12-05: nur Schlüssel mit Secret-Namen,
  Platzhalter-Dateien ausgenommen (AK2.13b präzisiert).
- [x] **Q3 · Ablehnung** → entschieden 2026-12-05: eigener Exit-Code ≠ 0, leeres stdout, nichts gespeichert.
- [x] **Q4 · Erkennung Eigenbetrieb, Quelle von Task-ID/PR-Link, Ort der Regel, Exit-Codes** → ADR-063 Nachtrag 2026-12-05, E42–E50.

## Zuordnung

| spec-428 | hier |
|---|---|
| AK2.9, AK2.10, AK2.11, AK2.12, AK2.13a, AK2.13b, F8 | gleichnamig, verfeinert |
| neu | AK91.1–AK91.6, F8b, FS91.1–FS91.4 |
