#!/usr/bin/env bash
# adr-number-collision-check.sh – keine ADR-Nummer doppelt in docs/factory/adr/
#
# Die ADR-Nummern sind fortlaufend und werden nie wiederverwendet (docs/factory/adr/README.md →
# „Numbering"). Zwei parallel entstandene ADRs griffen trotzdem dieselbe Nummer (040, Factory-Issue #123);
# ein Verweis `ADR-NNN` löst dann nicht mehr eindeutig auf. Geprüft werden die getrackten Dateien
# `NNN-*.md` – ein ungetrackter Entwurf blockiert nichts.
#
# Verwendung: bash scripts/checks/adr-number-collision-check.sh
# Exit 0 = jede Nummer höchstens einmal, 1 = mindestens eine Nummer doppelt (Nummer und Dateien genannt),
# 2 = Prüfung nicht möglich (kein git-Repo) – fail-closed.

set -uo pipefail

FACTORY_DIR="${FACTORY_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ADR_DIR="docs/factory/adr"

if ! git -C "$FACTORY_DIR" rev-parse --git-dir > /dev/null 2>&1; then
  echo "adr-number-collision-check: kein git-Repo: $FACTORY_DIR" >&2
  exit 2
fi

# list_numbered_adrs – Dateinamen der getrackten ADRs mit dreistelliger Nummer, sortiert
list_numbered_adrs() {
  git -C "$FACTORY_DIR" ls-files -- "$ADR_DIR" \
    | sed 's|.*/||' \
    | grep -E '^[0-9]{3}-.*\.md$' \
    | sort
}

ADRS="$(list_numbered_adrs)"
DUPLICATE_NUMBERS="$(printf '%s\n' "$ADRS" | cut -c1-3 | grep -E '^[0-9]{3}$' | uniq -d)"

if [ -n "$DUPLICATE_NUMBERS" ]; then
  while IFS= read -r number; do
    files="$(printf '%s\n' "$ADRS" | grep -E "^$number-" | tr '\n' ' ')"
    echo "✗ ADR-Nummer $number doppelt vergeben: ${files% }"
  done <<< "$DUPLICATE_NUMBERS"
  echo "adr-number-collision-check: jede Nummer in $ADR_DIR/ nur einmal vergeben – die neuere ADR umnummerieren (nächste freie Nummer)." >&2
  exit 1
fi

echo "✓ Keine ADR-Nummer doppelt vergeben ($(printf '%s\n' "$ADRS" | grep -c .) ADRs in $ADR_DIR/)"
