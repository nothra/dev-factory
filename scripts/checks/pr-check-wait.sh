#!/usr/bin/env bash
# pr-check-wait.sh – auf einen erfolgreichen Lauf eines PR-Checks warten (Factory-Issue #76)
#
# Verwendung: bash scripts/checks/pr-check-wait.sh <check-name>
#
# Hintergrund: Im Draft wird der Job `task-checkboxes` übersprungen (zählt als grün). Direkt nach `gh pr ready` hat GitHub
# den neuen Lauf eventuell noch nicht angelegt; liest `/pr-shepherd` dann `mergeStateStatus`, kann `CLEAN` einen Direkt-Merge
# auslösen, ohne dass das Gate serverseitig lief. Dieses Skript wartet deshalb, bis der Check des aktuellen PRs einen
# bestandenen Lauf zeigt – ein übersprungener zählt nicht, ein roter oder abgebrochener gleichen Namens macht es rot.
#
# Umgebung: FACTORY_CHECK_WAIT_TRIES (Default 30), FACTORY_CHECK_WAIT_INTERVAL (Sekunden, Default 10).
# Exit: 0 = bestanden; 1 = fehlgeschlagen/abgebrochen oder nach allen Versuchen kein bestandener Lauf; 2 = Aufruffehler.

set -uo pipefail

check_name="${1:-}"
if [ -z "$check_name" ]; then
  echo "pr-check-wait: Verwendung: bash scripts/checks/pr-check-wait.sh <check-name>" >&2
  exit 2
fi
tries="${FACTORY_CHECK_WAIT_TRIES:-30}"
interval="${FACTORY_CHECK_WAIT_INTERVAL:-10}"
case "$tries$interval" in *[!0-9]*|'') echo "pr-check-wait: TRIES/INTERVAL müssen Zahlen sein" >&2; exit 2 ;; esac

# check_buckets – die Buckets (pass/fail/pending/skipping/cancel) der Checks dieses Namens, eine Zeile je Lauf. Quelle ist
# der statusCheckRollup des PR-Heads, nicht `gh pr checks`: das zeigt je Name und Workflow nur den Lauf mit dem jüngsten
# startedAt – der übersprungene Draft-Lauf kann so den bestandenen Lauf nach `gh pr ready` verdecken (nothra/dev-factory#103).
# Mehrere Zeilen sind damit der Normalfall; fail/cancel gewinnt (unten vor pass), übersprungen zählt nie als bestanden.
check_buckets() {
  CHECK_NAME="$check_name" gh pr view --json statusCheckRollup \
    -q '.statusCheckRollup[]? | select(.name == env.CHECK_NAME) |
        if .status != "COMPLETED" then "pending"
        elif .conclusion == "SUCCESS" then "pass"
        elif .conclusion == "CANCELLED" then "cancel"
        elif (.conclusion == "SKIPPED" or .conclusion == "NEUTRAL") then "skipping"
        else "fail" end' 2>/dev/null || true
}

attempt=1
while [ "$attempt" -le "$tries" ]; do
  buckets="$(check_buckets)"
  if grep -qxE 'fail|cancel' <<< "$buckets"; then
    printf '✗ Check %s fehlgeschlagen oder abgebrochen.\n' "$check_name"
    exit 1
  fi
  if grep -qx 'pass' <<< "$buckets"; then
    printf '✓ Check %s bestanden.\n' "$check_name"
    exit 0
  fi
  [ "$attempt" -lt "$tries" ] && sleep "$interval"
  attempt=$((attempt + 1))
done

printf '✗ Check %s nach %s Versuchen ohne bestandenen Lauf.\n' "$check_name" "$tries"
exit 1
