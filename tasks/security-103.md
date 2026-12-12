# Security Review: Task 103

Geprüft: `git diff origin/main...HEAD` (Seam `scripts/lib/create-issue.sh`, `.github/workflows/factory-poll.yml`,
`docs/factory/OPERATING.md` §0.6, Tests `factory-lock-103-tests.sh`, Strukturtest in `run-tests.sh`).
Angriffsfläche: ein zweites GitHub-Token (Fine-grained, nur Factory-Repo, nur Issues: Read and write) in der Umgebung des
CI-Jobs `factory-poll` und im Seam `create_factory_issue`.

## Kritische Findings (Blocker)
- keine

## Wichtige Findings
- keine

## Hinweise
- [x] [Least Privilege / Token-Scope] Der Override von `GH_TOKEN` gilt nur innerhalb der Befehlssubstitution um
  `create_issue_idempotent` in `_cri_create_upstream`; `_cri_pr_url` (`gh pr view`) und die Aufrufer-Shell sehen ihn nie,
  der Eigenbetrieb liest die Variable nicht (E67). Das verhindert, dass ein Token mit Rechten im Factory-Repo für Aufrufe
  gegen das Konsumenten-Repo benutzt wird oder umgekehrt. Tests belegen das je Aufruf (gh-Stub protokolliert `GH_TOKEN`)
  samt Mutante ohne Override. Kein Handlungsbedarf.
- [x] [Fehlerbehandlung / Fail-closed] Kein Rückfall auf den Login bei abgelehntem Token (E69): ein abgelaufenes oder
  widerrufenes Token fällt am ersten Fund auf, statt still mit breiteren Rechten weiterzulaufen. Mutante „mit Rückfall"
  ist im Test rot. Kein Handlungsbedarf.
- [x] [Sensitive Data Exposure] Die neue Fehlermeldung nennt nur den Variablennamen, nie den Wert; FS103.2 prüft stdout,
  stderr, Task-Datei und Issue-Body mit dem Token-Wert zur Laufzeit. Kein `set -x`/`printenv` im Seam. In Actions maskiert
  GitHub das Secret zusätzlich in Logs. Kein Handlungsbedarf.
- [x] [Injection] Der Token-Wert geht ausschließlich als Wert einer Umgebungsvariablen (`export GH_TOKEN="$…"`,
  gequotet) an `gh` – keine Interpolation in Befehle, Titel, Body oder Labels. Die Inhaltsprüfung (Exit 3) bleibt vor jedem
  gh-Aufruf (AK103.5). Kein Handlungsbedarf.
- [x] [Secret-Ablage / Konfiguration] `factory-poll.yml` läuft nur per `workflow_dispatch` (Schreibrecht nötig) und liest
  das Secret aus dem eigenen Environment `factory-poll`; OPERATING §0.6 verlangt Branch-Regel `main`, verbietet ein
  gleichnamiges Repository-Secret (wäre in jedem `pull_request`-Workflow sichtbar) und das Mitbenutzen von
  `factory-update` (Sync-Token). Legt ein Konsument das Environment ohne Branch-Regel an, könnte ein Dispatch von einem
  beliebigen Branch das Token nutzen – das setzt aber bereits Schreibrecht im Konsumenten-Repo voraus und bleibt im
  Wirkradius „Issues im Factory-Repo". Akzeptiert, dokumentiert; kein eigener Task.
- [x] [Restrisiko Agent] Das Token steht für den ganzen Job in der Umgebung, also auch für den Pipeline-Agenten, der `gh`
  am Seam und an der Inhaltsprüfung vorbei aufrufen könnte. Wirkradius begrenzt auf *Issues: Read and write* im
  Factory-Repo; bewusst ohne Guard-Job entschieden (E70/E71) und in OPERATING §0.6 offen benannt. Kein neues Finding.
- [x] [Dependencies] Keine neuen Abhängigkeiten.

Out-of-Scope-Funde: keine (kein Issue, kein Kleinfund angelegt).

## Ergebnis
PASSED
