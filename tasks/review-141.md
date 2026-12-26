# Review: Task 141

## Isolation
- Perspektive logik: Sub-Agent factory-review-logik
- Perspektive qualitaet: Sub-Agent factory-review-qualitaet
- Perspektive architektur: Sub-Agent factory-review-architektur

## Kritische Findings (müssen behoben werden)

## Wichtige Findings (sollten behoben werden)

## Nitpicks (optional)
- [x] [qualitaet] `scripts/run-pipeline.sh:22-23` – Der Kopfkommentar nennt feste Versionen („Opus 5.6“, „Sonnet 5.6“) und veraltet beim nächsten Wechsel wieder (vor dieser Task stand dort noch „Opus 4.8“). Ein Verweis auf `factory.defaults.yml` → `model_tiers` bliebe gültig. Nitpick, weil nur Kommentar.
- [x] [qualitaet] `factory.config.yml.example:35` – Das Override-Beispiel für `light` entspricht jetzt dem Default; wer es einkommentiert, ändert nichts und pinnt sich auf 5.6. Ein Hinweis „Default, hier eigenes Modell eintragen“ zeigt den Zweck besser. Nitpick, weil nur auskommentiertes Beispiel.
- [x] [architektur] `CHANGELOG.md:19` – Der Eintrag #141 steht unter #138, die Nachbareinträge sind neueste zuerst sortiert. Nitpick, weil es innerhalb eines Abschnitts keine Regel dafür gibt.

## Positives
- Das Akzeptanzkriterium ist erfüllt: Ein Dry-Run in einer Wegwerf-Kopie ohne `CLAUDE_MODEL*` wählt `/implement` mit `claude-sonnet-5-6` und `/review` mit `claude-opus-5-6`.
- Defaults, Fallbacks, Beispiel-Config, Kopfkommentar und Tests sind gemeinsam umgestellt; außerhalb von `tasks/` gibt es keine 5.5-ID mehr.
- In den Tests ist nur die erwartete Modell-ID geändert, keine Assertion ist abgeschwächt.
- Der Changelog-Eintrag nennt, was Konsumenten tun müssen und wie sich ein eigener `light`-Override verhält.

Out-of-Scope: fehlender Drift-Guard für die Fallback-IDs (alle drei Perspektiven; in `/test` zu dieser Task behoben,
`e6935c5`). Als Kleinfunde abgelegt (`docs/factory/kleinfunde.md`): feste Modell-IDs in 14 Assertions (qualitaet),
falscher Kommentar „opus/20“ (logik).

## Empfehlung
APPROVED
