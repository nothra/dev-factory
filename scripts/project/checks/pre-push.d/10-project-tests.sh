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
# Wo die Suite läuft (Factory-Issue #55): dieselbe Weiche wie scripts/project/checks/factory-suite-gate.sh, aber ohne
# die Skip-Regel aus #51 (die Projekt-Suite lief schon bisher auch bei reinem Spec-/Task-Diff). Override
# FACTORY_FORCE_FULL_SUITE, Container, CI → direkt; sonst bei laufendem Docker im Container, ohne Docker Warnung und
# Exit 0. pre-push.sh zeigt die Ausgabe dieses Hooks nur bei Fehlschlag – die sichtbare Warnung kommt vom Gate.

set -euo pipefail

if [ -n "${FACTORY_SELF_TEST_RUN:-}" ]; then
  echo "Projekt-Suite übersprungen (läuft innerhalb der ausgelieferten Self-Test-Suite)"
  exit 0
fi

ROOT="${FACTORY_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)}"

if [ -z "${FACTORY_FORCE_FULL_SUITE:-}${FACTORY_IN_SELFTEST_CONTAINER:-}${CI:-}" ]; then
  # shellcheck source=../../lib/selftest-container.sh
  source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/selftest-container.sh"
  state="$(docker_env_state)"
  if [ "$state" = running ]; then
    rc=0
    run_in_selftest_container scripts/project/tests/run-tests.sh || rc=$?
    exit "$rc"
  fi
  selftest_skip_warning "Projekt-Suite" "$state"
  exit 0
fi

[ -z "${FACTORY_FORCE_FULL_SUITE:-}" ] || echo "Projekt-Suite läuft auf dem Host: Override FACTORY_FORCE_FULL_SUITE gesetzt"
exec bash "$ROOT/scripts/project/tests/run-tests.sh"
