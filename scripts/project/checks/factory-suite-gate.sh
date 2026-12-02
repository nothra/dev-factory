#!/usr/bin/env bash
# factory-suite-gate.sh – commands.test/commands.coverage des Factory-Repos: ausgelieferte Suite, außer bei reinem
# Spec-/Task-Diff
#
# Verwendung: bash scripts/project/checks/factory-suite-gate.sh   (über commands.test und commands.coverage in
# factory.config.yml)
#
# Warum es das gibt (Factory-Issue #51, Spec docs/specs/spec-51-pre-push-suite-skip.md): Die ausgelieferte Suite
# dauerte lokal ~9,5 min (Stand #51) und lief bei jedem Push, auch wenn der Branch nur eine Task-Datei und eine Spec enthält.
# Fail-closed ist ohnehin der Required Check `factory-self-test` in CI, der die Suite immer ausführt. Lokale Gates
# (pre-push-Hook, Quality-Gates von run-pipeline.sh) überspringen sie deshalb, wenn die Änderungsmenge gegenüber
# dem Merge-Base mit origin/main ausschließlich unter tasks/ oder docs/specs/ liegt. Andere docs/-Bereiche zählen
# nicht: die Suite enthält Doku-Guards über docs/factory/.
#
# Bewusst kein ADR und keine Änderung an pre-push.sh: die Regel gilt nur für dieses Repo (in Konsumenten ist
# commands.test die Produkt-Suite) und ist mit einer Config-Zeile umkehrbar – Begründung in tasks/task-51-*.md.
#
# Änderungsmenge = committete Änderungen seit dem Merge-Base + staged/unstaged + untracked (nicht ignoriert);
# Umbenennungen zählen mit Quell- und Zielpfad. Im Zweifel läuft die Suite: fehlende Merge-Base, jeder
# Git-Fehler und eine leere Änderungsmenge führen zum vollen Lauf. FACTORY_FORCE_FULL_SUITE (nicht leer)
# erzwingt ihn. Die Suite wird per exec gestartet – ihr Exit-Code ist der des Wrappers.
#
# Grenze: geprüft wird HEAD samt Working Tree, nicht die Refs, die gerade gepusht werden (wie alle pre-push-Checks).
# `git push origin anderer-branch` von einem reinen Spec-/Task-Stand aus überspringt die Suite also; CI bleibt fail-closed.
#
# Wo die Suite läuft (Factory-Issue #55, Spec docs/specs/spec-55-suite-im-linux-container.md): lokal in einem
# Linux-Container (scripts/project/lib/selftest-container.sh), weil die Prozessstart-Prüfung auf macOS die Suite um ein
# Vielfaches verlangsamt (Messwerte in der Spec). Gilt auch für commands.coverage (zeigt auf dieses Gate). Reihenfolge:
#   1. FACTORY_FORCE_FULL_SUITE → Host-Lauf (Override, auch ohne Docker);
#   2. Skip-Regel oben (#51) – ohne Container. Läuft Docker nicht, warnt das Gate trotzdem: dann entfällt auch die
#      Projekt-Suite im pre-push-Hook, und pre-push.sh zeigt die Ausgabe des Hooks nur bei einem Fehlschlag;
#   3. sonst run_suite_in_container_or_warn: Direktmodus (Container, CI, innerhalb der ausgelieferten Suite) → direkt,
#      nie verschachtelt; Docker läuft → Container-Lauf; sonst deutliche Warnung und Exit 0 (CI prüft).
#      Keine Rückfrage, kein Terminal-Zugriff.

set -uo pipefail

# Absolut: die Bibliothek kopiert aus "$ROOT" heraus; ein relatives FACTORY_DIR ergäbe sonst ein leeres Archiv.
ROOT="$(cd "${FACTORY_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../..}" && pwd)" || {
  echo "factory-suite-gate: Wurzel ${FACTORY_DIR:-} nicht erreichbar (fail-closed)" >&2
  exit 2
}
SUITE_REL="scripts/checks/tests/run-tests.sh"
SUITE="$ROOT/$SUITE_REL"
CHANGES_FILE=""
FAILED_STEP=""

# shellcheck source=../lib/selftest-container.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../lib/selftest-container.sh" || {
  echo "factory-suite-gate: scripts/project/lib/selftest-container.sh nicht ladbar (fail-closed)" >&2
  exit 2
}

# require_full_suite <grund> – die Skip-Regel greift nicht: Suite direkt, im Container oder (ohne Docker) nur Warnung
require_full_suite() {
  local rc=0
  echo "Factory-Suite nötig: $1"
  [ -z "$CHANGES_FILE" ] || rm -f "$CHANGES_FILE"
  run_suite_in_container_or_warn "$SUITE_REL" \
    "Ausgelieferte Suite (die Projekt-Suite im pre-push-Hook entfällt ebenso)" || rc=$?
  exit "$rc"
}

# warn_if_project_suite_skipped – nach dem #51-Skip: ohne Docker entfällt auch die Projekt-Suite im pre-push-Hook,
# deren eigene Warnung pre-push.sh nicht zeigt. Im Direktmodus läuft sie ohnehin direkt.
warn_if_project_suite_skipped() {
  local state
  selftest_direct_mode && return 0
  state="$(docker_env_state)"
  [ "$state" = running ] || selftest_skip_warning "Projekt-Suite (pre-push-Hook)" "$state"
}

run_on_host() {
  echo "Factory-Suite läuft vollständig auf dem Host: $1"
  [ -z "$CHANGES_FILE" ] || rm -f "$CHANGES_FILE"
  exec bash "$SUITE"
}

# collect_changes <basis> <ausgabe-datei> – NUL-getrennte Änderungsmenge; jeder Befehl mit eigenem Exit-Check,
# bei Fehler steht der Schritt in FAILED_STEP.
collect_changes() {
  local base="$1" out="$2"
  git -C "$ROOT" diff --name-only -z --no-renames "$base" HEAD > "$out" \
    || { FAILED_STEP="git diff (committet)"; return 1; }
  git -C "$ROOT" diff --name-only -z --no-renames HEAD >> "$out" \
    || { FAILED_STEP="git diff (Working Tree)"; return 1; }
  git -C "$ROOT" ls-files -z --others --exclude-standard >> "$out" \
    || { FAILED_STEP="git ls-files (untracked)"; return 1; }
}

# first_outside_path <datei> – gibt den ersten Pfad außerhalb von tasks/ und docs/specs/ aus (Exit 0), sonst Exit 1.
# Der Schrägstrich im Muster schließt tasks-old/ und docs/specs-archive/ aus.
first_outside_path() {
  local path
  while IFS= read -r -d '' path; do
    case "$path" in
      tasks/*|docs/specs/*) ;;
      *) printf '%s' "$path"; return 0 ;;
    esac
  done < "$1"
  return 1
}

main() {
  local base outside
  [ -z "${FACTORY_FORCE_FULL_SUITE:-}" ] || run_on_host "Override FACTORY_FORCE_FULL_SUITE gesetzt"

  base="$(git -C "$ROOT" merge-base HEAD origin/main 2>/dev/null)" && [ -n "$base" ] \
    || require_full_suite "Merge-Base mit origin/main nicht bestimmbar"

  CHANGES_FILE="$(mktemp)" || require_full_suite "temporäre Datei für die Änderungsmenge nicht anlegbar"
  collect_changes "$base" "$CHANGES_FILE" || require_full_suite "Git-Fehler bei $FAILED_STEP"

  [ -s "$CHANGES_FILE" ] || require_full_suite "leere Änderungsmenge (kein Beleg für reine Spec-/Task-Änderung)"

  if outside="$(first_outside_path "$CHANGES_FILE")"; then
    require_full_suite "Datei außerhalb von tasks/ und docs/specs/: $outside"
  fi

  rm -f "$CHANGES_FILE"
  echo "Factory-Suite übersprungen: nur Spec-/Task-Dateien geändert (tasks/, docs/specs/)."
  echo "  CI (factory-self-test) führt die Suite weiterhin aus; voller Lauf lokal: FACTORY_FORCE_FULL_SUITE=1"
  warn_if_project_suite_skipped
  exit 0
}

main
