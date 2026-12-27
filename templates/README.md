# {{PROJECT_NAME}}

{{PROJECT_DESCRIPTION}}

## Entwicklung

Dieses Projekt arbeitet mit der Development Factory (eingebunden über `factory.lock`, Quell-Repo `nothra/dev-factory`):
Pipeline, Skills und Gates stehen in `docs/factory/FACTORY.md`, das Projekt-Gedächtnis in
`docs/factory/PROJECT-CONTEXT.md`.

```bash
bash scripts/install-hooks.sh            # Git-Hooks (einmal je Clone)
bash scripts/start-work.sh "<beschreibung>" feature   # neue Task: Issue, Branch, Worktree, Task-Datei
```

Factory-Updates kommen als PR auf `chore/factory-update` (`scripts/factory-update.sh`); übernommene Dateien werden nicht
von Hand geändert.
