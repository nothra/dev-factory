# Glossar der Factory

> **Zweck:** Die Begriffe der Factory, je mit einer Bedeutung. Wo zwei Bedeutungen bleiben, sind beide benannt.
> Den Ablauf selbst beschreibt [`OPERATING.md`](OPERATING.md#die-zwei-phasen-der-factory).
>
> ADRs, Lessons, Changelog, ältere Specs und Task-Dateien sind historisch. Sie können frühere Bezeichnungen enthalten;
> die Zuordnung steht unter [Stage](#stage).

## Wie die Begriffe zusammenhängen

- Eine **Task** durchläuft zwei **Phasen**: Anforderung schärfen und Umsetzung.
- In jeder Phase laufen **Skills**. Die **Pipeline** ist die feste Folge der Skills in Phase 2; jeder Skill ist dort ein
  **Schritt**.
- Ein Skill legt fest, welche **Rolle** arbeitet. Die **Persona** beschreibt, wie sich diese Rolle verhält.
- Ausgeführt wird die Rolle vom **Agenten** der Session oder von einem **Sub-Agenten**, den er startet.
- Zwischen den Schritten entscheiden **Gates**, ob es weitergeht.

Beispiel: In Phase 2 ist `/review` Schritt 2 der Pipeline. Der Skill startet für die Rolle Review drei Sub-Agenten, je einen
pro Perspektive. Alle drei folgen der Persona `agents/review-agent.md`.

**Phase und Betriebsart sind zwei verschiedene Dinge.** Die Phase sagt, woran gearbeitet wird. Die Betriebsart sagt, wer die
Schritte der Phase 2 startet:

| Betriebsart | Wer startet die Schritte? | Offene Frage | `FACTORY_RUN_MODE` |
|---|---|---|---|
| **automatisch** | `scripts/run-pipeline.sh` | Interrupt, der Lauf hält an | `AUTOMATIC`, vom Skript gesetzt |
| **manuell** | der Mensch, Skill für Skill | der Agent fragt nach | nicht gesetzt oder `MANUAL` |

Phase 1 hat keine Betriebsart: Sie ist immer interaktiv.

## Ablauf

### Phase

Einer der zwei Abschnitte, die jede Task durchläuft: **Phase 1 · Anforderung schärfen** und **Phase 2 · Umsetzung**. Beim
Bug-Fix-Weg ersetzt `/bug-fix` die Spec aus Phase 1. Weitere Phasen gibt es nicht; die Abschnitte der Pipeline heißen
Schritt.

### Pipeline

Die feste Folge der Schritte in Phase 2, von `/implement` bis `/codify`, wahlweise mit `/pr-shepherd`.
`scripts/run-pipeline.sh` führt sie automatisch aus, der Skill `/pipeline` startet dieses Skript aus einer Session. Die
CI/CD-Pipeline eines Projekts ist etwas anderes und heißt in der Doku „CI".

### Schritt

Zwei Bedeutungen:

1. **Schritt der Pipeline:** ein Skill-Aufruf in Phase 2, gezählt von 1 (`/implement`) bis 7 (`/pr-shepherd`). Die
   Nacharbeit nach einem Review ist Schritt 2b. „Schritt 6" ohne Zusatz meint diese Zählung.
2. **Schritt innerhalb eines Skills oder einer Anleitung:** ein nummerierter Arbeitsschritt dort. Außerhalb des Skills
   nennt die Doku den Skill dazu, zum Beispiel „`/pr-shepherd`, Schritt 6".

### Lauf

Zwei Bedeutungen:

1. **Pipeline-Lauf:** eine Ausführung von `scripts/run-pipeline.sh` für eine Task, vom Start bis zum Ende oder Abbruch. Ein
   neuer Lauf beginnt wieder bei Schritt 1.
2. **Lauf eines CI-Workflows oder Tests:** eine Ausführung davon. Der Text nennt dann den Workflow oder die Suite.

### Task

Eine Aufgabe mit eigenem GitHub-Issue, eigener Datei `tasks/task-<id>-<kurzbeschreibung>.md`, eigenem Branch und Worktree.
Die Task-ID ist die Issue-Nummer.

### Stage

Eine Umgebung, die eine Änderung bis zur Produktion durchläuft, zum Beispiel DEV, INT und Produktion. Welche Umgebungen es
gibt, legt das Projekt fest.

**Abgrenzung:** GitLab CI und Jenkins nennen auch einen Abschnitt einer CI/CD-Pipeline „Stage". Diese Bedeutung nutzt die
Factory nicht.

**Frühere Bezeichnungen:** In historischen Texten meint „Stage" die Betriebsart.

| Früher | Heute |
|---|---|
| Stage 2 | manuell |
| Stage 3 | automatisch |
| `FACTORY_STAGE=3` | `FACTORY_RUN_MODE=AUTOMATIC` |

Der alte Variablenname wird nicht mehr ausgewertet (Nachtrag in
[Factory-ADR-004](adr/004-stage3-interrupt-mechanism.md)).

## Wer arbeitet

### Skill

Eine Arbeitsanweisung für einen Agenten, aufgerufen mit `/<name>`, zum Beispiel `/implement`. Die Skills der Factory liegen
als Dateien in `.claude/commands/`.

### Command

Die technische Form eines Skills: die Datei in `.claude/commands/` und ihr Aufruf als Slash-Command. Die Doku sagt „Skill"
und nutzt „Command" nur für Datei, Ordner oder Aufruf. Die Shell-Befehle eines Projekts unter `commands.*` in
`factory.config.yml` heißen „Kommando".

### Agent

Das KI-Modell, das eine Anweisung ausführt. Ohne Zusatz ist der Agent der Session gemeint, also der, mit dem der Mensch
spricht oder den die Pipeline startet. Die Dateien in `docs/factory/agents/` sind Personas, keine Agenten.

### Sub-Agent

Ein Agent, den der Agent der Session für eine Teilaufgabe startet. Er arbeitet in eigenem Kontext und gibt sein Ergebnis
zurück. Eigene Definitionen liegen in `.claude/agents/`.

### Rolle

Die Aufgabe, die ein Agent in einem Skill übernimmt, mit festgelegten Schreibrechten: Requirements, Architektur,
Implementierung, Review, Security, Testing oder Refactoring. Übersicht: [`FACTORY.md`](FACTORY.md#agent-rollen).

### Persona

Die Beschreibung einer Rolle: Haltung, Vorgehen und Grenzen. Je Rolle eine Datei `docs/factory/agents/*-agent.md`.

### Perspektive

Der Blickwinkel, unter dem ein Sub-Agent im `/review` prüft: Logik, Architektur oder Qualität. Alle Perspektiven gehören zur
Rolle Review.

## Prüfungen

### Gate

Ein Punkt, an dem der Ablauf nur bei erfüllter Bedingung weitergeht. Zwei Arten:

1. **Automatisches Gate:** Ein Skript oder CI-Job entscheidet, zum Beispiel Lint, Tests oder das Security-Verdict.
2. **Menschen-Gate:** Ein Mensch entscheidet, zum Beispiel über eine Architektur-Frage
   ([`OPERATING.md`, Abschnitt 4](OPERATING.md#4-menschen-gates-nicht-automatisierbar)).

### Check

Eine einzelne automatische Prüfung mit Ergebnis, meist ein Skript in `scripts/checks/`. Ein Check wird zum Gate, wenn sein
Fehlschlag den Ablauf anhält. „Required Check" ist der GitHub-Begriff für einen CI-Check, ohne den kein Merge möglich ist.

### Hook

Ein Auslöser, der bei einem Ereignis ein Skript startet. Git-Hooks laufen bei Commit und Push, Claude-Code-Hooks beim
Aufruf eines Werkzeugs. Der Hook bestimmt, wann geprüft wird; was geprüft wird, bestimmt der Check.

### Guard

Eine Prüfung, die einen bestimmten bekannten Fehler verhindert, zum Beispiel ein Drift-Guard gegen auseinanderlaufende
Kopien. Er steckt in einem Test, Check oder Skript.
