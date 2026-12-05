# Projekt-Kontext

> Projekt-Gedächtnis von **{{PROJECT_NAME}}**. Agenten haben kein Langzeitgedächtnis – diese Datei ist ihr
> Onboarding-Dokument. Sie ist eine Anpassungsstelle (gehört dem Projekt) und wird bei einem Factory-Update nie
> überschrieben. Befüllt von `/setup-project`; alle Platzhalter in doppelten geschweiften Klammern durch echte Werte ersetzen.

---

## Projekt

| Feld | Wert |
|------|------|
| **Name** | {{PROJECT_NAME}} |
| **Beschreibung** | {{PROJECT_DESCRIPTION}} |
| **Typ** | {{PROJECT_TYPE}} |
| **Team** | {{TEAM_NAME}} |
| **Repository** | {{REPOSITORY_URL}} |
| **Start** | {{START_DATE}} |

---

## Tech-Stack

| Feld | Wert |
|------|------|
| **Primärsprache** | {{PRIMARY_LANGUAGE}} |
| **Framework** | {{FRAMEWORK}} |
| **Datenbank** | {{DATABASE}} |

## Build, Test, Lint

Die Gate-Kommandos stehen in `factory.config.yml` → `commands.*` (pre-commit: `lint`, pre-push: `test`,
`typecheck`, `format`; Pipeline: `coverage`). Hier nur die Übersicht für Menschen und Agenten:

```bash
{{BUILD_TEST_LINT_COMMANDS}}
```

- **Test-Framework:** {{TEST_FRAMEWORK}}
- **Mindest-Coverage:** {{COVERAGE_THRESHOLD}}

## Lokale Umgebung & Oberflächentests

{{LOCAL_ENVIRONMENT}}

---

## Architektur

- **Aufbau:** {{ARCHITECTURE}}
- **Eigene Anpassungsstellen:** `CLAUDE.md`, `factory.config.yml`, `docs/factory/PROJECT-CONTEXT.md` (diese Datei),
  `README.md`, `.claude/settings.project.json`, `.gitignore.project`, `.github/workflows/ci.yml`.
- **Architekturentscheidungen:** `docs/adr/` (Projekt), `docs/factory/adr/` (Factory, übernommen).

## Konventionen

{{CONVENTIONS}}

---

## Projekt-Labels

> Projekteigene Aspekt-Labels (`labels.aspects_extra` in `factory.config.yml`) mit Beschreibung; die generischen
> Labels stehen in `docs/factory/guidelines/git-workflow.md` → „GitHub-Labels".

| Label | Aspekt |
|-------|--------|
| _(keine)_ | – |

---

## Bekannte Stolpersteine

> Factory-Lessons: Übersicht mit „Laden bei"-Trigger in `docs/factory/FACTORY.md` → „Bedarfsgesteuert laden",
> Einzelliste in `docs/factory/lessons/INDEX.md`. Projekt-Lessons (`docs/project/lessons/`): noch keine. Legt `/codify`
> eine an, kommt hier eine Gruppe „Projekt-Lessons" mit „Laden bei"-Trigger am Gruppen-Header hinzu.
