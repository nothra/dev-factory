#!/usr/bin/env bash
# final-state-check.sh – Endzustand eines PR-Laufs nachweisen (Factory-Issue #76, ADR-040)
#
# Dünner Wrapper über verify_final_state aus scripts/lib/verify-final-state.sh – dieselbe Definition von „Endzustand
# erreicht" wie am Ende von run-pipeline.sh, keine zweite Kopie im Skill-Text. Aufrufer: `/pr-shepherd` Schritt 6.6.
#
# Prüft im aktuellen Verzeichnis den aktuellen Branch mit PR-Invarianten: Working Tree sauber, alles gepusht, PR nicht
# Draft, und gemergt oder Auto-Merge server-seitig eingeschaltet.
# Exit: 0 = Endzustand erreicht, 1 = verletzt, 2 = Lib nicht ladbar (fail-closed). Der Grund steht in beiden Fällen auf
# stdout – `/pr-shepherd` übernimmt ihn in den Interrupt-Text.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck source=../lib/verify-final-state.sh
source "$SCRIPT_DIR/../lib/verify-final-state.sh" || { echo "final-state-check: Lib scripts/lib/verify-final-state.sh nicht ladbar (fail-closed)"; exit 2; }

# Branch wie in run-pipeline.sh: detached HEAD liefert "HEAD", die Lib wertet das fail-closed.
branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
verify_final_state "$branch" true "$PWD"
