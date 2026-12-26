# dev-factory

Projekt-Regeln für Claude Code im **Factory-Repo selbst**. Der generische Teil steht in `docs/factory/FACTORY.md` und gehört
der Factory (`docs/factory/OWNERSHIP.md`); hier stehen nur die Regeln dieses Repos.

@docs/factory/FACTORY.md

---

## Projekt-Kontext

@docs/factory/PROJECT-CONTEXT.md

---

## Projekt-Regeln (dev-factory)

- **Das Repo nutzt sich selbst:** Änderungen laufen über den Factory-Workflow (Issue → `start-work.sh` → PR), Merge per Squash.
- **Ownership pflegen:** Jede neue getrackte Datei braucht im selben PR eine Zeile in
  `docs/factory/OWNERSHIP.md` (Seite `factory` = wird ausgeliefert, `project` = gehört dem Repo).
- **Referenzen (`#<nr>`) und Herkunftsbegriffe:** Regeln in `docs/factory/PROJECT-CONTEXT.md` → „Konventionen".
