#!/usr/bin/env bash
# factory-self-test.sh – Umfang des Required Checks factory-self-test wählen (Factory-ADR-068 Nachtrag 2026-12-13 E-B1)
#
# Verwendung: bash scripts/checks/factory-self-test.sh
#
# Ohne factory.lock im Repo-Wurzelverzeichnis (Factory-Repo) läuft die volle Self-Test-Suite, mit factory.lock (Konsument)
# nur die Konsumenten-Teilmenge: Dort sind die Factory-Dateien hash-gleich zum Release (factory-integrity), und das Release
# entsteht nur von einem Commit mit grüner voller Suite (factory-release-check.sh --self-test). Dasselbe Merkmal wie
# factory-integrity-check.sh; der Jobname bleibt, die Rulesets der Konsumenten ändern sich nicht (ADR-029).
#
# Umgebung: FACTORY_DIR (Repo-Wurzel, Default: zwei Ebenen über diesem Skript).
# Exit: der des gewählten Laufs; 2 = die gewählte Suite fehlt (fail-closed, kein Rückfall auf die andere).

set -uo pipefail

FACTORY_DIR="${FACTORY_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
TESTS_DIR="$FACTORY_DIR/scripts/checks/tests"

if [ -f "$FACTORY_DIR/factory.lock" ]; then
  suite="$TESTS_DIR/consumer-subset-tests.sh"
  label="Konsumenten-Teilmenge (factory.lock vorhanden)"
else
  suite="$TESTS_DIR/run-tests.sh"
  label="volle Self-Test-Suite (kein factory.lock)"
fi

if [ ! -r "$suite" ]; then
  echo "factory-self-test: $suite fehlt oder ist nicht lesbar – $label nicht ausführbar (fail-closed)" >&2
  exit 2
fi
echo "factory-self-test: $label" >&2
exec bash "$suite"
