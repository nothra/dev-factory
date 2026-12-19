#!/usr/bin/env bash
# 10-project-tests.sh – Projekt-Suite des Factory-Repos als lokales Push-Gate (Factory-ADR-064 D6)
#
# Die ausgelieferte Suite (scripts/checks/tests/run-tests.sh) ist konsumenten-neutral; alles, was ci.yml,
# release.yml, OWNERSHIP.md oder den Release-Stand dieses Repos voraussetzt, läuft nur hier. pre-push.sh führt dieses
# Skript über den Erweiterungspunkt scripts/project/checks/pre-push.d/ aus; in CI läuft dieselbe Suite als Job
# `project-self-test` in ci.yml. Der Exit-Code der Suite ist der des Hooks.
#
# Innerhalb der ausgelieferten Suite (FACTORY_SELF_TEST_RUN, gesetzt von scripts/checks/tests/run-tests.sh) wird nichts
# gestartet: dort ruft die Suite pre-push.sh echt gegen dieses Repo auf, und die Projekt-Suite liefe sonst verschachtelt
# mehrfach – ein Rot von ihr färbte außerdem unbeteiligte Gate-Tests falsch rot.
#
# Wo die Suite läuft (Factory-Issue #55): Override FACTORY_FORCE_FULL_SUITE → Host; sonst dieselbe Weiche wie
# scripts/project/checks/factory-suite-gate.sh (run_suite_in_container_or_warn), aber ohne die Skip-Regel aus #51 – die
# Projekt-Suite lief schon bisher auch bei reinem Spec-/Task-Diff. pre-push.sh zeigt die Ausgabe dieses Hooks nur bei
# Fehlschlag; die sichtbare Warnung ohne Docker kommt deshalb vom Gate (commands.test), in beiden Zweigen der #51-Regel.

set -euo pipefail

if [ -n "${FACTORY_SELF_TEST_RUN:-}" ]; then
  echo "Projekt-Suite übersprungen (läuft innerhalb der ausgelieferten Self-Test-Suite)"
  exit 0
fi

# Reiner Tag-Push (Signal von pre-push.sh, Factory-ADR-070 §3): kein neuer Code, also keine Suite – vor der Container-Weiche.
if [ "${FACTORY_PUSH_TAGS_ONLY:-}" = "1" ]; then
  echo "Projekt-Suite übersprungen: reiner Tag-Push (FACTORY_PUSH_TAGS_ONLY=1)"
  exit 0
fi

# Absolut: die Bibliothek kopiert aus "$ROOT" heraus; ein relatives FACTORY_DIR ergäbe sonst ein leeres Archiv.
ROOT="$(cd "${FACTORY_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../../..}" && pwd)"

if [ -z "${FACTORY_FORCE_FULL_SUITE:-}" ]; then
  # shellcheck source=../../lib/selftest-container.sh
  source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/selftest-container.sh" || {
    echo "10-project-tests: scripts/project/lib/selftest-container.sh nicht ladbar (fail-closed)" >&2
    exit 2
  }
  rc=0
  run_suite_in_container_or_warn scripts/project/tests/run-tests.sh "Projekt-Suite" || rc=$?
  exit "$rc"
fi

echo "Projekt-Suite läuft auf dem Host: Override FACTORY_FORCE_FULL_SUITE gesetzt"
exec bash "$ROOT/scripts/project/tests/run-tests.sh"
