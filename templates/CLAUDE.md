# {{PROJECT_NAME}}

Projekt-Regeln für Claude Code. Der generische Teil (Factory-Prinzipien, Pipeline, Guidelines, Guardrails) steht in
`docs/factory/FACTORY.md` und wird mit der Factory übernommen (`factory.lock`); hier stehen nur die Regeln dieses
Projekts. Diese Datei gehört dem Projekt und wird bei einem Factory-Update nie überschrieben.

@docs/factory/FACTORY.md

---

## Projekt-Kontext

@docs/factory/PROJECT-CONTEXT.md

---

## Projekt-Regeln ({{PROJECT_NAME}})

- **Arbeitsweise:** Änderungen laufen über Issue → `bash scripts/start-work.sh` → Feature-Branch → PR. Direkt auf
  `main` zu pushen lehnt das Ruleset `protect-main` serverseitig ab (Anleitung: `docs/factory/NEW-PROJECT.md`).
- **Übernommene Dateien nicht ändern:** Was in `factory.lock` steht, gehört der Factory – Änderungen gehen als Issue an
  das Factory-Repo; Anpassungen des Projekts gehören an die Anpassungsstellen (`scripts/checks/customization-points.txt`).
- {{PROJECT_RULES}}
